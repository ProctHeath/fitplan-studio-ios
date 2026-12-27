import Foundation
import Observation

@MainActor @Observable
final class DataStore {
    /// Une seule instance : les boutons de la Dynamic Island agissent sur les mêmes données que l'app.
    static let shared = DataStore()

    private(set) var programs: [WorkoutProgram] = []
    private(set) var sessions: [WorkoutSession] = []
    private(set) var profile: UserProfile?
    /// Séance en cours, gardée sur le disque : iOS peut couper l'app pendant un repos.
    private(set) var workout: ActiveWorkout? {
        didSet {
            guard workout != oldValue else { return }
            if let workout { storage.save(workout, Key.workout) } else { storage.delete(Key.workout) }
        }
    }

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
        static let programs = "programs", sessions = "sessions", meals = "meals", profile = "profile", workout = "workout"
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
        // Au-delà de 4 h, la séance a été oubliée : les séries faites restent cochées.
        if let saved = storage.load(ActiveWorkout.self, Key.workout), program(saved.programId) != nil,
           (0..<4 * 3600).contains(now.timeIntervalSince(saved.startedAt)) {
            workout = saved
        }
        plan = profile.map(NutritionPlan.init)
        refreshMeals()
        refreshStats()
    }

    /// Le contenu des programmes intégrés vient toujours de l'app ;
    /// seules les séries faites et les séances personnelles sont reprises.
    private static func merged(saved: [WorkoutProgram]) -> [WorkoutProgram] {
        let builtIn = ProgramLibrary.all.map { program in
            guard let old = saved.first(where: { $0.id == program.id }) else { return program }
            var result = program
            for i in result.exercises.indices {
                let exercise = result.exercises[i]
                let done = old.exercises.first { $0.id == exercise.id }?.completedSets ?? 0
                result.exercises[i].completedSets = min(done, exercise.sets)
            }
            return result
        }
        // L'ancien « Mon programme », unique et toujours présent, n'est gardé que s'il a servi.
        return builtIn + saved.filter { $0.isCustom && !($0.id == ProgramLibrary.oldCustomID && $0.exercises.isEmpty) }
    }

    var weeklyGoal: Int { profile?.daysPerWeek ?? 3 }

    var weight: Double { profile?.weight ?? 70 }

    var recommendedProgram: WorkoutProgram? {
        guard let profile else { return nil }
        return program(ProgramLibrary.recommended(for: profile).id)
    }

    var customPrograms: [WorkoutProgram] { programs.filter(\.isCustom) }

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

    /// L'exercice à faire dans la séance en cours.
    var currentExercise: Exercise? {
        guard let workout, let program = program(workout.programId) else { return nil }
        return program.exercises.first { $0.id == workout.exerciseId }
    }

    func startWorkout(_ programId: String, at date: Date = .now) {
        guard workout?.programId != programId, let program = program(programId) else { return }
        workout = ActiveWorkout(programId: programId, startedAt: date, exerciseId: program.nextExercise(from: nil)?.id)
    }

    /// Passe à un autre exercice. Un repos en cours continue.
    func selectExercise(_ id: String) {
        guard workout?.exerciseId != id else { return }
        workout?.exerciseId = id
        if case .work = workout?.phase { workout?.phase = .ready }
    }

    /// Une série de plus lance le repos, sauf si c'était la dernière de la séance.
    func setCompletedSets(_ count: Int, exercise id: String, in programId: String, at date: Date = .now) {
        guard let exercise = program(programId)?.exercises.first(where: { $0.id == id }) else { return }
        startWorkout(programId, at: date)
        updateProgram(programId) { program in
            guard let i = program.exercises.firstIndex(where: { $0.id == id }) else { return }
            program.exercises[i].completedSets = min(max(count, 0), exercise.sets)
        }
        let next = program(programId)?.nextExercise(from: id)
        workout?.exerciseId = next?.id
        if count > exercise.completedSets, next != nil, exercise.restSeconds > 0 {
            workout?.phase = .rest(.init(ends: date.addingTimeInterval(Double(exercise.restSeconds)), total: exercise.restSeconds))
        } else {
            workout?.phase = .ready
        }
    }

    func finishSet(at date: Date = .now) {
        guard let workout, let exercise = currentExercise else { return }
        setCompletedSets(exercise.completedSets + 1, exercise: exercise.id, in: workout.programId, at: date)
    }

    /// Lance le décompte d'une série à tenir.
    func startTimedSet(at date: Date = .now) {
        guard let seconds = currentExercise?.workSeconds else { return }
        workout?.phase = .work(.init(ends: date.addingTimeInterval(Double(seconds)), total: seconds))
    }

    func extendRest(by seconds: Int = 15) {
        guard case .rest(var countdown) = workout?.phase else { return }
        countdown.ends += Double(seconds)
        countdown.total += seconds
        workout?.phase = .rest(countdown)
    }

    /// Après le repos, un exercice chronométré déjà commencé repart seul.
    func endRest(at date: Date = .now) {
        guard case .rest = workout?.phase else { return }
        workout?.phase = .ready
        if let exercise = currentExercise, exercise.completedSets > 0 { startTimedSet(at: date) }
    }

    func countdownEnded(now: Date = .now) {
        switch workout?.phase {
        case .work(let countdown): finishSet(at: countdown.ends)
        case .rest: endRest(at: now)
        case .ready, nil: break
        }
    }

    /// Rattrape les décomptes finis pendant que l'app était suspendue.
    func catchUp(now: Date = .now) {
        while let countdown = workout?.countdown, countdown.ends <= now { countdownEnded(now: now) }
    }

    /// Une action qui ne correspond plus à l'étape en cours est ignorée.
    func perform(_ action: WorkoutAction, at date: Date = .now) {
        catchUp(now: date)
        guard let stage = workoutState?.now else { return }
        switch action {
        case .addRest: extendRest()
        case .skipRest: endRest(at: date)
        case .startTimer where stage.action == action: startTimedSet(at: date)
        case .finishSet where stage.action == action: finishSet(at: date)
        case .startTimer, .finishSet: break
        }
    }

    /// L'étape à afficher et celle qui suivra à la fin du décompte.
    var workoutState: WorkoutState? {
        guard let workout, let program = program(workout.programId) else { return nil }
        guard let exercise = currentExercise else { return WorkoutState(now: Self.doneStage) }
        let ready = Self.stage(for: exercise)
        switch workout.phase {
        case .ready:
            return WorkoutState(now: ready)
        case .rest(let countdown):
            return WorkoutState(now: Self.restStage(before: exercise, from: countdown.starts, to: countdown.ends), next: ready)
        case .work(let countdown):
            var work = ready
            work.kind = .work
            work.start = countdown.starts
            work.end = countdown.ends
            guard let following = Self.exercise(after: exercise, in: program) else { return WorkoutState(now: work, next: Self.doneStage) }
            let restEnds = countdown.ends.addingTimeInterval(Double(exercise.restSeconds))
            let next = exercise.restSeconds > 0
                ? Self.restStage(before: following, from: countdown.ends, to: restEnds) : Self.stage(for: following)
            return WorkoutState(now: work, next: next)
        }
    }

    /// Les notifications à programmer pour l'étape en cours.
    var workoutAlerts: [WorkoutAlert] {
        guard let state = workoutState, let end = state.now.end, let next = state.next else { return [] }
        func start(of stage: WorkoutStage) -> String {
            stage.amount.isEmpty ? stage.detail : "\(stage.title) : \(stage.detail.lowercased()), \(stage.amount)"
        }
        guard state.now.kind == .work else {
            return [WorkoutAlert(date: end, title: "Repos terminé", body: start(of: next))]
        }
        guard next.kind == .rest, let restEnd = next.end, let exercise = currentExercise,
              let program = program(workout?.programId ?? ""), let following = Self.exercise(after: exercise, in: program) else {
            return [WorkoutAlert(date: end, title: "Série terminée", body: next.kind == .done ? "C'était la dernière, bravo !" : start(of: next))]
        }
        return [
            WorkoutAlert(date: end, title: "Série terminée", body: "Repos de \(exercise.restSeconds) s."),
            WorkoutAlert(date: restEnd, title: "Repos terminé", body: start(of: Self.stage(for: following))),
        ]
    }

    private static let doneStage = WorkoutStage(kind: .done, title: "Bravo !", detail: "Toutes les séries sont faites")

    private static func stage(for exercise: Exercise) -> WorkoutStage {
        WorkoutStage(kind: .ready, title: exercise.name, detail: exercise.setLabel,
                     amount: exercise.amountLabel, isTimed: exercise.workSeconds != nil)
    }

    private static func restStage(before exercise: Exercise, from start: Date, to end: Date) -> WorkoutStage {
        let next = exercise.completedSets > 0 ? exercise.setLabel.lowercased() : exercise.name
        return WorkoutStage(kind: .rest, title: "Repos", detail: "Ensuite : \(next)", start: start, end: end)
    }

    /// L'exercice à faire une fois la série en cours validée.
    private static func exercise(after exercise: Exercise, in program: WorkoutProgram) -> Exercise? {
        var program = program
        guard let i = program.exercises.firstIndex(where: { $0.id == exercise.id }) else { return nil }
        program.exercises[i].completedSets += 1
        return program.nextExercise(from: exercise.id)
    }

    func finishWorkout(_ programId: String, minutes: Int, date: Date = .now) {
        guard let program = program(programId), program.completedSets > 0 else { return }
        sessions.insert(WorkoutSession(
            id: UUID().uuidString, date: date, programId: program.id, programName: program.name,
            completedExercises: program.completedCount, totalExercises: program.exercises.count,
            caloriesBurned: program.calories(weight: weight, minutes: minutes), durationMinutes: minutes
        ), at: 0)
        discardWorkout(programId)
        sessionsChanged()
    }

    /// Remet les séries à zéro sans rien enregistrer.
    func discardWorkout(_ programId: String) {
        if workout?.programId == programId { workout = nil }
        updateProgram(programId) { program in
            for i in program.exercises.indices { program.exercises[i].completedSets = 0 }
        }
    }

    func deleteSession(_ id: String) {
        sessions.removeAll { $0.id == id }
        sessionsChanged()
    }

    // MARK: - Séances personnelles

    @discardableResult
    func createProgram(named name: String, style: ProgramStyle = ProgramStyle()) -> String {
        let program = ProgramLibrary.custom(named: name, style: style)
        programs.append(program)
        storage.save(programs, Key.programs)
        return program.id
    }

    func editProgram(_ id: String, name: String, style: ProgramStyle) {
        guard program(id)?.isCustom == true else { return }
        updateProgram(id) {
            $0.name = name
            $0.customStyle = style
        }
    }

    func deleteProgram(_ id: String) {
        guard program(id)?.isCustom == true else { return }
        if workout?.programId == id { workout = nil }
        programs.removeAll { $0.id == id }
        storage.save(programs, Key.programs)
    }

    func addExercise(_ exercise: Exercise, to programId: String) {
        updateProgram(programId) { $0.exercises.append(exercise) }
        if workout?.programId == programId, workout?.exerciseId == nil { workout?.exerciseId = exercise.id }
    }

    func removeExercise(_ id: String, from programId: String) {
        updateProgram(programId) { $0.exercises.removeAll { $0.id == id } }
        if workout?.programId == programId, workout?.exerciseId == id {
            workout?.exerciseId = program(programId)?.nextExercise(from: nil)?.id
            workout?.phase = .ready
        }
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
        workout = nil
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
