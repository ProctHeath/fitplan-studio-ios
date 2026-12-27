import SwiftUI

/// Crée une séance personnelle, ou modifie son nom, son icône et sa couleur.
struct ProgramEditor: View {
    @Environment(\.dismiss) private var dismiss
    private let isNew: Bool
    private let onSave: (String, ProgramStyle) -> Void
    @State private var name: String
    @State private var style: ProgramStyle

    init(program: WorkoutProgram? = nil, onSave: @escaping (String, ProgramStyle) -> Void) {
        isNew = program == nil
        self.onSave = onSave
        _name = State(initialValue: program?.name ?? "")
        _style = State(initialValue: program?.style ?? ProgramStyle())
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private let columns = Array(repeating: GridItem(.flexible()), count: 5)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 18) {
                        IconTile(symbol: style.symbol, color: style.color, size: 84)
                            .contentTransition(.symbolEffect(.replace))
                        TextField("Push, Pull, Jambes…", text: $name)
                            .font(.title3.weight(.semibold)).multilineTextAlignment(.center)
                            .submitLabel(.done)
                            .padding(.vertical, 12).padding(.horizontal, 16)
                            .background(Color(.tertiarySystemFill), in: .capsule)
                            .accessibilityLabel("Nom de la séance")
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                Section("Couleur") {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(ProgramTint.allCases, id: \.self) { tint in
                            choice(tint.label, isSelected: style.tint == tint) { style.tint = tint } content: {
                                Circle().fill(tint.color)
                                if style.tint == tint {
                                    Image(systemName: "checkmark").font(.headline).foregroundStyle(.white)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                Section("Icône") {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(ProgramIcon.allCases, id: \.self) { icon in
                            let isSelected = style.icon == icon
                            choice(icon.label, isSelected: isSelected) { style.icon = icon } content: {
                                Circle().fill(isSelected ? style.color : Color(.tertiarySystemFill))
                                Image(systemName: icon.symbol).font(.title3)
                                    .foregroundStyle(isSelected ? Color.white : .primary)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .animation(.snappy, value: style)
            .sensoryFeedback(.selection, trigger: style)
            .navigationTitle(isNew ? "Nouvelle séance" : "Modifier la séance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "Créer" : "Enregistrer", systemImage: "checkmark") {
                        dismiss()
                        onSave(trimmedName, style)
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
    }

    private func choice(_ label: String, isSelected: Bool, select: @escaping () -> Void,
                        @ViewBuilder content: () -> some View) -> some View {
        Button(action: select) {
            ZStack(content: content).frame(width: 48, height: 48).contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
