import SwiftUI

struct WorkoutDetailView: View {
    @EnvironmentObject var dataStore: DataStore
    let programId: String
    @State private var showCompletedAlert = false
    @State private var showAddExercise = false

    init(program: WorkoutProgram) {
        self.programId = program.id
    }

    private var program: WorkoutProgram? {
        dataStore.programs.first { $0.id == programId }
    }

    var body: some View {
        ZStack {
            DesignSystem.liquidGlassBackground

            if let prog = program {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        headerSection(prog)
                        VStack(spacing: 16) {
                            progressSection(prog)
                            exercisesSection(prog)
                            if prog.isCustom { addExerciseButton }
                            suggestionsSection
                            if !prog.exercises.isEmpty { finishButton(prog) }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 100)
                    }
                }
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden(true)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) { backButton }
                }
                .alert("Terminer la séance ?", isPresented: $showCompletedAlert) {
                    Button("Annuler", role: .cancel) {}
                    Button("Valider") {
                        withAnimation(.spring()) { dataStore.completeWorkout(program: prog) }
                    }
                } message: {
                    let estimated = (Double(prog.estimatedCalories) * prog.completionRate).formatted(.number.precision(.fractionLength(0)))
                    Text("\(prog.completedCount)/\(prog.exercises.count) exercices complétés\n≈ \(estimated) kcal brûlées")
                }
                .sheet(isPresented: $showAddExercise) {
                    AddExerciseSheet(programId: programId)
                }
            }
        }
    }

    @Environment(\.dismiss) private var dismiss

    private var backButton: some View {
        Button { dismiss() } label: {
            HStack(spacing: 4) {
                Image(systemName: "chevron.left").font(.system(size: 12, weight: .bold))
                Text("Retour").font(.system(size: 14))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(.ultraThinMaterial.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private func headerSection(_ prog: WorkoutProgram) -> some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: DesignSystem.categoryGradient(for: prog.category), startPoint: .topLeading, endPoint: .bottomTrailing)
                .frame(height: 200)
            VStack(alignment: .leading, spacing: 8) {
                Text(prog.category.emoji).font(.system(size: 36))
                Text(prog.name).font(.system(size: 26, weight: .black)).foregroundColor(.white)
                Text(prog.description).font(.system(size: 13)).foregroundColor(.white.opacity(0.8))
                HStack(spacing: 8) {
                    HeaderChip(icon: "timer", label: "\(prog.durationMinutes) min")
                    HeaderChip(icon: "flame.fill", label: "~\(prog.estimatedCalories) kcal")
                    HeaderChip(icon: "dumbbell.fill", label: "\(prog.exercises.count) exercices")
                }
            }
            .padding(EdgeInsets(top: 60, leading: 20, bottom: 20, trailing: 20))
        }
    }

    private func progressSection(_ prog: WorkoutProgram) -> some View {
        DesignSystem.glassCard {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Progression").font(.system(size: 13)).foregroundColor(DesignSystem.textSecondary)
                        Text("\(prog.completedCount) / \(prog.exercises.count)")
                            .font(.system(size: 28, weight: .heavy)).foregroundColor(DesignSystem.textPrimary)
                            .overlay(LinearGradient(colors: [DesignSystem.neonBlue, DesignSystem.neonPurple], startPoint: .leading, endPoint: .trailing)
                                .mask(Text("\(prog.completedCount) / \(prog.exercises.count)").font(.system(size: 28, weight: .heavy))))
                    }
                    Spacer()
                    ZStack {
                        Circle().stroke(DesignSystem.divider, lineWidth: 6).frame(width: 64, height: 64)
                        Circle().trim(from: 0, to: prog.completionRate)
                            .stroke(LinearGradient(colors: [DesignSystem.neonBlue, DesignSystem.neonPurple], startPoint: .leading, endPoint: .trailing),
                                    style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .frame(width: 64, height: 64).rotationEffect(.degrees(-90))
                        Text("\((prog.completionRate * 100).formatted(.number.precision(.fractionLength(0))))%")
                            .font(.system(size: 14, weight: .bold)).foregroundColor(DesignSystem.textPrimary)
                    }
                }
                NeonProgressBar(progress: prog.completionRate)
            }
            .padding()
        }
    }

    private func exercisesSection(_ prog: WorkoutProgram) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Exercices").font(.system(size: 18, weight: .bold)).foregroundColor(DesignSystem.textPrimary)
            LazyVStack(spacing: 10) {
                ForEach(Array(prog.exercises.enumerated()), id: \.element.id) { index, exercise in
                    ExerciseCardSwift(exercise: exercise, index: index + 1, programId: programId)
                }
            }
        }
    }

    private var addExerciseButton: some View {
        Button { showAddExercise = true } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill").foregroundColor(DesignSystem.neonBlue)
                Text("Ajouter un exercice").font(.system(size: 14, weight: .bold)).foregroundColor(DesignSystem.neonBlue)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    @ViewBuilder
    private var suggestionsSection: some View {
        if let profile = dataStore.profile {
            let suggestions = ExerciseAdvice.getExercisesForProfile(profile)
            if !suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Exercices suggérés").font(.system(size: 15, weight: .bold)).foregroundColor(DesignSystem.textPrimary)
                    ForEach(suggestions) { s in
                        SuggestionCardMini(suggestion: s) {
                            let ex = Exercise(id: "sug_\(UUID().uuidString)", name: s.name, sets: s.defaultSets, reps: s.defaultReps, restSeconds: s.defaultRest, category: s.category)
                            dataStore.addExerciseToCustom(ex)
                        }
                    }
                }
            }
        }
    }

    private func finishButton(_ prog: WorkoutProgram) -> some View {
        let hasDone = prog.completedCount > 0
        let label = hasDone ? "Terminer la séance (\(prog.completedCount)/\(prog.exercises.count))" : "Commencer la séance"

        return Button {
            if hasDone { showCompletedAlert = true }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: hasDone ? "checkmark.circle.fill" : "play.fill")
                Text(label)
            }
            .font(.headline).fontWeight(.bold)
            .foregroundColor(hasDone ? DesignSystem.neonCyan : DesignSystem.neonBlue)
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(hasDone ? DesignSystem.neonCyan.opacity(0.5) : DesignSystem.neonBlue.opacity(0.3), lineWidth: 1)
            )
        }
        .disabled(!hasDone)
        .opacity(hasDone ? 1 : 0.5)
    }
}

