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
    @State private var added: [String] = []
    @FocusState private var isNaming: Bool

    /// `template` : valeurs reprises pour un nouvel exercice.
    init(programId: String, exercise: Exercise? = nil, template: Exercise? = nil) {
        self.programId = programId
        self.exercise = exercise
        let values = exercise ?? template
        _name = State(initialValue: exercise?.name ?? "")
        _sets = State(initialValue: values?.sets ?? 3)
        _amount = State(initialValue: values?.reps ?? 12)
        _unit = State(initialValue: values?.unit ?? .reps)
        _rest = State(initialValue: values?.restSeconds ?? 60)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nom de l'exercice", text: $name).focused($isNaming)
                    // Sous le nom, pour rester visible au-dessus du clavier.
                    if exercise == nil {
                        Button("Ajouter et en créer un autre", systemImage: "plus.circle.fill") {
                            save()
                            added.append(trimmedName)
                            name = ""
                            isNaming = true
                        }
                        .disabled(trimmedName.isEmpty)
                    }
                } footer: {
                    if !added.isEmpty { Text("Ajouté : \(added.joined(separator: ", "))") }
                }
                Section {
                    Stepper("Séries : \(sets)", value: $sets, in: 1...20)
                    Picker("Compter en", selection: $unit) {
                        ForEach(Exercise.Unit.allCases) { Text($0.label).tag($0) }
                    }
                    Stepper("\(unit.label) : \(amount)", value: $amount, in: 1...300, step: unit == .seconds ? 5 : 1)
                    Stepper("Repos : \(rest) s", value: $rest, in: 0...300, step: 15)
                } footer: {
                    if exercise == nil { Text("Ces valeurs seront reprises pour l'exercice suivant.") }
                }
            }
            .onAppear { isNaming = exercise == nil }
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
            restSeconds: rest, completedSets: exercise?.completedSets ?? 0, logs: exercise?.logs ?? [], notes: exercise?.notes)
        if exercise == nil { store.addExercise(edited, to: programId) } else { store.updateExercise(edited, in: programId) }
    }
}
