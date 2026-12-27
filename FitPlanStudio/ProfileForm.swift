import SwiftUI

/// Saisie du profil, partagée par l'inscription et les réglages.
struct ProfileDraft: Equatable {
    var firstName = ""
    var gender: Gender?
    var age: Double?
    var height: Double?
    var weight: Double?
    var goal = Goal.general
    var activity = DailyActivity.sedentary
    var daysPerWeek = 3
    var level = Level.beginner
    var hasEquipment = false

    init() {}

    init(_ profile: UserProfile) {
        firstName = profile.firstName
        gender = profile.gender
        age = Double(profile.age)
        height = profile.height
        weight = profile.weight
        goal = profile.goal
        activity = profile.activity
        daysPerWeek = profile.daysPerWeek
        level = profile.level
        hasEquipment = profile.hasEquipment
    }

    /// `nil` tant qu'une information manque ou n'est pas plausible.
    var profile: UserProfile? {
        let name = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let gender,
              let age, UserProfile.ageRange.contains(age),
              let height, UserProfile.heightRange.contains(height),
              let weight, UserProfile.weightRange.contains(weight) else { return nil }
        return UserProfile(firstName: name, age: Int(age), weight: weight, height: height, gender: gender, goal: goal,
                           activity: activity, daysPerWeek: daysPerWeek, hasEquipment: hasEquipment, level: level)
    }
}

struct IdentityFields: View {
    @Binding var draft: ProfileDraft

    var body: some View {
        Section {
            TextField("Prénom", text: $draft.firstName).textContentType(.givenName).submitLabel(.done)
            Picker("Sexe", selection: $draft.gender) {
                if draft.gender == nil { Text("Choisir").tag(Gender?.none) }
                ForEach(Gender.allCases) { Text($0.label).tag(Optional($0)) }
            }
            NumberField(title: "Âge", unit: "ans", value: $draft.age, range: UserProfile.ageRange)
            NumberField(title: "Taille", unit: "cm", value: $draft.height, range: UserProfile.heightRange)
            NumberField(title: "Poids", unit: "kg", value: $draft.weight, range: UserProfile.weightRange, decimals: true)
        } footer: {
            Text("Ces informations servent à calculer tes besoins. Elles restent sur ton iPhone.")
        }
    }
}

struct HabitFields: View {
    @Binding var draft: ProfileDraft

    var body: some View {
        Section {
            Picker("Journée type", selection: $draft.activity) {
                ForEach(DailyActivity.allCases) { Text($0.label).tag($0) }
            }
        } footer: {
            Text("Sans compter le sport : il est ajouté à part.")
        }
        Section("Entraînement") {
            Stepper("\(Format.count(draft.daysPerWeek, "séance")) par semaine", value: $draft.daysPerWeek, in: 1...7)
            Picker("Niveau", selection: $draft.level) {
                ForEach(Level.allCases) { Text($0.label).tag($0) }
            }
            Toggle("J'ai des poids ou une barre", isOn: $draft.hasEquipment)
        }
    }
}

struct PlanSection: View {
    let profile: UserProfile

    var body: some View {
        let plan = NutritionPlan(profile: profile)
        Section {
            LabeledContent("Au repos", value: "\(plan.basal.formatted()) kcal")
            LabeledContent("Pour garder ton poids", value: "\(plan.maintenance.formatted()) kcal")
            LabeledContent("Ton objectif par jour") {
                Text("\(Format.whole(plan.target.calories)) kcal").fontWeight(.semibold).foregroundStyle(Color.calories)
            }
            LabeledContent("Protéines", value: "\(Format.whole(plan.target.protein)) g")
            LabeledContent("Glucides", value: "\(Format.whole(plan.target.carbs)) g")
            LabeledContent("Lipides", value: "\(Format.whole(plan.target.fat)) g")
        } header: {
            Text("Tes besoins")
        } footer: {
            Text(plan.deficitWithheld
                 ? "Avec ton âge ou ton poids, l'app ne propose pas de manger moins que tes besoins. Parles-en à un médecin si tu veux perdre du poids."
                 : "Estimation par la formule de Mifflin-St Jeor. Elle ne remplace pas l'avis d'un médecin ou d'un diététicien.")
        }
    }
}
