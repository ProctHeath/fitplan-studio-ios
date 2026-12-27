import SwiftUI

struct WorkoutDetailView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let programId: String

    @State private var timedExercise: Exercise?
    @State private var showAddExercise = false
    @State private var showFinish = false
    @State private var startedAt: Date?

    var body: some View {
        if let program = store.program(programId) {
            content(program)
        }
    }

    private func content(_ program: WorkoutProgram) -> some View {
        List {
            Section {
                header(program)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            if !program.exercises.isEmpty {
                Section {
                    ForEach(program.exercises) { exercise in
                        ExerciseRow(exercise: exercise, color: program.category.color) {
                            startedAt = startedAt ?? .now
                            store.setCompleted(!exercise.isCompleted, exercise: exercise.id, in: programId)
                        } onTimer: {
                            startedAt = startedAt ?? .now
                            timedExercise = exercise
                        }
                        .deleteDisabled(!program.isCustom)
                    }
                    .onDelete { offsets in
                        store.removeFromCustomProgram(Set(offsets.map { program.exercises[$0].id }))
                    }
                } header: {
                    Text("Exercices")
                } footer: {
                    Text("Touche le chrono pour être guidé série par série.")
                }
            }

            if program.isCustom {
                Section {
                    Button("Créer un exercice", systemImage: "plus.circle.fill") { showAddExercise = true }
                }
                if let profile = store.profile {
                    suggestions(for: profile, existing: Set(program.exercises.map(\.name)))
                }
            }
        }
        .navigationTitle(program.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .safeAreaBar(edge: .bottom) {
            if program.completedCount > 0 {
                Button { showFinish = true } label: {
                    Text("Terminer la séance").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.extraLarge)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.smooth, value: program.completedCount > 0)
        .sensoryFeedback(.selection, trigger: program.completedCount)
        .fullScreenCover(item: $timedExercise) { exercise in
            ExerciseTimerView(exercise: exercise, color: program.category.color) {
                store.setCompleted(true, exercise: exercise.id, in: programId)
            }
        }
        .sheet(isPresented: $showAddExercise) { AddExerciseView() }
        .sheet(isPresented: $showFinish) {
            FinishWorkoutView(program: program, startedAt: startedAt) {
                startedAt = nil
                dismiss()
            }
        }
    }

    private func header(_ program: WorkoutProgram) -> some View {
        VStack(spacing: 14) {
            IconTile(symbol: program.category.symbol, color: program.category.color, size: 76)
            Text(program.description)
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if !program.exercises.isEmpty {
                HStack(alignment: .top) {
                    fact("Durée", Format.duration(program.plannedMinutes))
                    fact("Dépense", "\(program.calories(weight: store.weight, minutes: program.plannedMinutes)) kcal")
                    fact("Fait", "\(program.completedCount) / \(program.exercises.count)")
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
                            withAnimation { store.addToCustomProgram(suggestion.exercise) }
                        }
                        .labelStyle(.iconOnly).font(.title2).buttonStyle(.borderless)
                    }
                }
            }
        }
    }
}

private struct ExerciseRow: View {
    let exercise: Exercise
    let color: Color
    let onToggle: () -> Void
    let onTimer: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Button(action: onToggle) {
                HStack(spacing: 14) {
                    Image(systemName: exercise.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(exercise.isCompleted ? color : Color.secondary)
                        .contentTransition(.symbolEffect(.replace))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.name)
                            .foregroundStyle(exercise.isCompleted ? .secondary : .primary)
                        Text(exercise.summary).font(.subheadline).foregroundStyle(.secondary)
                        if let notes = exercise.notes {
                            Text(notes).font(.footnote).foregroundStyle(.tertiary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .accessibilityAddTraits(exercise.isCompleted ? .isSelected : [])

            Button("Chrono \(exercise.name)", systemImage: "timer", action: onTimer)
                .labelStyle(.iconOnly).font(.title3).foregroundStyle(color)
        }
        .buttonStyle(.borderless)
        .tint(.primary)
    }
}

private struct FinishWorkoutView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let program: WorkoutProgram
    let onDone: () -> Void
    @State private var minutes: Int

    init(program: WorkoutProgram, startedAt: Date?, onDone: @escaping () -> Void) {
        self.program = program
        self.onDone = onDone
        // Temps réel si la séance a été suivie dans l'app, sinon durée prévue pour les exercices faits.
        let elapsed = startedAt.map { Int(Date.now.timeIntervalSince($0) / 60) } ?? 0
        let planned = Int((Double(program.plannedMinutes) * program.completionRate).rounded())
        _minutes = State(initialValue: min(max(elapsed >= 10 ? elapsed : planned, 5), 240))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Exercices faits", value: "\(program.completedCount) sur \(program.exercises.count)")
                    Stepper("Durée : \(Format.duration(minutes))", value: $minutes, in: 5...240, step: 5)
                    LabeledContent("Dépense estimée") {
                        Text("\(program.calories(weight: store.weight, minutes: minutes)) kcal")
                            .fontWeight(.semibold).foregroundStyle(Color.burned).contentTransition(.numericText())
                    }
                } footer: {
                    Text("Calculé avec ton poids, la durée et l'intensité du programme.")
                }
            }
            .animation(.snappy, value: minutes)
            .navigationTitle("Séance terminée")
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
                        store.addToCustomProgram(Exercise(name: trimmedName, sets: sets, reps: amount, unit: unit, restSeconds: rest))
                        dismiss()
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
