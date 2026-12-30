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
        didSet { if workout != oldValue { saveWorkout() } }
    }
    /// Résultat réglé pour la série à faire. À part de `workout` : un appui sur + ne redessine que le réglage.
    private(set) var draft: SetLog? {
        didSet { if draft != oldValue { saveWorkout() } }
    }

    // Valeurs dérivées, recalculées seulement quand leurs données changent.
    private(set) var stats = FitnessStats()
    private(set) var plan: NutritionPlan?
    private(set) var todayMeals: [MealType: Meal] = [:]
    private(set) var todayNutrients = Nutrients()
    private(set) var recentFoods: [Food] = []
    /// Dernier résultat de chaque exercice, par `Exercise.key`.
    private(set) var lastPerformances: [String: ExerciseLog] = [:]

    @ObservationIgnored private var meals: [Meal] = []
    /// Du début du jour affiché au début du suivant.
    @ObservationIgnored private var today: Range<Date>
    @ObservationIgnored private let storage: FileStorage

    private enum Key {
        static let programs = "programs", sessions = "sessions", meals = "meals", profile = "profile", workout = "workout"
    }

    init(storage: FileStorage = FileStorage(), now: Date = .now) {
        self.storage = storage
        today = Calendar.fitness.day(of: now)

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
            draft = saved.draft
        }
        plan = profile.map(NutritionPlan.init)
        refreshMeals()
        refreshStats()
        refreshPerformances()
    }

    /// Le contenu des programmes intégrés vient toujours de l'app ;
    /// seules les séries faites et les séances personnelles sont reprises.
    private static func merged(saved: [WorkoutProgram]) -> [WorkoutProgram] {
        let builtIn = ProgramLibrary.all.map { program in
            guard let old = saved.first(where: { $0.id == program.id }) else { return program }
            var result = program
            for i in result.exercises.indices {
                let exercise = result.exercises[i]
                guard let done = old.exercises.first(where: { $0.id == exercise.id }) else { continue }
                result.exercises[i].complete(done.completedSets, with: SetLog(reps: exercise.reps))
                for (index, log) in done.logs.enumerated() { result.exercises[i].setLog(log, at: index) }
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
        let day = Calendar.fitness.day(of: now)
        guard day != today else { return }
        today = day
        refreshMeals()
        refreshStats()
    }

    // MARK: - Entraînement

    private func saveWorkout() {
        guard var saved = workout else { return storage.delete(Key.workout) }
        saved.draft = draft
        storage.save(saved, Key.workout)
    }

    /// L'exercice à faire dans la séance en cours.
    var currentExercise: Exercise? {
        guard let workout, let program = program(workout.programId) else { return nil }
        return program.exercises.first { $0.id == workout.exerciseId }
    }

    func startWorkout(_ programId: String, at date: Date = .now) {
        guard workout?.programId != programId, let program = program(programId) else { return }
        workout = ActiveWorkout(programId: programId, startedAt: date, exerciseId: program.nextExercise(from: nil)?.id)
    }

    /// Le temps de se mettre en place avant une série chronométrée.
    static let leadIn: TimeInterval = 3

    /// Passe à un autre exercice. Un repos en cours continue.
    func selectExercise(_ id: String) {
        guard var workout, workout.exerciseId != id else { return }
        workout.exerciseId = id
        draft = nil
        if case .rest = workout.phase {} else { workout.phase = .ready }
        self.workout = workout
    }

    /// Une série de plus lance le repos, sauf si c'était la dernière de la séance.
    func setCompletedSets(_ count: Int, exercise id: String, in programId: String, log: SetLog? = nil, at date: Date = .now) {
        guard let exercise = program(programId)?.exercises.first(where: { $0.id == id }) else { return }
        startWorkout(programId, at: date)
        let log = log ?? entry(for: exercise)
        updateProgram(programId) { program in
            guard let i = program.exercises.firstIndex(where: { $0.id == id }) else { return }
            program.exercises[i].complete(count, with: log)
        }
        let next = program(programId)?.nextExercise(from: id)
        guard var workout else { return }
        workout.exerciseId = next?.id
        workout.restEndedAt = nil
        draft = nil
        workout.lastExerciseId = count > exercise.completedSets ? id : nil
        if count > exercise.completedSets, next != nil, exercise.restSeconds > 0 {
            workout.phase = .rest(.init(ends: date.addingTimeInterval(Double(exercise.restSeconds)), total: exercise.restSeconds))
        } else {
            workout.phase = .ready
        }
        self.workout = workout
    }

    func startSet(at date: Date = .now) {
        guard var workout, let exercise = currentExercise else { return }
        workout.restEndedAt = nil
        workout.phase = exercise.workSeconds.map {
            .work(.init(ends: date.addingTimeInterval(Self.leadIn + Double($0)), total: $0))
        } ?? .lift
        self.workout = workout
    }

    func cancelSet() {
        switch workout?.phase {
        case .lift, .work: workout?.phase = .ready
        default: break
        }
    }

    func finishSet(at date: Date = .now) {
        guard let workout, let exercise = currentExercise else { return }
        var log = entry(for: exercise)
        if case .work(let countdown) = workout.phase {
            // Arrêter avant la fin compte le temps vraiment tenu.
            let held = min(max(date.timeIntervalSince(countdown.starts), 0), Double(countdown.total))
            log.reps = max(1, Int((held / Double(exercise.unit.seconds(1))).rounded()))
        }
        setCompletedSets(exercise.completedSets + 1, exercise: exercise.id, in: workout.programId, log: log, at: date)
    }

    /// Résultat proposé pour la prochaine série : réglage en cours, sinon série précédente, sinon dernière séance.
    func entry(for exercise: Exercise) -> SetLog {
        if let draft, workout?.exerciseId == exercise.id { return draft }
        var entry = SetLog(reps: exercise.reps)
        if let previous = exercise.logs.last {
            entry = previous
        } else if let last = lastPerformances[exercise.key], let set = last.sets.first {
            entry = last.target == exercise.reps ? set : SetLog(reps: exercise.reps, weight: set.weight)
        }
        // Une durée se mesure : seul le poids se reprend.
        if exercise.unit != .reps { entry.reps = exercise.reps }
        return entry
    }

    func setEntry(_ log: SetLog) { if workout != nil { draft = log } }

    /// La série que l'on vient de valider.
    var lastSet: (exercise: Exercise, index: Int)? {
        guard let workout, let program = program(workout.programId),
              let exercise = program.exercises.first(where: { $0.id == workout.lastExerciseId }), exercise.completedSets > 0 else { return nil }
        return (exercise, exercise.completedSets - 1)
    }

    func updateLog(_ log: SetLog, at index: Int, exercise id: String, in programId: String) {
        updateProgram(programId) { program in
            guard let i = program.exercises.firstIndex(where: { $0.id == id }) else { return }
            program.exercises[i].setLog(log, at: index)
        }
    }

    func extendRest(by seconds: Int = 15) {
        guard case .rest(var countdown) = workout?.phase else { return }
        countdown.ends += Double(seconds)
        countdown.total += seconds
        workout?.phase = .rest(countdown)
    }

    /// Écourte le repos : la série suivante part aussitôt, un nouvel exercice est d'abord présenté.
    private func skipRest(at date: Date) {
        workout?.phase = .ready
        workout?.restEndedAt = nil
        if let exercise = currentExercise, exercise.completedSets > 0 { startSet(at: date) }
    }

    /// Rattrape les décomptes finis, y compris pendant que l'app était suspendue.
    func catchUp(now: Date = .now) {
        while var workout, let countdown = workout.countdown, countdown.ends <= now {
            if case .work = workout.phase {
                finishSet(at: countdown.ends)
            } else {
                workout.phase = .ready
                workout.restEndedAt = countdown.ends
                self.workout = workout
            }
        }
    }

    /// Une action qui ne correspond plus à l'étape en cours est ignorée.
    func perform(_ action: WorkoutAction, at date: Date = .now) {
        catchUp(now: date)
        guard let workout else { return }
        switch (action, workout.phase) {
        case (.startSet, .ready): startSet(at: date)
        case (.finishSet, .lift): finishSet(at: date)
        case (.finishSet, .work(let countdown)) where countdown.starts <= date: finishSet(at: date)
        case (.addRest, .rest): extendRest()
        case (.skipRest, .rest): skipRest(at: date)
        // Le repos vient de finir, mais l'écran verrouillé l'affichait encore.
        case (.skipRest, .ready) where workout.restEndedAt != nil: skipRest(at: date)
        default: break
        }
    }

    /// L'étape à afficher dans l'app. Sans le poids, pour ne pas changer à chaque réglage.
    var currentStage: WorkoutStage? { state(weight: nil)?.now }

    /// L'étape à afficher et celle qui suivra à la fin du décompte.
    var workoutState: WorkoutState? { state(weight: currentExercise.flatMap { entry(for: $0).weightLabel }) }

    private func state(weight: String?) -> WorkoutState? {
        guard let workout, let program = program(workout.programId) else { return nil }
        guard let exercise = currentExercise else { return WorkoutState(now: Self.doneStage) }
        var stage = Self.stage(for: exercise)
        if let weight { stage.detail += " · \(weight)" }
        switch workout.phase {
        case .ready:
            stage.start = workout.restEndedAt
            return WorkoutState(now: stage)
        case .lift:
            stage.kind = .work
            return WorkoutState(now: stage)
        case .rest(let countdown):
            return WorkoutState(now: Self.restStage(before: exercise, from: countdown.starts, to: countdown.ends), next: stage)
        case .work(let countdown):
            stage.kind = .work
            stage.start = countdown.starts
            stage.end = countdown.ends
            guard let following = Self.exercise(after: exercise, in: program) else { return WorkoutState(now: stage, next: Self.doneStage) }
            let restEnds = countdown.ends.addingTimeInterval(Double(exercise.restSeconds))
            let next = exercise.restSeconds > 0
                ? Self.restStage(before: following, from: countdown.ends, to: restEnds) : Self.stage(for: following)
            return WorkoutState(now: stage, next: next)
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
        WorkoutStage(kind: exercise.completedSets > 0 ? .ready : .intro, title: exercise.name, detail: exercise.setLabel,
                     amount: exercise.amountLabel, set: exercise.completedSets + 1)
    }

    private static func restStage(before exercise: Exercise, from start: Date, to end: Date) -> WorkoutStage {
        let isNew = exercise.completedSets == 0
        return WorkoutStage(kind: .rest, title: "Repos", detail: "Ensuite : \(isNew ? exercise.name : exercise.setLabel.lowercased())",
                            set: exercise.completedSets + 1, isNewExercise: isNew, start: start, end: end)
    }

    /// L'exercice à faire une fois la série en cours validée.
    private static func exercise(after exercise: Exercise, in program: WorkoutProgram) -> Exercise? {
        var program = program
        guard let i = program.exercises.firstIndex(where: { $0.id == exercise.id }) else { return nil }
        program.exercises[i].complete(exercise.completedSets + 1, with: SetLog(reps: exercise.reps))
        return program.nextExercise(from: exercise.id)
    }

    /// Temps réel si la séance a été suivie dans l'app, sinon durée prévue pour les séries faites.
    func suggestedMinutes(for program: WorkoutProgram, now: Date = .now) -> Int {
        let startedAt = workout?.programId == program.id ? workout?.startedAt : nil
        let elapsed = startedAt.map { Int(now.timeIntervalSince($0) / 60) } ?? 0
        let planned = Int((Double(program.plannedMinutes) * program.completionRate).rounded())
        return min(max((10...240).contains(elapsed) ? elapsed : planned, 5), 240)
    }

    func finishWorkout(_ programId: String, minutes: Int, date: Date = .now) {
        guard let program = program(programId), program.completedSets > 0 else { return }
        sessions.insert(WorkoutSession(
            id: UUID().uuidString, date: date, programId: program.id, programName: program.name,
            completedExercises: program.completedCount, totalExercises: program.exercises.count,
            caloriesBurned: program.burnedCalories(weight: weight), durationMinutes: minutes,
            exercises: program.exercises.map(\.log)
        ), at: 0)
        discardWorkout(programId)
        sessionsChanged()
    }

    private func endWorkout() {
        workout = nil
        draft = nil
    }

    /// Remet les séries à zéro sans rien enregistrer.
    func discardWorkout(_ programId: String) {
        if workout?.programId == programId { endWorkout() }
        updateProgram(programId) { program in
            for i in program.exercises.indices { program.exercises[i].complete(0, with: SetLog(reps: 0)) }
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
        if workout?.programId == id { endWorkout() }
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
            draft = nil
        }
    }

    /// Valeurs proposées pour un nouvel exercice : celles du dernier ajouté.
    func exerciseTemplate(for programId: String) -> Exercise? {
        program(programId)?.exercises.last ?? customPrograms.last { !$0.exercises.isEmpty }?.exercises.last
    }

    /// L'ordre ne se change que dans une séance personnelle, même en cours.
    func moveExercises(from source: IndexSet, to destination: Int, in programId: String) {
        guard program(programId)?.isCustom == true else { return }
        updateProgram(programId) { program in
            let moved = source.map { program.exercises[$0] }
            let offset = destination - source.count { $0 < destination }
            for index in source.reversed() { program.exercises.remove(at: index) }
            program.exercises.insert(contentsOf: moved, at: offset)
        }
    }

    func updateExercise(_ exercise: Exercise, in programId: String) {
        updateProgram(programId) { program in
            guard let i = program.exercises.firstIndex(where: { $0.id == exercise.id }) else { return }
            program.exercises[i] = exercise
        }
        if workout?.programId == programId, workout?.exerciseId == exercise.id {
            workout?.exerciseId = program(programId)?.nextExercise(from: exercise.id)?.id
            workout?.phase = .ready
            draft = nil
        }
    }

    private func updateProgram(_ id: String, _ change: (inout WorkoutProgram) -> Void) {
        guard let i = programs.firstIndex(where: { $0.id == id }) else { return }
        change(&programs[i])
        storage.save(programs, Key.programs)
    }

    // MARK: - Alimentation

    func addFood(_ item: FoodItem, to type: MealType) { addFoods([item], to: type) }

    func addFoods(_ items: [FoodItem], to type: MealType) {
        guard !items.isEmpty else { return }
        if let i = todayIndex(of: type) {
            meals[i].items += items
        } else {
            meals.append(Meal(id: UUID().uuidString, type: type, date: today.lowerBound, items: items))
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
        meals.lastIndex { $0.type == type && today.contains($0.date) }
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
        endWorkout()
        plan = nil
        profile = nil
    }

    // MARK: - Mises à jour

    private func sessionsChanged() {
        storage.save(sessions, Key.sessions)
        refreshStats()
        refreshPerformances()
    }

    private func refreshPerformances() {
        var last: [String: ExerciseLog] = [:]
        // De la plus récente à la plus ancienne : la première trouvée est la bonne.
        for exercise in sessions.lazy.compactMap(\.exercises).joined() where !exercise.sets.isEmpty && last[exercise.key] == nil {
            last[exercise.key] = exercise
        }
        lastPerformances = last
    }

    private func mealsChanged() {
        storage.save(meals, Key.meals)
        refreshMeals()
        refreshStats()
    }

    private func refreshStats() {
        stats = FitnessStats(sessions: sessions, meals: meals, today: today.lowerBound)
    }

    private func refreshMeals() {
        let current = meals.filter { today.contains($0.date) }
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
