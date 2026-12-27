import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var step = 0
    @State private var firstName = ""
    @State private var gender: String? = nil
    @State private var age: Double = 25
    @State private var weight: Double = 70
    @State private var height: Double = 175
    @State private var goal = "general"
    @State private var daysPerWeek: Double = 4
    @State private var level = "beginner"
    @State private var hasEquipment = false

    var body: some View {
        ZStack {
            DesignSystem.liquidGlassBackground

            VStack(spacing: 30) {
                Spacer()

                Text("FitPlan Studio")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)

                Text("Ton coach fitness personnel")
                    .font(DesignSystem.body)
                    .foregroundColor(DesignSystem.textSecondary)

                Spacer()

                DesignSystem.glassCard {
                    TabView(selection: $step) {
                        welcomeStep.tag(0)
                        nameStep.tag(1)
                        bodyStep.tag(2)
                        goalStep.tag(3)
                        levelStep.tag(4)
                        confirmStep.tag(5)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: 400)

                    if step > 0 {
                        Button {
                            withAnimation { step -= 1 }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left").font(.system(size: 10, weight: .bold))
                                Text("Précédent").font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundColor(DesignSystem.textSecondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .padding(.bottom, 8)
                    }
                }
                .padding(.horizontal)

                Spacer()
            }
        }
    }

    private var welcomeStep: some View {
        VStack(spacing: 20) {
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.system(size: 60))
                .foregroundColor(DesignSystem.neonBlue)
            Text("Bienvenue !")
                .font(DesignSystem.title)
                .foregroundColor(DesignSystem.textPrimary)
            Text("Réponds à quelques questions pour personnaliser ton expérience.")
                .font(DesignSystem.body)
                .foregroundColor(DesignSystem.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            DesignSystem.NeonButton(title: "Commencer") {
                withAnimation { step = 1 }
            }
            .padding(.top)
        }
        .padding()
    }

    private var isIdentityComplete: Bool {
        !firstName.isEmpty && gender != nil
    }

    private var nameStep: some View {
        VStack(spacing: 20) {
            Text("Comment t'appelles-tu ?")
                .font(DesignSystem.title)
                .foregroundColor(DesignSystem.textPrimary)
            TextField("Prénom", text: $firstName)
                .textFieldStyle(.plain)
                .padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                .foregroundColor(DesignSystem.textPrimary)
                .padding(.horizontal)

            VStack(spacing: 10) {
                Text("Tu es")
                    .font(DesignSystem.body)
                    .foregroundColor(DesignSystem.textPrimary)
                HStack(spacing: 10) {
                    LevelButton(label: "Homme", isSelected: gender == "homme") { gender = "homme" }
                    LevelButton(label: "Femme", isSelected: gender == "femme") { gender = "femme" }
                }
                Text("Sert à calculer tes besoins en calories")
                    .font(DesignSystem.caption)
                    .foregroundColor(DesignSystem.textSecondary)
            }

            DesignSystem.NeonButton(title: "Suivant") {
                withAnimation { step = 2 }
            }
            .disabled(!isIdentityComplete)
            .opacity(isIdentityComplete ? 1 : 0.5)
        }
        .padding()
    }

    private var bodyStep: some View {
        VStack(spacing: 16) {
            Text("Tes mensurations")
                .font(DesignSystem.title)
                .foregroundColor(DesignSystem.textPrimary)

            VStack(spacing: 8) {
                HStack {
                    Text("Âge : \(Int(age)) ans")
                    Spacer()
                }
                Slider(value: $age, in: 12...100, step: 1)
                    .tint(DesignSystem.neonBlue)
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Poids : \(Int(weight)) kg")
                    Spacer()
                }
                Slider(value: $weight, in: 30...200, step: 1)
                    .tint(DesignSystem.neonBlue)
            }

            VStack(spacing: 8) {
                HStack {
                    Text("Taille : \(Int(height)) cm")
                    Spacer()
                }
                Slider(value: $height, in: 100...220, step: 1)
                    .tint(DesignSystem.neonBlue)
            }

            DesignSystem.NeonButton(title: "Suivant") {
                withAnimation { step = 3 }
            }
            .padding(.top)
        }
        .padding()
    }

    private var goalStep: some View {
        VStack(spacing: 16) {
            Text("Ton objectif")
                .font(DesignSystem.title)
                .foregroundColor(DesignSystem.textPrimary)

            ForEach(["weight_loss", "muscle_gain", "cardio", "general"], id: \.self) { g in
                Button {
                    goal = g
                } label: {
                    HStack {
                        Text(goalLabel(g))
                            .font(DesignSystem.headline)
                            .foregroundColor(goal == g ? .white : DesignSystem.textPrimary)
                        Spacer()
                        if goal == g {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(DesignSystem.neonBlue)
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(goal == g ? DesignSystem.neonBlue : DesignSystem.divider, lineWidth: 1)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(goal == g ? DesignSystem.neonBlue.opacity(0.1) : .clear)
                            )
                    )
                    // Sans ça, seul le texte de la ligne réagit au toucher.
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            DesignSystem.NeonButton(title: "Suivant") {
                withAnimation { step = 4 }
            }
            .padding(.top)
        }
        .padding()
    }

    private var levelStep: some View {
        VStack(spacing: 16) {
            Text("Ton niveau")
                .font(DesignSystem.title)
                .foregroundColor(DesignSystem.textPrimary)

            Text("Combien de séances par semaine ?")
                .font(DesignSystem.body)
                .foregroundColor(DesignSystem.textSecondary)

            HStack {
                Text("\(Int(daysPerWeek)) jours/semaine")
                    .font(DesignSystem.headline)
                    .foregroundColor(DesignSystem.textPrimary)
            }

            Slider(value: $daysPerWeek, in: 1...7, step: 1)
                .tint(DesignSystem.neonBlue)

            HStack(spacing: 10) {
                LevelButton(label: levelLabel("beginner"), isSelected: level == "beginner") { level = "beginner" }
                LevelButton(label: levelLabel("intermediate"), isSelected: level == "intermediate") { level = "intermediate" }
                LevelButton(label: levelLabel("advanced"), isSelected: level == "advanced") { level = "advanced" }
            }

            Toggle("J'ai du matériel", isOn: $hasEquipment)
                .tint(DesignSystem.neonBlue)

            DesignSystem.NeonButton(title: "Suivant") {
                withAnimation { step = 5 }
            }
            .padding(.top)
        }
        .padding()
    }

    private var confirmStep: some View {
        VStack(spacing: 16) {
            Text("Récapitulatif")
                .font(DesignSystem.title)
                .foregroundColor(DesignSystem.textPrimary)

            VStack(alignment: .leading, spacing: 8) {
                Text("👤 \(firstName), \(Int(age)) ans")
                if let gender {
                    Text("🧬 \(gender == "femme" ? "Femme" : "Homme")")
                }
                Text("⚖️ \(Int(weight)) kg / \(Int(height)) cm")
                Text("🎯 \(goalLabel(goal))")
                Text("📅 \(Int(daysPerWeek)) jours/semaine")
                Text("📊 Niveau : \(levelLabel(level))")
            }
            .font(DesignSystem.body)
            .foregroundColor(DesignSystem.textSecondary)

            DesignSystem.NeonButton(title: "C'est parti !") {
                // Les étapes peuvent être sautées en balayant : on revient à ce qui manque.
                guard isIdentityComplete, let gender else {
                    withAnimation { step = 1 }
                    return
                }
                let profile = UserProfile(
                    firstName: firstName,
                    age: Int(age),
                    weight: weight,
                    height: height,
                    goal: goal,
                    daysPerWeek: Int(daysPerWeek),
                    equipment: hasEquipment ? ["basic"] : [],
                    level: level,
                    preferences: [],
                    gender: gender
                )
                dataStore.setWeeklyGoal(profile.daysPerWeek)
                dataStore.saveProfile(profile)
            }
            .padding(.top)
        }
        .padding()
    }

    private func goalLabel(_ g: String) -> String {
        switch g {
        case "weight_loss": return "Perte de poids"
        case "muscle_gain": return "Prise de masse"
        case "cardio": return "Cardio & Endurance"
        default: return "Forme générale"
        }
    }

    private func levelLabel(_ l: String) -> String {
        switch l {
        case "beginner": return "Débutant"
        case "intermediate": return "Intermédiaire"
        default: return "Avancé"
        }
    }
}

private struct LevelButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(DesignSystem.caption)
                .fontWeight(.semibold)
                .foregroundColor(isSelected ? .white : DesignSystem.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    Group {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 10).fill(.ultraThinMaterial)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(DesignSystem.neonBlue.opacity(0.5), lineWidth: 1))
                        } else {
                            RoundedRectangle(cornerRadius: 10).fill(.ultraThinMaterial)
                        }
                    }
                )
        }
        .buttonStyle(.plain)
    }
}
