import SwiftUI

struct SettingsView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ProfileDraft()
    @State private var confirmClear = false
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                IdentityFields(draft: $draft)
                Section {
                    Picker("Objectif", selection: $draft.goal) {
                        ForEach(Goal.allCases) { Text($0.label).tag($0) }
                    }
                }
                HabitFields(draft: $draft)
                if let profile = draft.profile {
                    PlanSection(profile: profile)
                    if profile.age >= 18 {
                        Section { LabeledContent("IMC", value: profile.bmi.formatted(.number.precision(.fractionLength(1)))) }
                    }
                }
                Section {
                    Button("Effacer l'historique", role: .destructive) { confirmClear = true }
                        .confirmationDialog("Effacer l'historique ?", isPresented: $confirmClear, titleVisibility: .visible) {
                            Button("Effacer les séances et les repas", role: .destructive) { store.clearHistory() }
                        }
                    Button("Tout réinitialiser", role: .destructive) { confirmReset = true }
                        .confirmationDialog("Tout réinitialiser ?", isPresented: $confirmReset, titleVisibility: .visible) {
                            Button("Effacer le profil et les données", role: .destructive) {
                                dismiss()
                                store.resetAll()
                            }
                        }
                } footer: {
                    Text("Aliments en ligne : Open Food Facts, licence ODbL. Seul le texte recherché est envoyé.")
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .keyboardDoneButton()
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer", systemImage: "checkmark") {
                        if let profile = draft.profile { store.save(profile: profile) }
                        dismiss()
                    }
                    .disabled(draft.profile == nil)
                }
            }
        }
        .onAppear {
            if let profile = store.profile { draft = ProfileDraft(profile) }
        }
    }
}