// MARK: - Exercise Card
struct ExerciseCardSwift: View {
    @EnvironmentObject var dataStore: DataStore
    let exercise: Exercise
    let index: Int
    let programId: String
    @State private var showTimer = false

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(exercise.isCompleted
                        ? AnyShapeStyle(LinearGradient(colors: [DesignSystem.neonBlue, DesignSystem.neonPurple], startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(DesignSystem.surface))
                    .frame(width: 32, height: 32)
                    .shadow(color: exercise.isCompleted ? DesignSystem.neonBlue.opacity(0.3) : .clear, radius: 8)
                if exercise.isCompleted {
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                } else {
                    Text("\(index)").font(.system(size: 13, weight: .bold)).foregroundColor(DesignSystem.textSecondary)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(exercise.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(exercise.isCompleted ? DesignSystem.textSecondary : DesignSystem.textPrimary)
                    .strikethrough(exercise.isCompleted)
                HStack(spacing: 6) {
                    MiniChip(label: "\(exercise.sets) séries", icon: "repeat")
                    MiniChip(label: "\(exercise.reps) reps", icon: "figure.strengthtraining.traditional")
                    MiniChip(label: "\(exercise.restSeconds)s repos", icon: "timer")
                }
                if let notes = exercise.notes {
                    HStack(spacing: 4) {
                        Image(systemName: "info.circle.fill").font(.system(size: 10)).foregroundColor(DesignSystem.textSecondary)
                        Text(notes).font(.system(size: 11)).italic().foregroundColor(DesignSystem.textSecondary).lineLimit(1)
                    }
                }
            }

            Spacer()

            VStack(spacing: 6) {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        dataStore.toggleExercise(programId: programId, exerciseId: exercise.id)
                    }
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(exercise.isCompleted ? Color.clear : DesignSystem.textSecondary.opacity(0.4), lineWidth: 2)
                            .fill(exercise.isCompleted
                                ? AnyShapeStyle(LinearGradient(colors: [DesignSystem.neonBlue, DesignSystem.neonPurple], startPoint: .topLeading, endPoint: .bottomTrailing))
                                : AnyShapeStyle(Color.clear))
                            .frame(width: 28, height: 28)
                            .shadow(color: exercise.isCompleted ? DesignSystem.neonBlue.opacity(0.3) : .clear, radius: 6)
                        if exercise.isCompleted {
                            Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundColor(.white)
                        }
                    }
                }

                Button { showTimer = true } label: {
                    Image(systemName: "timer")
                        .font(.system(size: 13)).foregroundColor(DesignSystem.neonCyan)
                        .frame(width: 30, height: 30)
                        .background(.ultraThinMaterial.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
                }
                .sheet(isPresented: $showTimer) {
                    TimerStartView(exerciseName: exercise.name, sets: exercise.sets, reps: exercise.reps, restSeconds: exercise.restSeconds)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(exercise.isCompleted ? DesignSystem.neonBlue.opacity(0.06) : DesignSystem.cardBg)
                .overlay(RoundedRectangle(cornerRadius: 16)
                    .stroke(exercise.isCompleted ? DesignSystem.neonBlue.opacity(0.5) : DesignSystem.divider, lineWidth: 1.2))
        )
    }
}

// MARK: - Timer (Flutter replica)
struct TimerStartView: View {
    let exerciseName: String
    let sets: Int
    let reps: Int
    let restSeconds: Int

