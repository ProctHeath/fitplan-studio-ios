import SwiftUI

/// Crée un exercice, ou modifie celui qui est donné.
struct ExerciseEditor: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    private let programId: String
    private let exercise: Exercise?
    @State private var name: String
    @State private var sets: Int
    @State private var amount: Int
    @State private var unit: Exercise.Unit
    @State private var rest: Int

    init(programId: String, exercise: Exercise? = nil) {
        self.programId = programId
        self.exercise = exercise
        _name = State(initialValue: exercise?.name ?? "")
        _sets = State(initialValue: exercise?.sets ?? 3)
        _amount = State(initialValue: exercise?.reps ?? 12)
        _unit = State(initialValue: exercise?.unit ?? .reps)
        _rest = State(initialValue: exercise?.restSeconds ?? 60)
    }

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
            .navigationTitle(exercise == nil ? "Nouvel exercice" : "Modifier l'exercice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(exercise == nil ? "Ajouter" : "Enregistrer", systemImage: "checkmark") {
                        save()
                        dismiss()
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        let edited = Exercise(
            id: exercise?.id ?? UUID().uuidString, name: trimmedName, sets: sets, reps: amount, unit: unit,
            restSeconds: rest, completedSets: exercise?.completedSets ?? 0, notes: exercise?.notes)
        if exercise == nil { store.addExercise(edited, to: programId) } else { store.updateExercise(edited, in: programId) }
    }
}
