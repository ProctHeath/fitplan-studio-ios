import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss
    @State private var showResetAlert = false
    @State private var showClearAlert = false

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.liquidGlassBackground

                ScrollView {
                    VStack(spacing: 20) {
                        profileSection
                        goalSection
                        actionsSection
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                        .foregroundColor(DesignSystem.neonBlue)
                }
            }
            .alert("Tout réinitialiser ?", isPresented: $showResetAlert) {
                Button("Annuler", role: .cancel) {}
                Button("Réinitialiser", role: .destructive) {
                    dataStore.resetAll()
                    dismiss()
                }
            } message: {
                Text("Toutes les données seront effacées.")
            }
            .alert("Effacer l'historique ?", isPresented: $showClearAlert) {
                Button("Annuler", role: .cancel) {}
                Button("Effacer", role: .destructive) {
                    dataStore.clearData()
                }
            } message: {
                Text("Les séances et repas seront supprimés.")
            }
        }
    }

    private var profileSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Profil")
                .font(DesignSystem.title)
                .foregroundColor(DesignSystem.textPrimary)

            if let profile = dataStore.profile {
                DesignSystem.glassCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            ProfileCircle(profile: profile)
                                .scaleEffect(0.8)
                            VStack(alignment: .leading) {
                                Text(profile.firstName)
                                    .font(DesignSystem.headline)
                                    .foregroundColor(DesignSystem.textPrimary)
                                Text(profile.goalLabel)
                                    .font(DesignSystem.caption)
                                    .foregroundColor(DesignSystem.textSecondary)
                            }
                        }
                        Divider().background(DesignSystem.divider)
                        HStack {
                            Text("IMC")
                            Spacer()
                            Text(String(format: "%.1f", profile.bmi))
                                .foregroundColor(DesignSystem.neonBlue)
                        }
                        HStack {
                            Text("\(Int(profile.age)) ans")
                            Spacer()
                            Text("\(Int(profile.weight)) kg / \(Int(profile.height)) cm")
                        }
                        Picker("Genre", selection: Binding(
                            get: { profile.gender },
                            set: { newGender in
                                var updated = profile
                                updated.gender = newGender
                                dataStore.saveProfile(updated)
                            }
                        )) {
                            Text("Homme").tag("homme")
                            Text("Femme").tag("femme")
                        }
                        .pickerStyle(.segmented)
                    }
                    .font(DesignSystem.body)
                    .foregroundColor(DesignSystem.textSecondary)
                    .padding()
                }
            } else {
                DesignSystem.glassCard {
                    Text("Aucun profil")
                        .font(DesignSystem.body)
                        .foregroundColor(DesignSystem.textSecondary)
                        .padding()
                }
            }
        }
    }

    private var goalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Objectif hebdomadaire")
                .font(DesignSystem.title)
                .foregroundColor(DesignSystem.textPrimary)

            DesignSystem.glassCard {
                VStack(spacing: 8) {
                    HStack {
                        Text("\(dataStore.weeklyGoal) séances/semaine")
                            .font(DesignSystem.headline)
                            .foregroundColor(DesignSystem.textPrimary)
                        Spacer()
                    }
                    Slider(value: Binding(
                        get: { Double(dataStore.weeklyGoal) },
                        set: { dataStore.setWeeklyGoal(Int($0)) }
                    ), in: 1...7, step: 1)
                    .tint(DesignSystem.neonBlue)
                }
                .padding()
            }
        }
    }

    private var actionsSection: some View {
        VStack(spacing: 12) {
            DesignSystem.GlassButton(title: "Effacer l'historique", systemImage: "trash") {
                showClearAlert = true
            }

            Button(role: .destructive) {
                showResetAlert = true
            } label: {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                    Text("Réinitialiser tout")
                }
                .font(DesignSystem.headline)
                .foregroundColor(.red)
                .padding()
                .frame(maxWidth: .infinity)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(.red.opacity(0.3), lineWidth: 0.5)
                )
            }
        }
    }
}
