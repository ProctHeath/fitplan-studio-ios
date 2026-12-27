import Foundation

/// Formules de dépense énergétique.
enum Energy {
    /// Métabolisme de base, Mifflin-St Jeor (kcal/jour).
    static func basalRate(gender: Gender, weight: Double, height: Double, age: Int) -> Double {
        10 * weight + 6.25 * height - 5 * Double(age) + (gender == .homme ? 5 : -161)
    }

    /// Dépense d'un effort : MET × 3,5 × poids / 200 par minute.
    static func burned(met: Double, weight: Double, minutes: Double) -> Double {
        met * 3.5 * weight / 200 * minutes
    }
}

/// Besoins quotidiens calculés à partir du profil.
struct NutritionPlan: Equatable {
    /// Au repos complet.
    let basal: Int
    /// Pour garder le même poids, sport moyen compris.
    let maintenance: Int
    /// Objectif du jour.
    let target: Nutrients
    /// Vrai quand l'objectif « perte de poids » n'est pas appliqué (mineur ou déjà mince).
    let deficitWithheld: Bool

    init(profile: UserProfile) {
        let basal = Energy.basalRate(gender: profile.gender, weight: profile.weight,
                                     height: profile.height, age: profile.age)

        // Sport : dépense au-dessus du repos (MET - 1), lissée sur la semaine.
        let program = ProgramLibrary.recommended(for: profile)
        let sportPerSession = Energy.burned(met: program.category.met - 1, weight: profile.weight,
                                            minutes: Double(program.plannedMinutes))
        let maintenance = basal * profile.activity.factor + sportPerSession * Double(profile.daysPerWeek) / 7

        let deficitAllowed = profile.age >= 18 && profile.bmi >= 18.5
        var calories = maintenance
        switch profile.goal {
        case .weightLoss where deficitAllowed:
            let floor = profile.gender == .homme ? 1500.0 : 1200.0
            calories = max(maintenance - min(maintenance * 0.2, 500), min(floor, maintenance))
        case .muscleGain:
            calories = maintenance + min(maintenance * 0.1, 300)
        default:
            break
        }
        calories = (calories / 10).rounded() * 10

        // Protéines rapportées au poids, plafonné à un IMC de 25 pour ne pas les surestimer.
        let meters = profile.height / 100
        let referenceWeight = min(profile.weight, 25 * meters * meters)
        let proteinPerKilo: Double
        switch profile.goal {
        case .weightLoss, .muscleGain: proteinPerKilo = 1.8
        case .cardio, .general: proteinPerKilo = 1.4
        }
        let protein = min(referenceWeight * proteinPerKilo, calories * 0.35 / 4).rounded()
        let fat = (calories * 0.3 / 9).rounded()
        let carbs = max(0, (calories - protein * 4 - fat * 9) / 4).rounded()

        self.basal = Int(basal.rounded())
        self.maintenance = Int(maintenance.rounded())
        self.target = Nutrients(calories: calories, protein: protein, carbs: carbs, fat: fat)
        self.deficitWithheld = profile.goal == .weightLoss && !deficitAllowed
    }
}
