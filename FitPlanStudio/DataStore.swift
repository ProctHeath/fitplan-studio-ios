import Foundation
import SwiftUI

class DataStore: ObservableObject {
    @Published var programs: [WorkoutProgram] = []
    @Published var sessions: [WorkoutSession] = []
    @Published var allMeals: [Meal] = []
    @Published var allStats: [DailyStats] = []
    @Published var profile: UserProfile?
    @Published var weeklyGoal: Int = 5
    @Published var isLoading: Bool = true

    private let defaults = UserDefaults.standard
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private let programsKey = "programs"
    private let sessionsKey = "sessions"
    private let mealsKey = "meals"
    private let statsKey = "stats"
    private let profileKey = "profile"
    private let weeklyGoalKey = "weeklyGoal"
    private let onboardedKey = "isOnboarded"

    var isOnboarded: Bool {
        defaults.bool(forKey: onboardedKey)
    }

    var todayMeals: [Meal] {
        let today = Calendar.current.startOfDay(for: Date())
        return allMeals.filter { Calendar.current.isDate($0.date, inSameDayAs: today) }
    }

    var todayCaloriesConsumed: Double {
        todayMeals.reduce(0) { $0 + $1.totalCalories }
    }

    var todayCaloriesBurned: Double {
        let today = Calendar.current.startOfDay(for: Date())
        return sessions
            .filter { Calendar.current.isDate($0.date, inSameDayAs: today) }
            .reduce(0.0) { $0 + Double($1.caloriesBurned) }
    }

    var todayWorkoutsCount: Int {
        let today = Calendar.current.startOfDay(for: Date())
        return sessions.filter { Calendar.current.isDate($0.date, inSameDayAs: today) }.count
    }

    var winStreak: Int {
        guard !sessions.isEmpty else { return 0 }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var streak = 0
        for i in 0..<365 {
            guard let day = calendar.date(byAdding: .day, value: -i, to: today) else { break }
            let hasSession = sessions.contains { calendar.isDate($0.date, inSameDayAs: day) }
            if hasSession {
                streak += 1
            } else if i > 0 {
                break
            }
        }
        return streak
    }

    /// Plus longue suite de jours consécutifs avec au moins une séance.
    var longestStreak: Int { longestStreak(in: sessions) }

    var monthLongestStreak: Int { longestStreak(in: monthSessions) }

    private func longestStreak(in sessions: [WorkoutSession]) -> Int {
        let calendar = Calendar.current
        let days = Set(sessions.map { calendar.startOfDay(for: $0.date) }).sorted()
        var longest = 0
        var current = 0
        var previous: Date?
        for day in days {
            if let previous, calendar.dateComponents([.day], from: previous, to: day).day == 1 {
                current += 1
            } else {
                current = 1
            }
            longest = max(longest, current)
            previous = day
        }
        return longest
    }

