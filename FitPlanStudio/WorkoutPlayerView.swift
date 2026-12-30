import SwiftUI

/// La séance en plein écran : un écran par série, un par repos, et le nom de chaque exercice avant de le commencer.
struct WorkoutPlayerView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showSets = false
    @State private var showFinish = false
    @State private var lastTap = Date.distantPast
    @State private var isLeadIn = false

    var body: some View {
        NavigationStack {
            if let workout = store.workout, let program = store.program(workout.programId), let stage = store.currentStage {
                content(program, workout, stage)
            }
        }
        .onAppear { setOnScreen(true) }
        .onDisappear { setOnScreen(false) }
        .onChange(of: store.workout == nil) { _, ended in if ended { Router.shared.isPlayerShown = false } }
    }

    /// Pendant une séance, l'écran reste allumé.
    private func setOnScreen(_ shown: Bool) {
        UIApplication.shared.isIdleTimerDisabled = shown
        WorkoutAlerts.shared.isWorkoutOnScreen = shown
    }

    private func content(_ program: WorkoutProgram, _ workout: ActiveWorkout, _ stage: WorkoutStage) -> some View {
        let tint = stage.tint(program.style)
        return ZStack {
            tint.opacity(0.16).ignoresSafeArea()
            VStack(spacing: 0) {
                if stage.kind != .done {
                    ExerciseStrip(program: program, currentId: workout.exerciseId) { exercise in
                        if exercise.isCompleted { showSets = true } else { store.selectExercise(exercise.id) }
                    }
                }
                ZStack {
                    // Une identité par étape : chaque série arrive comme une nouvelle page.
                    StagePage(program: program, exercise: store.currentExercise, stage: stage, tint: tint)
                        .id(StagePage.ID(exercise: workout.exerciseId, stage: stage))
                        .transition(reduceMotion ? .opacity : .push(from: .trailing))
                }
            }
        }
        .animation(.smooth(duration: 0.35), value: StagePage.ID(exercise: workout.exerciseId, stage: stage))
        .animation(.smooth, value: tint)
        .safeAreaBar(edge: .bottom) { controls(program, stage, tint) }
        .task(id: stage.start) {
            let wait = stage.kind == .work ? stage.start?.timeIntervalSinceNow ?? 0 : 0
            isLeadIn = wait > 0
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            if !Task.isCancelled { isLeadIn = false }
        }
        .sensoryFeedback(trigger: stage.kind) { _, kind in
            switch kind {
            case .work: return .impact(weight: .heavy)
            case .rest, .done: return .success
            case .ready, .intro: return .warning
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Réduire", systemImage: "chevron.down") { Router.shared.isPlayerShown = false }
            }
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(program.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                    Text(workout.startedAt, style: .timer).font(.footnote).monospacedDigit().foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .accessibilityLabel("Durée de la séance")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Terminer") {
                    if program.completedSets > 0 { showFinish = true } else { store.discardWorkout(program.id) }
                }
            }
        }
        .sheet(isPresented: $showSets) { WorkoutSetsView(program: program) }
        .sheet(isPresented: $showFinish) {
            FinishWorkoutView(program: program, minutes: store.suggestedMinutes(for: program)) { Router.shared.showSummary() }
        }
    }

    @ViewBuilder
    private func controls(_ program: WorkoutProgram, _ stage: WorkoutStage, _ tint: Color) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                switch stage.kind {
                case .done:
                    mainButton("Enregistrer la séance", tint) {
                        store.finishWorkout(program.id, minutes: store.suggestedMinutes(for: program))
                        Router.shared.showSummary()
                    }
                case .rest:
                    Button { store.perform(.addRest) } label: {
                        Text("+15 s").font(.headline).padding(.horizontal, 6)
                    }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.extraLarge).tint(tint)
                    .accessibilityLabel("Ajouter 15 secondes de repos")
                    mainButton(stage.actionTitle, tint) { store.perform(.skipRest) }
                case .work where isLeadIn || (stage.start ?? .distantPast) > .now:
                    // Pendant le « 3, 2, 1 », il est encore temps d'annuler.
                    mainButton("Annuler", .gray) { store.cancelSet() }
                case .intro, .ready, .work:
                    mainButton(stage.actionTitle, tint) { if let action = stage.action { store.perform(action) } }
                }
            }
            Button(stage.kind == .done ? "Modifier la durée ou abandonner" : "Voir toutes les séries",
                   systemImage: stage.kind == .done ? "slider.horizontal.3" : "list.bullet") {
                if stage.kind == .done { showFinish = true } else { showSets = true }
            }
            .font(.subheadline.weight(.medium)).tint(.primary)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private func mainButton(_ title: String, _ tint: Color, perform: @escaping () -> Void) -> some View {
        Button {
            // Le bouton reste à la même place d'une étape à l'autre : un double appui n'en saute pas une.
            guard Date.now.timeIntervalSince(lastTap) > 0.4 else { return }
            lastTap = .now
            perform()
        } label: {
            Text(title).font(.headline).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent).controlSize(.extraLarge).tint(tint)
    }
}

