import SwiftUI

struct ProgramsView: View {
    @Environment(DataStore.self) private var store

    var body: some View {
        let recommended = store.recommendedProgram
        NavigationStack {
            List {
                if let recommended {
                    Section("Conseillé pour toi") { row(recommended) }
                }
                Section("Tous les programmes") {
                    ForEach(store.programs.filter { $0.id != recommended?.id && !$0.isCustom }) { row($0) }
                }
                if let custom = store.program(ProgramLibrary.customID) {
                    Section("Sur mesure") { row(custom) }
                }
            }
            .navigationTitle("Programmes")
            .navigationDestination(for: String.self) { WorkoutDetailView(programId: $0) }
        }
    }

    private func row(_ program: WorkoutProgram) -> some View {
        NavigationLink(value: program.id) {
            HStack(spacing: 14) {
                IconTile(symbol: program.category.symbol, color: program.category.color)
                VStack(alignment: .leading, spacing: 3) {
                    Text(program.name).font(.headline)
                    Text(program.facts(weight: store.weight)).font(.subheadline).foregroundStyle(.secondary)
                    if ProgramLibrary.requiresEquipment(program) {
                        Text("Matériel nécessaire").font(.caption).foregroundStyle(.tertiary)
                    }
                    if program.completedCount > 0 {
                        ProgressView(value: program.completionRate).tint(program.category.color).padding(.top, 3)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }
}
