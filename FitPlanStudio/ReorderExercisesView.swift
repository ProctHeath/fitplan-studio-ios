import SwiftUI

/// Change l'ordre des exercices d'une séance personnelle, même en cours.
struct ReorderExercisesView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let programId: String

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.program(programId)?.exercises ?? []) { exercise in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(exercise.name)
                            Text(exercise.summary).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .onMove { store.moveExercises(from: $0, to: $1, in: programId) }
                } footer: {
                    Text("Fais glisser les poignées à droite.")
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Ordre des exercices")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK", systemImage: "checkmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
