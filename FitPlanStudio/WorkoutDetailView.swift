import SwiftUI

struct WorkoutDetailView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let programId: String

    @State private var expandedId: String?
    @State private var showAddExercise = false
    @State private var showFinish = false
    @State private var showEdit = false
    @State private var toDelete: WorkoutProgram?

    var body: some View {
        if let program = store.program(programId) {
            content(program)
        }
    }

    /// Pendant une séance, l'écran reste allumé.
    private func setOnScreen(_ active: Bool) {
        UIApplication.shared.isIdleTimerDisabled = active
        WorkoutAlerts.shared.isWorkoutOnScreen = active
    }

    private var isActive: Bool { store.workout?.programId == programId }

    private func content(_ program: WorkoutProgram) -> some View {
        ScrollViewReader { proxy in
            List {
                if !isActive {
                    Section {
                        header(program)
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                ForEach(program.exercises) { exercise in
                    exerciseSection(exercise, in: program)
                }

                if program.isCustom, !isActive {
                    Section {
                        Button("Créer un exercice", systemImage: "plus.circle.fill") { showAddExercise = true }
                    } footer: {
                        if !program.exercises.isEmpty { Text("Balaye un exercice vers la gauche pour le retirer.") }
                    }
                    if let profile = store.profile {
                        suggestions(for: profile, existing: Set(program.exercises.map(\.name)))
                    }
                }
            }
            .listSectionSpacing(.compact)
            .onChange(of: store.workout) { _, _ in expandedId = nil }
            .onChange(of: store.workout?.exerciseId) { _, id in
                guard isActive, let id else { return }
                withAnimation(.smooth) { proxy.scrollTo(id, anchor: .center) }
            }
        }
        .navigationTitle(program.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .toolbar { toolbar(program) }
        .safeAreaBar(edge: .bottom) {
            if !program.exercises.isEmpty {
                WorkoutPanel(program: program) { showFinish = true }
            }
        }
        .animation(.smooth, value: store.workout)
        .animation(.smooth, value: expandedId)
        .sensoryFeedback(.selection, trigger: program.completedSets)
        .sensoryFeedback(.success, trigger: store.workout?.phase) { old, _ in
            if case .rest = old { return true }
            return false
        }
        .onAppear { setOnScreen(isActive) }
        .onChange(of: isActive) { _, active in setOnScreen(active) }
        .onDisappear { setOnScreen(false) }
        .sheet(isPresented: $showAddExercise) { AddExerciseView(programId: programId) }
        .sheet(isPresented: $showFinish) {
            FinishWorkoutView(program: program, startedAt: isActive ? store.workout?.startedAt : nil) { dismiss() }
        }
        .sheet(isPresented: $showEdit) {
            ProgramEditor(program: program) { store.editProgram(programId, name: $0, style: $1) }
        }
        .deleteProgramAlert($toDelete) { id in
            dismiss()
            store.deleteProgram(id)
        }
    }

    @ToolbarContentBuilder
    private func toolbar(_ program: WorkoutProgram) -> some ToolbarContent {
        if program.completedSets > 0 || isActive {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Terminer") {
                    if program.completedSets > 0 { showFinish = true } else { store.discardWorkout(programId) }
                }
            }
        } else if program.isCustom {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Options", systemImage: "ellipsis") {
                    Button("Modifier", systemImage: "pencil") { showEdit = true }
                    Button("Supprimer", systemImage: "trash", role: .destructive) { toDelete = program }
                }
            }
        }
    }

    /// L'exercice en cours est déplié : une ligne par série.
    private func exerciseSection(_ exercise: Exercise, in program: WorkoutProgram) -> some View {
        let isOpen = exercise.id == (expandedId ?? (isActive ? store.workout?.exerciseId : nil))
        let color = program.style.color
        return Section {
            Button {
                if isActive, !exercise.isCompleted {
                    expandedId = nil
                    store.selectExercise(exercise.id)
                } else {
                    expandedId = expandedId == exercise.id ? nil : exercise.id
                }
            } label: {
                ExerciseHeader(exercise: exercise, color: color, isOpen: isOpen)
            }
            .id(exercise.id)
            .swipeActions {
                if program.isCustom {
                    Button("Retirer", systemImage: "trash", role: .destructive) {
                        store.removeExercise(exercise.id, from: programId)
                    }
                }
            }
            if isOpen {
                ForEach(0..<exercise.sets, id: \.self) { index in
                    let isDone = index < exercise.completedSets
                    Button {
                        store.setCompletedSets(isDone ? index : index + 1, exercise: exercise.id, in: programId)
                    } label: {
                        SetRow(exercise: exercise, index: index, color: color,
                               isNext: isActive && index == exercise.completedSets)
                    }
                }
            }
        }
        .tint(.primary)
    }

    private func header(_ program: WorkoutProgram) -> some View {
        VStack(spacing: 14) {
            IconTile(symbol: program.style.symbol, color: program.style.color, size: 76)
            Text(program.description)
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if !program.exercises.isEmpty {
                HStack(alignment: .top) {
                    fact("Durée", Format.duration(program.plannedMinutes))
                    fact("Dépense", "\(program.calories(weight: store.weight, minutes: program.plannedMinutes)) kcal")
                    fact("Séries", program.completedSets > 0 ? "\(program.completedSets) / \(program.totalSets)" : "\(program.totalSets)")
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(.title3, design: .rounded, weight: .semibold)).contentTransition(.numericText())
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func suggestions(for profile: UserProfile, existing: Set<String>) -> some View {
        let list = ProgramLibrary.suggestions(for: profile).filter { !existing.contains($0.name) }
        if !list.isEmpty {
            Section("Idées selon ton objectif") {
                ForEach(list) { suggestion in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(suggestion.name)
                            Text("\(suggestion.detail) · \(suggestion.exercise.summary)")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Ajouter \(suggestion.name)", systemImage: "plus.circle.fill") {
                            withAnimation { store.addExercise(suggestion.exercise, to: programId) }
                        }
                        .labelStyle(.iconOnly).font(.title2).buttonStyle(.borderless)
                    }
                }
            }
        }
    }
}

