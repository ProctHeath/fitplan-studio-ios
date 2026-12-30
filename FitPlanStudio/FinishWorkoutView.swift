import SwiftUI

/// Résume la séance avant de l'enregistrer.
struct FinishWorkoutView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let program: WorkoutProgram
    let onDone: () -> Void
    @State private var minutes: Int
    @State private var confirmDiscard = false

    init(program: WorkoutProgram, minutes: Int, onDone: @escaping () -> Void) {
        self.program = program
        self.onDone = onDone
        _minutes = State(initialValue: minutes)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Séries faites", value: "\(program.completedSets) sur \(program.totalSets)")
                    Stepper("Durée : \(Format.duration(minutes))", value: $minutes, in: 5...240, step: 5)
                    LabeledContent("Dépense estimée") {
                        Text("\(program.burnedCalories(weight: store.weight)) kcal")
                            .fontWeight(.semibold).foregroundStyle(Color.burned).contentTransition(.numericText())
                    }
                } footer: {
                    Text("Calculée sur les séries faites et ton poids. Le temps passé entre les séries ne la change pas.")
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
                    Router.shared.isPlayerShown = false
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