    /// Séances des 30 derniers jours, même période que `monthStats`.
    var monthSessions: [WorkoutSession] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let start = calendar.date(byAdding: .day, value: -29, to: today) else { return [] }
        return sessions.filter { $0.date >= start }
    }

    var weekSessions: [WorkoutSession] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let monday = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: today)) else { return [] }
        return sessions.filter { $0.date >= monday }
    }

    var weeklyProgress: Double {
        guard weeklyGoal > 0 else { return 0 }
        return min(Double(weekSessions.count) / Double(weeklyGoal), 1.0)
    }

    var weeklyCaloriesChart: [Double] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).map { i in
            guard let day = calendar.date(byAdding: .day, value: -(6 - i), to: today) else { return 0 }
            return sessions
                .filter { calendar.isDate($0.date, inSameDayAs: day) }
                .reduce(0.0) { $0 + Double($1.caloriesBurned) }
        }
    }

    var monthStats: [DailyStats] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<30).map { i in
            guard let day = calendar.date(byAdding: .day, value: -i, to: today) else {
                return DailyStats(date: Date(), caloriesConsumed: 0, caloriesBurned: 0, workoutCount: 0, streakDay: 0)
            }
            let saved = allStats.first { calendar.isDate($0.date, inSameDayAs: day) }
            if let saved = saved { return saved }
            let dayMeals = allMeals.filter { calendar.isDate($0.date, inSameDayAs: day) }
            let daySessions = sessions.filter { calendar.isDate($0.date, inSameDayAs: day) }
            return DailyStats(
                date: day,
                caloriesConsumed: dayMeals.reduce(0) { $0 + $1.totalCalories },
                caloriesBurned: Double(daySessions.reduce(0) { $0 + $1.caloriesBurned }),
                workoutCount: daySessions.count,
                streakDay: 0
            )
        }.reversed()
    }

    init() {
        loadAll()
    }

    func loadAll() {
        isLoading = true
        programs = loadArray(key: programsKey, type: WorkoutProgram.self)
        sessions = loadArray(key: sessionsKey, type: WorkoutSession.self)
        allMeals = loadArray(key: mealsKey, type: Meal.self)
        allStats = loadArray(key: statsKey, type: DailyStats.self)
        profile = loadSingle(key: profileKey, type: UserProfile.self)
        weeklyGoal = defaults.integer(forKey: weeklyGoalKey).nonZero(or: profile?.daysPerWeek ?? 5)

        if programs.isEmpty {
            programs = DemoData.programs
            savePrograms()
        }

        isLoading = false
    }

    func markOnboarded() {
        defaults.set(true, forKey: onboardedKey)
    }

    func toggleExercise(programId: String, exerciseId: String) {
        guard let progIdx = programs.firstIndex(where: { $0.id == programId }),
              let exIdx = programs[progIdx].exercises.firstIndex(where: { $0.id == exerciseId }) else { return }
        var ex = programs[progIdx].exercises[exIdx]
        ex.toggleCompleted()
        programs[progIdx].exercises[exIdx] = ex
        savePrograms()
    }

    func completeWorkout(program: WorkoutProgram) {
        let session = WorkoutSession(
            id: UUID().uuidString,
            date: Date(),
            programId: program.id,
            programName: program.name,
            completedExercises: program.completedCount,
            totalExercises: program.exercises.count,
            caloriesBurned: Int(Double(program.estimatedCalories) * program.completionRate),
            durationMinutes: program.durationMinutes
        )
        sessions.insert(session, at: 0)
        if let progIdx = programs.firstIndex(where: { $0.id == program.id }) {
            programs[progIdx].exercises = programs[progIdx].exercises.map {
                var e = $0
                e.isCompleted = false
                return e
            }
        }
        saveSessions()
        savePrograms()
        objectWillChange.send()
    }

    func addExerciseToCustom(_ exercise: Exercise) {
        guard let progIdx = programs.firstIndex(where: { $0.isCustom }) else { return }
        var ex = exercise
        ex = Exercise(id: UUID().uuidString, name: ex.name, sets: ex.sets, reps: ex.reps, restSeconds: ex.restSeconds, isCompleted: false, notes: ex.notes, category: ex.category)
        programs[progIdx].exercises.append(ex)
        savePrograms()
    }

    func removeExerciseFromCustom(_ exerciseId: String) {
        guard let progIdx = programs.firstIndex(where: { $0.isCustom }) else { return }
        programs[progIdx].exercises.removeAll { $0.id == exerciseId }
        savePrograms()
    }

    func addFoodToMeal(_ mealType: MealType, _ food: FoodItem) {
        let today = Calendar.current.startOfDay(for: Date())
        let newFood = FoodItem(id: UUID().uuidString, name: food.name, calories: food.calories, protein: food.protein, carbs: food.carbs, fat: food.fat, grams: food.grams)

        if let mealIdx = allMeals.firstIndex(where: { $0.type == mealType && Calendar.current.isDate($0.date, inSameDayAs: today) }) {
            allMeals[mealIdx].items.append(newFood)
        } else {
            allMeals.append(Meal(id: UUID().uuidString, type: mealType, date: today, items: [newFood]))
        }
        saveMeals()
    }

    func removeFoodFromMeal(_ mealId: String, _ foodId: String) {
        guard let mealIdx = allMeals.firstIndex(where: { $0.id == mealId }) else { return }
        allMeals[mealIdx].items.removeAll { $0.id == foodId }
        if allMeals[mealIdx].items.isEmpty {
            allMeals.remove(at: mealIdx)
        }
        saveMeals()
    }

    func saveProfile(_ profile: UserProfile) {
        self.profile = profile
        saveSingle(key: profileKey, value: profile)
        markOnboarded()
        objectWillChange.send()
    }

    func setWeeklyGoal(_ goal: Int) {
        weeklyGoal = goal
        defaults.set(goal, forKey: weeklyGoalKey)
        objectWillChange.send()
    }

    func resetAll() {
        programs = DemoData.programs
        sessions = []
        allMeals = []
        allStats = []
        profile = nil
        weeklyGoal = 5
        defaults.dictionaryRepresentation().keys.forEach { defaults.removeObject(forKey: $0) }
        savePrograms()
        objectWillChange.send()
    }

    func clearData() {
        sessions = []
        allMeals = []
        allStats = []
        saveSessions()
        saveMeals()
        saveStats()
        objectWillChange.send()
    }

    // MARK: - Persistence
    private func savePrograms() { saveArray(key: programsKey, value: programs) }
    private func saveSessions() { saveArray(key: sessionsKey, value: sessions) }
    private func saveMeals() { saveArray(key: mealsKey, value: allMeals) }
    private func saveStats() { saveArray(key: statsKey, value: allStats) }

    private func saveArray<T: Codable>(key: String, value: [T]) {
        guard let data = try? encoder.encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    private func loadArray<T: Codable>(key: String, type: T.Type) -> [T] {
        guard let data = defaults.data(forKey: key),
              let result = try? decoder.decode([T].self, from: data) else { return [] }
        return result
    }

    private func saveSingle<T: Codable>(key: String, value: T) {
        guard let data = try? encoder.encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    private func loadSingle<T: Codable>(key: String, type: T.Type) -> T? {
        guard let data = defaults.data(forKey: key),
              let result = try? decoder.decode(T.self, from: data) else { return nil }
        return result
    }
}

extension Int {
    func nonZero(or default: Int) -> Int {
        self == 0 ? `default` : self
    }
}