private struct ExerciseHeader: View {
    let exercise: Exercise
    let color: Color
    let isOpen: Bool

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).font(isOpen ? .headline : .body)
                    .foregroundStyle(exercise.isCompleted ? .secondary : .primary)
                Text(exercise.summary).font(.subheadline).foregroundStyle(.secondary)
                if isOpen, let notes = exercise.notes {
                    Text(notes).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if exercise.isCompleted {
                Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(color)
                    .accessibilityLabel("Terminé")
            } else {
                if exercise.completedSets > 0 {
                    Text("\(exercise.completedSets) / \(exercise.sets)")
                        .font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(color)
                }
                Image(systemName: "chevron.down").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
    }
}

private struct SetRow: View {
    let exercise: Exercise
    let index: Int
    let color: Color
    let isNext: Bool

    var body: some View {
        let isDone = index < exercise.completedSets
        HStack(spacing: 14) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(isDone || isNext ? color : Color.secondary)
                .contentTransition(.symbolEffect(.replace))
            Text(exercise.sets > 1 ? "Série \(index + 1)" : "Série unique")
                .fontWeight(isNext ? .semibold : .regular)
            Spacer(minLength: 0)
            Text(exercise.amountLabel).monospacedDigit().foregroundStyle(.secondary)
        }
        .foregroundStyle(isDone ? .secondary : .primary)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isDone ? .isSelected : [])
    }
}

private struct FinishWorkoutView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let program: WorkoutProgram
    let onDone: () -> Void
    @State private var minutes: Int
    @State private var confirmDiscard = false

    init(program: WorkoutProgram, startedAt: Date?, onDone: @escaping () -> Void) {
        self.program = program
        self.onDone = onDone
        // Temps réel si la séance a été suivie dans l'app, sinon durée prévue pour les séries faites.
        let elapsed = startedAt.map { Int(Date.now.timeIntervalSince($0) / 60) } ?? 0
        let planned = Int((Double(program.plannedMinutes) * program.completionRate).rounded())
        _minutes = State(initialValue: min(max((10...240).contains(elapsed) ? elapsed : planned, 5), 240))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Séries faites", value: "\(program.completedSets) sur \(program.totalSets)")
                    Stepper("Durée : \(Format.duration(minutes))", value: $minutes, in: 5...240, step: 5)
                    LabeledContent("Dépense estimée") {
                        Text("\(program.calories(weight: store.weight, minutes: minutes)) kcal")
                            .fontWeight(.semibold).foregroundStyle(Color.burned).contentTransition(.numericText())
                    }
                } footer: {
                    Text("Calculé avec ton poids, la durée et l'intensité du programme.")
                }
                Section {
                    Button("Abandonner sans enregistrer", role: .destructive) { confirmDiscard = true }
                }
            }
            .animation(.snappy, value: minutes)
            .alert("Abandonner la séance ?", isPresented: $confirmDiscard) {
                Button("Annuler", role: .cancel) {}
                Button("Abandonner", role: .destructive) {
                    dismiss()
                    store.discardWorkout(program.id)
                }
            } message: {
                Text("Les séries cochées seront remises à zéro.")
            }
            .navigationTitle("Terminer la séance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer", systemImage: "checkmark") {
                        store.finishWorkout(program.id, minutes: minutes)
                        dismiss()
                        onDone()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

private struct AddExerciseView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let programId: String
    @State private var name = ""
    @State private var sets = 3
    @State private var amount = 12
    @State private var unit = Exercise.Unit.reps
    @State private var rest = 60

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nom de l'exercice", text: $name)
                Section {
                    Stepper("Séries : \(sets)", value: $sets, in: 1...20)
                    Picker("Compter en", selection: $unit) {
                        ForEach(Exercise.Unit.allCases) { Text($0.label).tag($0) }
                    }
                    Stepper("\(unit.label) : \(amount)", value: $amount, in: 1...300, step: unit == .seconds ? 5 : 1)
                    Stepper("Repos : \(rest) s", value: $rest, in: 0...300, step: 15)
                }
            }
            .onChange(of: unit) { _, unit in
                switch unit {
                case .reps: amount = 12
                case .seconds: amount = 30
                case .minutes: amount = 5
                }
            }
            .navigationTitle("Nouvel exercice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ajouter", systemImage: "checkmark") {
                        store.addExercise(
                            Exercise(name: trimmedName, sets: sets, reps: amount, unit: unit, restSeconds: rest), to: programId)
                        dismiss()
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
