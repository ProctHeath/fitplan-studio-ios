import SwiftUI

struct ProgramsView: View {
    @Environment(DataStore.self) private var store
    @Binding var path: [String]
    @State private var showCreate = false
    @State private var toDelete: WorkoutProgram?

    var body: some View {
        let recommended = store.recommendedProgram
        NavigationStack(path: $path) {
            List {
                if let recommended {
                    Section("Conseillé pour toi") { row(recommended) }
                }
                Section {
                    ForEach(store.customPrograms) { program in
                        row(program).swipeActions {
                            Button("Supprimer", systemImage: "trash") { toDelete = program }.tint(.red)
                        }
                    }
                    Button("Créer une séance", systemImage: "plus.circle.fill") { showCreate = true }
                } header: {
                    Text("Mes séances")
                } footer: {
                    if store.customPrograms.isEmpty {
                        Text("Crée autant de séances que tu veux, par exemple Push, Pull et Jambes.")
                    }
                }
                Section("Tous les programmes") {
                    ForEach(store.programs.filter { $0.id != recommended?.id && !$0.isCustom }) { row($0) }
                }
            }
            .navigationTitle("Programmes")
            .navigationDestination(for: String.self) { WorkoutDetailView(programId: $0) }
            .sheet(isPresented: $showCreate) {
                ProgramEditor { name, style in path = [store.createProgram(named: name, style: style)] }
            }
            .deleteProgramAlert($toDelete) { id in
                withAnimation { store.deleteProgram(id) }
            }
        }
    }

    private func row(_ program: WorkoutProgram) -> some View {
        NavigationLink(value: program.id) {
            HStack(spacing: 14) {
                IconTile(symbol: program.style.symbol, color: program.style.color)
                VStack(alignment: .leading, spacing: 3) {
                    Text(program.name).font(.headline)
                    Text(program.facts(weight: store.weight)).font(.subheadline).foregroundStyle(.secondary)
                    if ProgramLibrary.requiresEquipment(program) {
                        Text("Matériel nécessaire").font(.caption).foregroundStyle(.tertiary)
                    }
                    if program.completedSets > 0 {
                        ProgressView(value: program.completionRate).tint(program.style.color).padding(.top, 3)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }
}

extension View {
    func deleteProgramAlert(_ program: Binding<WorkoutProgram?>, onDelete: @escaping (String) -> Void) -> some View {
        alert("Supprimer « \(program.wrappedValue?.name ?? "") » ?",
              isPresented: Binding(get: { program.wrappedValue != nil }, set: { if !$0 { program.wrappedValue = nil } }),
              presenting: program.wrappedValue) { item in
            Button("Annuler", role: .cancel) {}
            Button("Supprimer", role: .destructive) { onDelete(item.id) }
        } message: { _ in
            Text("Ses exercices seront perdus. Tes séances déjà enregistrées restent dans l'historique.")
        }
    }
}
