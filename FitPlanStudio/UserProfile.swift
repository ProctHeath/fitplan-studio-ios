import Foundation

enum Gender: String, Codable, CaseIterable, Identifiable {
    case homme, femme
    var id: Self { self }
    var label: String { self == .homme ? "Homme" : "Femme" }
}

enum Goal: String, Codable, CaseIterable, Identifiable {
    case weightLoss = "weight_loss"
    case muscleGain = "muscle_gain"
    case cardio
    case general

    var id: Self { self }

    var label: String {
        switch self {
        case .weightLoss: return "Perte de poids"
        case .muscleGain: return "Prise de masse"
        case .cardio: return "Cardio et endurance"
        case .general: return "Forme générale"
        }
    }

    var detail: String {
        switch self {
        case .weightLoss: return "Perdre du gras en douceur"
        case .muscleGain: return "Construire du muscle"
        case .cardio: return "Gagner en souffle"
        case .general: return "Rester actif et en forme"
        }
    }
}

enum Level: String, Codable, CaseIterable, Identifiable {
    case beginner, intermediate, advanced
    var id: Self { self }
    var label: String {
        switch self {
        case .beginner: return "Débutant"
        case .intermediate: return "Intermédiaire"
        case .advanced: return "Avancé"
        }
    }
}

/// Activité de la journée, hors sport : le sport est compté à part.
enum DailyActivity: String, Codable, CaseIterable, Identifiable {
    case sedentary, moderate, active
    var id: Self { self }

    var label: String {
        switch self {
        case .sedentary: return "Plutôt assis"
        case .moderate: return "Souvent debout"
        case .active: return "Très physique"
        }
    }

    /// Niveau d'activité physique (PAL) de l'EFSA.
    var factor: Double {
        switch self {
        case .sedentary: return 1.4
        case .moderate: return 1.6
        case .active: return 1.8
        }
    }
}

struct UserProfile: Codable, Equatable {
    static let ageRange = 12.0...100.0
    static let heightRange = 100.0...230.0
    static let weightRange = 30.0...300.0

    var firstName: String
    var age: Int
    var weight: Double
    var height: Double
    var gender: Gender
    var goal: Goal
    var activity: DailyActivity
    var daysPerWeek: Int
    var equipment: [String]
    var level: Level
    var preferences: [String] = []

    var hasEquipment: Bool { !equipment.isEmpty }

    var bmi: Double {
        let meters = height / 100
        guard meters > 0 else { return 0 }
        return weight / (meters * meters)
    }

    init(firstName: String, age: Int, weight: Double, height: Double, gender: Gender, goal: Goal,
         activity: DailyActivity, daysPerWeek: Int, hasEquipment: Bool, level: Level) {
        self.firstName = firstName
        self.age = age
        self.weight = weight
        self.height = height
        self.gender = gender
        self.goal = goal
        self.activity = activity
        self.daysPerWeek = daysPerWeek
        self.equipment = hasEquipment ? ["basic"] : []
        self.level = level
    }

    /// Les champs ajoutés au fil des versions ont une valeur par défaut :
    /// un ancien profil doit toujours pouvoir être relu.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        firstName = try c.decode(String.self, forKey: .firstName)
        age = try c.decode(Int.self, forKey: .age)
        weight = try c.decode(Double.self, forKey: .weight)
        height = try c.decode(Double.self, forKey: .height)
        daysPerWeek = try c.decode(Int.self, forKey: .daysPerWeek)
        gender = (try? c.decode(Gender.self, forKey: .gender)) ?? .homme
        goal = (try? c.decode(Goal.self, forKey: .goal)) ?? .general
        activity = (try? c.decode(DailyActivity.self, forKey: .activity)) ?? .sedentary
        level = (try? c.decode(Level.self, forKey: .level)) ?? .beginner
        equipment = (try? c.decode([String].self, forKey: .equipment)) ?? []
        preferences = (try? c.decode([String].self, forKey: .preferences)) ?? []
    }
}