    @Environment(\.dismiss) var dismiss
    @State private var currentSet = 1
    @State private var isResting = false
    @State private var isRunning = false
    @State private var isFinished = false
    @State private var secondsElapsed = 0
    @State private var restRemaining: Int = 0
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            DesignSystem.background.ignoresSafeArea()
            DesignSystem.AnimatedOrbs()

            VStack(spacing: 0) {
                header
                Spacer()
                if isFinished { finishedView }
                else if isResting { restModeView }
                else { workoutModeView }
                Spacer()
            }
        }
        .onDisappear { stopTimer() }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                    .padding(10).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
            }

            Spacer()

            Text(exerciseName)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(DesignSystem.textPrimary)
                .lineLimit(1)

            Spacer()

            Button { resetAll() } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                    .padding(10).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(.horizontal, 20).padding(.top, 12)
    }

    // MARK: - Workout Mode
    private var workoutModeView: some View {
        VStack(spacing: 24) {
            setIndicators
            timerRing
                .frame(width: 220, height: 220)
            infoBoxes
            actionButtons
        }
        .padding(20)
    }

    private var setIndicators: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(0..<sets, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 8)
                        .fill(i < currentSet - 1
                            ? AnyShapeStyle(LinearGradient(colors: [DesignSystem.neonBlue, DesignSystem.neonPurple], startPoint: .leading, endPoint: .trailing))
                            : i == currentSet - 1
                            ? AnyShapeStyle(LinearGradient(colors: [DesignSystem.neonBlue.opacity(0.6), DesignSystem.neonPurple.opacity(0.6)], startPoint: .leading, endPoint: .trailing))
                            : AnyShapeStyle(DesignSystem.divider))
                        .frame(width: i == currentSet - 1 ? 28 : 20, height: 6)
                }
            }
            Text("Série \(currentSet) sur \(sets)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(DesignSystem.textPrimary)
        }
    }

    private var timerRing: some View {
        ZStack {
            Circle()
                .stroke(DesignSystem.surface, lineWidth: 10)
                .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    LinearGradient(colors: [DesignSystem.neonBlue, DesignSystem.neonPurple],
                                   startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: secondsElapsed)

            VStack(spacing: 4) {
                Text(formatTime(secondsElapsed))
                    .font(.system(size: 44, weight: .black, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)
                    .contentTransition(.numericText())
                Text("\(reps) reps")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(DesignSystem.textSecondary)
            }
        }
    }

    private var progress: Double {
        if isResting {
            guard restSeconds > 0 else { return 0 }
            return min(Double(secondsElapsed) / Double(restSeconds), 1.0)
        } else {
            let totalSetTime = reps * sets
            guard totalSetTime > 0 else { return 0 }
            return min(Double(secondsElapsed) / Double(totalSetTime), 1.0)
        }
    }

    private var infoBoxes: some View {
        HStack(spacing: 12) {
            infoBox(label: "Séries", value: "\(currentSet)/\(sets)", icon: "repeat", color: DesignSystem.neonBlue)
            infoBox(label: "Reps", value: "\(reps)", icon: "figure.strengthtraining.traditional", color: DesignSystem.neonCyan)
            infoBox(label: "Repos", value: "\(restSeconds)s", icon: "timer", color: DesignSystem.accentOrange)
        }
    }

    private func infoBox(label: String, value: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(color)
                .padding(8)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(DesignSystem.textPrimary)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.2), lineWidth: 0.5))
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            glassButton(title: isRunning ? "Pause" : "Démarrer",
                       icon: isRunning ? "pause.fill" : "play.fill",
                       color: DesignSystem.neonBlue) {
                isRunning ? stopTimer() : startTimer()
            }

            glassButton(title: currentSet >= sets ? "Terminer ✅" : "Série suivante",
                       icon: "checkmark",
                       color: DesignSystem.accentGreen) {
                completeSet()
            }
        }
    }

    // MARK: - Rest Mode
    private var restModeView: some View {
        VStack(spacing: 32) {
            Text("REPOS")
                .font(.system(size: 36, weight: .black, design: .rounded))
                .foregroundColor(.clear)
                .overlay(LinearGradient(colors: [DesignSystem.accentOrange, Color(hex: "FFB800")],
                                         startPoint: .leading, endPoint: .trailing)
                    .mask(Text("REPOS").font(.system(size: 36, weight: .black, design: .rounded))))

            Text("Prochaine : Série \(currentSet + 1) sur \(sets)")
                .font(.system(size: 14))
                .foregroundColor(DesignSystem.textSecondary)

            ZStack {
                Circle()
                    .stroke(DesignSystem.surface, lineWidth: 10)
                    .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
                Circle()
                    .trim(from: 0, to: restProgress)
                    .stroke(
                        LinearGradient(colors: [DesignSystem.accentOrange, Color(hex: "FFB800")],
                                       startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 4) {
                    Text(formatTime(restRemaining))
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundColor(DesignSystem.accentOrange)
                        .contentTransition(.numericText())
                    Text("repos")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(DesignSystem.textSecondary)
                }
            }
            .frame(width: 220, height: 220)

            NeonProgressBar(progress: restProgress, gradientColors: [DesignSystem.accentOrange, Color(hex: "FFB800")])
                .padding(.horizontal, 40)

            Text("La récupération est essentielle pour la performance")
                .font(.system(size: 11))
                .foregroundColor(DesignSystem.textSecondary)
                .multilineTextAlignment(.center)

            glassButton(title: "Passer le repos", icon: "forward.fill", color: DesignSystem.accentOrange) {
                skipRest()
            }
        }
        .padding(20)
    }

    private var restProgress: Double {
        guard restSeconds > 0 else { return 1 }
        return Double(restRemaining) / Double(restSeconds)
    }

    // MARK: - Finished View
    private var finishedView: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [DesignSystem.accentGreen, DesignSystem.neonCyan],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 100, height: 100)
                    .shadow(color: DesignSystem.accentGreen.opacity(0.4), radius: 30, x: 0, y: 10)
                Image(systemName: "checkmark")
                    .font(.system(size: 40, weight: .black))
                    .foregroundColor(.white)
            }

            Text("Exercice terminé !")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundColor(DesignSystem.textPrimary)

            Text("\(sets) séries x \(reps) reps / Total: \(formatTime(secondsElapsed))")
                .font(.system(size: 14))
                .foregroundColor(DesignSystem.textSecondary)

            glassButton(title: "Retour au programme", icon: "arrow.left", color: DesignSystem.neonBlue) {
                dismiss()
            }

            Button("Recommencer cet exercice") { resetAll() }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(DesignSystem.textSecondary)
                .padding(.vertical, 8)
        }
        .padding(20)
    }

    // MARK: - Glass Button
    private func glassButton(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                Text(title)
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundColor(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.4), lineWidth: 1))
        }
    }

    // MARK: - Timer Logic
    private func startTimer() {
        timer?.invalidate()
        isRunning = true
        if !isResting { restRemaining = restSeconds }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if isResting {
                if restRemaining > 0 { restRemaining -= 1 }
                else { endRest() }
            } else {
                secondsElapsed += 1
            }
        }
    }

    private func stopTimer() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }

    private func completeSet() {
        stopTimer()
        if currentSet >= sets {
            isFinished = true
        } else {
            isResting = true
            restRemaining = restSeconds
            startTimer()
        }
    }

    private func endRest() {
        stopTimer()
        secondsElapsed = 0
        isResting = false
        currentSet += 1
        if currentSet > sets {
            isFinished = true
        }
    }

    private func skipRest() {
        stopTimer()
        isResting = false
        currentSet += 1
    }

    private func resetAll() {
        stopTimer()
        currentSet = 1
        isResting = false
        isRunning = false
        isFinished = false
        secondsElapsed = 0
        restRemaining = restSeconds
    }

    private func formatTime(_ total: Int) -> String {
        String(format: "%02d:%02d", total / 60, total % 60)
    }
}

