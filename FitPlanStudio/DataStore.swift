import Foundation
import Observation

@MainActor @Observable
final class DataStore {
    private(set) var programs: [WorkoutProgram] = []
    private(set) var sessions: [WorkoutSession] = []
    private(set) var profile: UserProfile?

    // Valeurs dérivées, recalculées seulement quand leurs données changent.
    private(set) var stats = FitnessStats()
    private(set) var plan: NutritionPlan?
    private(set) var todayMeals: [MealType: Meal] = [:]
    private(set) var todayNutrients = Nutrients()
    private(set) var recentFoods: [Food] = []

    @ObservationIgnored private var meals: [Meal] = []
    @ObservationIgnored private var today: Date
    @ObservationIgnored private let storage: FileStorage

    private enum Key {
        static let programs = "programs", sessions = "sessions", meals = "meals", profile = "profile"
    }

    init(storage: FileStorage = FileStorage(), now: Date = .now) {
        self.storage = storage
        today = Calendar.fitness.startOfDay(for: now)

        let saved = storage.load([WorkoutProgram].self, Key.programs) ?? []
        programs = Self.merged(saved: saved)
        sessions = (storage.load([WorkoutSession].self, Key.sessions) ?? []).sorted { $0.date > $1.date }
        meals = storage.load([Meal].self, Key.meals) ?? []
        profile = storage.load(UserProfile.self, Key.profile)
        // L'objectif hebdo était enregistré à part dans les anciennes versions.
        if let goal = storage.takeLegacyInteger("weeklyGoal"), (1...7).contains(goal), profile != nil {
            profile?.daysPerWeek = goal
            if let profile { storage.save(profile, Key.profile) }
        }
        plan = profile.map(NutritionPlan.init)
        refreshMeals()
        refreshStats()
    }

    /// Le contenu des programmes intégrés vient toujours de l'app ;
    /// seuls les exercices cochés et le programme personnel sont repris.
    private static func merged(saved: [WorkoutProgram]) -> [WorkoutProgram] {
        ProgramLibrary.all.map { program in
            guard let old = saved.first(where: { $0.id == program.id }) else { return program }
            var result = program
            if program.isCustom {
                result.exercises = old.exercises
            } else {
                let done = Set(old.exercises.filter(\.isCompleted).map(\.id))
                for i in result.exercises.indices {
                    result.exercises[i].isCompleted = done.contains(result.exercises[i].id)
                }
            }
            return result
        }
    }

    var weeklyGoal: Int { profile?.daysPerWeek ?? 3 }

    var weight: Double { profile?.weight ?? 70 }

    var recommendedProgram: WorkoutProgram? {
        guard let profile else { return nil }
        return program(ProgramLibrary.recommended(for: profile).id)
    }

    func program(_ id: String) -> WorkoutProgram? { programs.first { $0.id == id } }

    /// À appeler au retour dans l'app : le jour a pu changer.
    func refreshDay(now: Date = .now) {
        let day = Calendar.fitness.startOfDay(for: now)
        guard day != today else { return }
        today = day
        refreshMeals()
        refreshStats()
    }

    // MARK: - Entraînement

    func setCompleted(_ completed: Bool, exercise exerciseId: String, in programId: String) {
        updateProgram(programId) { program in
            guard let i = program.exercises.firstIndex(where: { $0.id == exerciseId }) else { return }
            program.exercises[i].isCompleted = completed
        }
    }

    func finishWorkout(_ programId: String, minutes: Int, date: Date = .now) {
        guard let program = program(programId), program.completedCount > 0 else { return }
        sessions.insert(WorkoutSession(
            id: UUID().uuidString, date: date, programId: program.id, programName: program.name,
            completedExercises: program.completedCount, totalExercises: program.exercises.count,
            caloriesBurned: program.calories(weight: weight, minutes: minutes), durationMinutes: minutes
        ), at: 0)
        updateProgram(programId) { program in
            for i in program.exercises.indices { program.exercises[i].isCompleted = false }
        }
        sessionsChanged()
    }

    func deleteSession(_ id: String) {
        sessions.removeAll { $0.id == id }
        sessionsChanged()
    }

    func addToCustomProgram(_ exercise: Exercise) {
        updateProgram(ProgramLibrary.customID) { $0.exercises.append(exercise) }
    }

    func removeFromCustomProgram(_ ids: Set<String>) {
        updateProgram(ProgramLibrary.customID) { $0.exercises.removeAll { ids.contains($0.id) } }
    }

    private func updateProgram(_ id: String, _ change: (inout WorkoutProgram) -> Void) {
        guard let i = programs.firstIndex(where: { $0.id == id }) else { return }
        change(&programs[i])
        storage.save(programs, Key.programs)
    }

    // MARK: - Alimentation

    func addFood(_ item: FoodItem, to type: MealType) {
        if let i = todayIndex(of: type) {
            meals[i].items.append(item)
        } else {
            meals.append(Meal(id: UUID().uuidString, type: type, date: today, items: [item]))
        }
        mealsChanged()
    }

    func replaceFood(_ itemId: String, with item: FoodItem, in type: MealType) {
        guard let i = todayIndex(of: type), let j = meals[i].items.firstIndex(where: { $0.id == itemId }) else { return }
        meals[i].items[j] = item
        mealsChanged()
    }

    func removeFoods(_ ids: Set<String>, from type: MealType) {
        guard let i = todayIndex(of: type) else { return }
        meals[i].items.removeAll { ids.contains($0.id) }
        if meals[i].items.isEmpty { meals.remove(at: i) }
        mealsChanged()
    }

    private func todayIndex(of type: MealType) -> Int? {
        meals.lastIndex { $0.type == type && Calendar.fitness.isDate($0.date, inSameDayAs: today) }
    }

    // MARK: - Profil et données

    func save(profile: UserProfile) {
        self.profile = profile
        plan = NutritionPlan(profile: profile)
        storage.save(profile, Key.profile)
    }

    func clearHistory() {
        sessions = []
        meals = []
        sessionsChanged()
        mealsChanged()
    }

    func resetAll() {
        clearHistory()
        [Key.programs, Key.sessions, Key.meals, Key.profile, "weeklyGoal", "isOnboarded", "stats"].forEach(storage.delete)
        programs = ProgramLibrary.all
        plan = nil
        profile = nil
    }

    // MARK: - Mises à jour

    private func sessionsChanged() {
        storage.save(sessions, Key.sessions)
        refreshStats()
    }

    private func mealsChanged() {
        storage.save(meals, Key.meals)
        refreshMeals()
        refreshStats()
    }

    private func refreshStats() {
        stats = FitnessStats(sessions: sessions, meals: meals, today: today)
    }

    private func refreshMeals() {
        let current = meals.filter { Calendar.fitness.isDate($0.date, inSameDayAs: today) }
        todayMeals = Dictionary(current.map { ($0.type, $0) }, uniquingKeysWith: { _, last in last })
        todayNutrients = todayMeals.values.reduce(Nutrients()) { $0 + $1.nutrients }

        var seen = Set<String>()
        var recent: [Food] = []
        for item in meals.suffix(60).reversed().flatMap({ $0.items.reversed() }) {
            guard recent.count < 12 else { break }
            if let food = item.food, seen.insert(food.id).inserted { recent.append(food) }
        }
        recentFoods = recent
    }
}
