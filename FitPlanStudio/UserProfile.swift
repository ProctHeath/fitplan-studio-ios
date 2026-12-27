import Foundation

struct UserProfile: Codable, Equatable {
    var firstName: String
    var age: Int
    var weight: Double
    var height: Double
    var goal: String
    var daysPerWeek: Int
    var equipment: [String]
    var level: String
    var preferences: [String]
    var gender: String

    var goalLabel: String {
        switch goal {
        case "weight_loss": return "Perte de poids"
        case "muscle_gain": return "Prise de masse"
        case "cardio": return "Cardio & Endurance"
        default: return "Forme générale"
        }
    }

    var bmi: Double {
        let h = height / 100
        guard h > 0 else { return 0 }
        return weight / (h * h)
    }

    init(
        firstName: String,
        age: Int,
        weight: Double,
        height: Double,
        goal: String,
        daysPerWeek: Int,
        equipment: [String],
        level: String,
        preferences: [String],
        gender: String = "homme"
    ) {
        self.firstName = firstName
        self.age = age
        self.weight = weight
        self.height = height
        self.goal = goal
        self.daysPerWeek = daysPerWeek
        self.equipment = equipment
        self.level = level
        self.preferences = preferences
        self.gender = gender
    }
}