// MARK: - Suggestion Card Mini
struct SuggestionCardMini: View {
    let suggestion: ExerciseSuggestion
    let onAdd: () -> Void

    var body: some View {
        DesignSystem.glassCard {
            HStack(spacing: 12) {
                Text(suggestion.emoji).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(suggestion.name).font(.system(size: 14, weight: .bold)).foregroundColor(DesignSystem.textPrimary)
                    Text(suggestion.description).font(.system(size: 10)).foregroundColor(DesignSystem.textSecondary).lineLimit(1)
                }
                Spacer()
                Button(action: onAdd) {
                    Image(systemName: "plus.circle.fill").font(.title3).foregroundColor(DesignSystem.neonBlue)
                }
            }
            .padding()
        }
    }
}

// MARK: - Add Exercise Sheet
struct AddExerciseSheet: View {
    let programId: String
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var sets = 3
    @State private var reps = 12
    @State private var rest = 60

    var body: some View {
        VStack(spacing: 20) {
            Capsule().fill(DesignSystem.divider).frame(width: 40, height: 4).padding(.top, 12)

            Text("Ajouter un exercice")
                .font(.title2).fontWeight(.bold).foregroundColor(DesignSystem.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            TextField("Nom de l'exercice", text: $name)
                .textFieldStyle(.plain).padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                .foregroundColor(DesignSystem.textPrimary)

            HStack(spacing: 12) {
                numberField("Séries", value: $sets)
                numberField("Reps", value: $reps)
                numberField("Repos (s)", value: $rest)
            }

            Button {
                guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                let ex = Exercise(id: "temp_\(UUID().uuidString)", name: name.trimmingCharacters(in: .whitespaces), sets: sets, reps: reps, restSeconds: rest)
                dataStore.addExerciseToCustom(ex)
                dismiss()
            } label: {
                HStack {
                    Image(systemName: "plus")
                    Text("Ajouter l'exercice")
                }
                .font(.headline).fontWeight(.bold)
                .foregroundColor(DesignSystem.neonBlue)
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(DesignSystem.neonBlue.opacity(0.4), lineWidth: 1))
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 28).fill(DesignSystem.surface).ignoresSafeArea())
    }

    private func numberField(_ label: String, value: Binding<Int>) -> some View {
        VStack(spacing: 8) {
            Text(label).font(.caption).foregroundColor(DesignSystem.textSecondary)
            HStack {
                Button { if value.wrappedValue > 1 { value.wrappedValue -= 1 } } label: {
                    Image(systemName: "minus").font(.caption)
                }
                Text("\(value.wrappedValue)")
                    .font(.system(size: 15, weight: .bold)).foregroundColor(DesignSystem.textPrimary)
                    .frame(minWidth: 30)
                Button { value.wrappedValue += 1 } label: {
                    Image(systemName: "plus").font(.caption)
                }
            }
            .foregroundColor(DesignSystem.neonBlue)
            .padding(.horizontal, 10).padding(.vertical, 8)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
        }
        .frame(maxWidth: .infinity)
    }
}