// MARK: - Une étape

private struct StagePage: View {
    struct ID: Hashable {
        let exercise: String?
        let kind: WorkoutStage.Kind
        let set: Int

        init(exercise: String?, stage: WorkoutStage) {
            // Lancer une série anime le cadran sur place, sans changer de page.
            self.exercise = exercise
            kind = stage.kind == .work && stage.set > 1 ? .ready : stage.kind
            set = stage.set
        }
    }

    @Environment(DataStore.self) private var store
    let program: WorkoutProgram
    let exercise: Exercise?
    let stage: WorkoutStage
    let tint: Color

    var body: some View {
        // `ViewThatFits` remesurait toute la page à chaque changement.
        GeometryReader { geometry in
            ScrollView {
                page.frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
    }

    @ViewBuilder
    private var page: some View {
        if let exercise {
            switch stage.kind {
            case .intro: intro(exercise)
            case .rest: rest(exercise)
            default: working(exercise)
            }
        } else {
            WorkoutDoneView(program: program, minutes: store.suggestedMinutes(for: program))
        }
    }

    private var position: String {
        let index = program.exercises.firstIndex { $0.id == exercise?.id } ?? 0
        return "Exercice \(index + 1) sur \(program.exercises.count)"
    }

    private func intro(_ exercise: Exercise) -> some View {
        VStack(spacing: 22) {
            Text(position).font(.headline).foregroundStyle(tint)
            IconTile(symbol: program.style.symbol, color: tint, size: 84).modifier(PopIn(delay: 0.05))
            Text(exercise.name)
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center).minimumScaleFactor(0.6)
                .modifier(PopIn(delay: 0.15))
            Text(exercise.sets > 1 ? "\(exercise.sets) séries de \(exercise.amountLabel)" : exercise.amountLabel)
                .font(.title3.weight(.medium)).foregroundStyle(.secondary)
            SetBadges(exercise: exercise, tint: tint, isStaggered: true)
            lastPerformance(exercise)
            if let notes = exercise.notes {
                Text(notes).font(.subheadline).foregroundStyle(.secondary)
            }
            overtime
        }
        .padding(.horizontal, 24).padding(.vertical, 12)
    }

    private func working(_ exercise: Exercise) -> some View {
        VStack(spacing: 18) {
            VStack(spacing: 4) {
                Text(exercise.name).font(.title2.weight(.bold)).multilineTextAlignment(.center)
                SetTitle(exercise: exercise, tint: tint)
                lastPerformance(exercise)
            }
            StageDial(stage: stage, tint: tint).frame(width: 216, height: 216)
            EntryAdjuster(exercise: exercise, tint: tint)
            SetBadges(exercise: exercise, tint: tint)
            // Hauteur fixe : rien ne bouge quand la série démarre.
            VStack(spacing: 4) {
                if stage.kind == .ready {
                    Text("À toi !").font(.headline)
                    overtime
                } else {
                    Text(exercise.notes ?? (stage.countdown == nil ? "Ajuste si tu en fais plus ou moins." : "Mets-toi en place et tiens jusqu'au bout !"))
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            .frame(minHeight: 44, alignment: .top)
        }
        .padding(.horizontal, 20).padding(.vertical, 10)
    }

    private func rest(_ exercise: Exercise) -> some View {
        VStack(spacing: 18) {
            StageDial(stage: stage, tint: tint).frame(width: 216, height: 216)
            if let last = store.lastSet {
                VStack(spacing: 8) {
                    Text(last.exercise.id == exercise.id ? "Ta série \(last.index + 1)" : "Ta série \(last.index + 1) · \(last.exercise.name)")
                        .font(.subheadline.weight(.medium)).foregroundStyle(.secondary).lineLimit(1)
                    LastSetAdjuster(exercise: last.exercise, index: last.index, programId: program.id, tint: tint)
                }
            }
            VStack(spacing: 6) {
                Text(stage.isNewExercise ? "Exercice suivant" : "Ensuite").font(.subheadline).foregroundStyle(.secondary)
                Text(exercise.name).font(.title3.weight(.semibold)).multilineTextAlignment(.center)
                Text("\(exercise.setLabel) · \(exercise.amountLabel)").font(.subheadline).foregroundStyle(.secondary)
            }
            SetBadges(exercise: exercise, tint: program.style.color)
        }
        .padding(.horizontal, 20).padding(.vertical, 10)
    }

    @ViewBuilder
    private func lastPerformance(_ exercise: Exercise) -> some View {
        if let last = store.lastPerformances[exercise.key] {
            Text("Dernière fois : \(last.summary)")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
    }

    /// Temps écoulé depuis la fin du repos.
    @ViewBuilder
    private var overtime: some View {
        if let end = stage.start {
            TimelineView(.periodic(from: end, by: 1)) { context in
                let seconds = max(0, context.date.timeIntervalSince(end)).rounded(.down)
                Text("Repos fini depuis \(Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)))")
                    .font(.subheadline).monospacedDigit().foregroundStyle(.orange)
            }
        }
    }
}

// MARK: - Réglages

// Des vues à part : un appui sur + ne redessine qu'elles, pas toute la page.

private struct SetTitle: View {
    @Environment(DataStore.self) private var store
    let exercise: Exercise
    let tint: Color

    var body: some View {
        Text([exercise.setLabel, store.entry(for: exercise).weightLabel].compactMap { $0 }.joined(separator: " · "))
            .font(.title3.weight(.semibold)).foregroundStyle(tint).contentTransition(.numericText())
    }
}

private struct EntryAdjuster: View {
    @Environment(DataStore.self) private var store
    let exercise: Exercise
    let tint: Color

    var body: some View {
        SetAdjuster(unit: exercise.unit, tint: tint, showsAmount: exercise.unit == .reps, log: store.entry(for: exercise)) {
            store.setEntry($0)
        }
    }
}

/// Corrige la série que l'on vient de finir. Elle n'est enregistrée qu'une fois le réglage posé.
private struct LastSetAdjuster: View {
    @Environment(DataStore.self) private var store
    let exercise: Exercise
    let index: Int
    let programId: String
    let tint: Color
    @State private var edited: SetLog?

    var body: some View {
        SetAdjuster(unit: exercise.unit, tint: tint, log: edited ?? exercise.logs[index]) { edited = $0 }
            .task(id: edited) {
                try? await Task.sleep(for: .seconds(0.4))
                if !Task.isCancelled { save() }
            }
            .onDisappear { save() }
    }

    private func save() {
        guard let edited else { return }
        store.updateLog(edited, at: index, exercise: exercise.id, in: programId)
        self.edited = nil
    }
}

// MARK: - Vue d'ensemble

/// Tous les exercices de la séance et leur avancement. Toucher un exercice y va directement.
private struct ExerciseStrip: View {
    let program: WorkoutProgram
    let currentId: String?
    let onSelect: (Exercise) -> Void

    var body: some View {
        let color = program.style.color
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(program.exercises) { exercise in
                        let isCurrent = exercise.id == currentId
                        Button { onSelect(exercise) } label: {
                            HStack(spacing: 6) {
                                Text(exercise.name).lineLimit(1)
                                if exercise.isCompleted {
                                    Image(systemName: "checkmark").font(.caption.weight(.bold))
                                } else {
                                    Text("\(exercise.completedSets)/\(exercise.sets)").monospacedDigit().opacity(0.75)
                                }
                            }
                            .font(.subheadline.weight(isCurrent ? .semibold : .regular))
                            .foregroundStyle(isCurrent ? .white : exercise.isCompleted ? color : .primary)
                            .padding(.horizontal, 14).frame(height: 38)
                            .background(isCurrent ? color : Color(.tertiarySystemFill), in: .capsule)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isCurrent ? .isSelected : [])
                        .id(exercise.id)
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            .onChange(of: currentId, initial: true) { _, id in
                withAnimation(.smooth) { proxy.scrollTo(id, anchor: .center) }
            }
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Cadran

private struct StageDial: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let stage: WorkoutStage
    let tint: Color
    private let lineWidth: CGFloat = 16

    private var isWorking: Bool { stage.kind == .work }

    var body: some View {
        ZStack {
            Circle().inset(by: lineWidth / 2).stroke(tint.opacity(0.2), lineWidth: lineWidth)
            if let countdown = stage.countdown {
                CountdownRing(countdown: countdown, tint: tint, lineWidth: lineWidth)
                VStack(spacing: -2) {
                    if stage.kind == .rest { Text("Repos").font(.headline).foregroundStyle(tint) }
                    clock(countdown)
                }
            } else {
                Circle().inset(by: lineWidth / 2)
                    .trim(from: 0, to: isWorking ? 1 : 0)
                    .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .opacity(isWorking ? 1 : 0)
                    .animation(.easeOut(duration: 0.7), value: isWorking)
                bigText(stage.amount)
                    .keyframeAnimator(initialValue: 1.0, trigger: isWorking) { $0.scaleEffect($1) } keyframes: { _ in
                        SpringKeyframe(reduceMotion ? 1 : 1.25, duration: 0.2)
                        SpringKeyframe(1, duration: 0.5)
                    }
            }
            if isWorking, !reduceMotion { LaunchBurst(tint: tint, delay: max(0, stage.start?.timeIntervalSinceNow ?? 0)) }
        }
        .accessibilityElement(children: .combine)
    }

    /// Avant le départ : « 3, 2, 1 ». Ensuite, le temps restant.
    private func clock(_ countdown: ClosedRange<Date>) -> some View {
        TimelineView(.periodic(from: countdown.lowerBound.addingTimeInterval(-DataStore.leadIn), by: 1)) { context in
            let wait = countdown.lowerBound.timeIntervalSince(context.date)
            if wait > 0.01 {
                let count = Int(wait.rounded(.up))
                Text("\(count)")
                    .font(.system(size: 108, weight: .heavy, design: .rounded)).foregroundStyle(tint)
                    .modifier(PopIn(delay: 0)).id(count)
                    .sensoryFeedback(.impact, trigger: count, condition: { _, _ in true })
            } else {
                let total = countdown.upperBound.timeIntervalSince(countdown.lowerBound)
                let left = min(max(0, countdown.upperBound.timeIntervalSince(context.date)).rounded(.up), total)
                bigText(Duration.seconds(left).formatted(.time(pattern: .minuteSecond)))
                    .contentTransition(.numericText(countsDown: true)).animation(.snappy, value: left)
            }
        }
    }

    private func bigText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 52, weight: .semibold, design: .rounded)).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, 28)
    }
}

/// Onde qui part du cadran au lancement d'une série.
private struct LaunchBurst: View {
    let tint: Color
    let delay: TimeInterval
    @State private var isStarted = false
    @State private var isExpanded = false

    var body: some View {
        Circle().stroke(tint, lineWidth: 6)
            .scaleEffect(isExpanded ? 1.35 : 0.95).opacity(isStarted && !isExpanded ? 0.9 : 0)
            .task {
                try? await Task.sleep(for: .seconds(delay))
                isStarted = true
                withAnimation(.easeOut(duration: 0.8)) { isExpanded = true }
            }
            .accessibilityHidden(true)
    }
}

// MARK: - Séries

/// Une pastille numérotée par série : faite, en cours ou à venir.
private struct SetBadges: View {
    let exercise: Exercise
    let tint: Color
    var isStaggered = false

    var body: some View {
        if exercise.sets > 1 {
            Group {
                // Six pastilles tiennent sur le plus petit iPhone.
                if exercise.sets <= 6 {
                    badges
                } else {
                    ScrollView(.horizontal) { badges.padding(.horizontal, 24) }.scrollIndicators(.hidden)
                        .defaultScrollAnchor(UnitPoint(x: Double(exercise.completedSets) / Double(exercise.sets - 1), y: 0.5))
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(Format.count(exercise.completedSets, "série")) sur \(exercise.sets)")
        }
    }

    private var badges: some View {
        HStack(spacing: 12) {
            ForEach(0..<exercise.sets, id: \.self) { index in
                let badge = badge(index)
                if isStaggered { badge.modifier(PopIn(delay: 0.3 + 0.07 * Double(index))) } else { badge }
            }
        }
        .padding(.vertical, 6)
    }

    private func badge(_ index: Int) -> some View {
        let isDone = index < exercise.completedSets
        let isCurrent = index == exercise.completedSets
        return ZStack {
            Circle().fill(isDone ? tint : Color(.tertiarySystemFill))
            if isCurrent { Circle().strokeBorder(tint, lineWidth: 3) }
            if isDone {
                Image(systemName: "checkmark").font(.headline).foregroundStyle(.white)
            } else {
                Text("\(index + 1)").font(.system(.headline, design: .rounded))
                    .foregroundStyle(isCurrent ? .primary : .secondary)
            }
        }
        .frame(width: 38, height: 38)
        .scaleEffect(isCurrent ? 1.14 : 1)
    }
}

/// Fait apparaître un élément avec un léger rebond.
struct PopIn: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let delay: Double
    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isShown || reduceMotion ? 1 : 0.5).opacity(isShown ? 1 : 0)
            .onAppear { withAnimation(.bouncy(duration: 0.5).delay(delay)) { isShown = true } }
    }
}

// MARK: - Fin

private struct WorkoutDoneView: View {
    @Environment(DataStore.self) private var store
    let program: WorkoutProgram
    let minutes: Int
    @State private var isComplete = false

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle().inset(by: 6).stroke(.green.opacity(0.2), lineWidth: 12)
                Circle().inset(by: 6).trim(from: 0, to: isComplete ? 1 : 0)
                    .stroke(.green, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90))
                Image(systemName: "checkmark").font(.system(size: 54, weight: .bold)).foregroundStyle(.green)
                    .modifier(PopIn(delay: 0.45))
            }
            .frame(width: 130, height: 130)
            .onAppear { withAnimation(.easeInOut(duration: 0.8)) { isComplete = true } }
            VStack(spacing: 6) {
                Text("Bravo !").font(.system(size: 36, weight: .bold, design: .rounded))
                Text("Séance terminée").font(.title3).foregroundStyle(.secondary)
            }
            HStack(alignment: .top) {
                fact("Durée", Format.duration(minutes))
                fact("Séries", "\(program.completedSets)")
                fact("Dépense", "\(program.burnedCalories(weight: store.weight)) kcal")
            }
            VStack(spacing: 0) {
                ForEach(program.exercises) { exercise in
                    if exercise.id != program.exercises.first?.id { Divider() }
                    HStack(spacing: 12) {
                        let isReached = exercise.isCompleted && exercise.logs.allSatisfy { $0.reps >= exercise.reps }
                        Image(systemName: isReached ? "checkmark.circle.fill" : "arrow.down.circle.fill")
                            .foregroundStyle(isReached ? .green : .orange)
                            .accessibilityLabel(isReached ? "Objectif atteint" : "Sous l'objectif")
                        VStack(alignment: .leading, spacing: 2) {
                            Text(exercise.name).font(.body.weight(.medium))
                            Text(exercise.log.summary).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 11)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 16)
            .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 24))
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(.title3, design: .rounded, weight: .semibold))
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Séance réduite

/// Rappelle la séance en cours au-dessus des onglets.
struct MiniPlayer: View {
    @Environment(DataStore.self) private var store

    var body: some View {
        if let workout = store.workout, let program = store.program(workout.programId), let stage = store.currentStage {
            Button { Router.shared.isPlayerShown = true } label: {
                HStack(spacing: 12) {
                    Image(systemName: stage.kind == .rest ? "timer" : program.style.symbol)
                        .font(.title3).foregroundStyle(stage.tint(program.style)).frame(width: 28)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(stage.title).font(.subheadline.weight(.semibold))
                        Text(stage.detail).font(.caption).foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    Spacer(minLength: 0)
                    if let countdown = stage.countdown {
                        Text(timerInterval: countdown, countsDown: true, showsHours: false)
                            .font(.headline).monospacedDigit().multilineTextAlignment(.trailing).frame(width: 60, alignment: .trailing)
                    } else {
                        Image(systemName: "chevron.up").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16).frame(maxHeight: .infinity).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Rouvre la séance en cours")
        }
    }
}
