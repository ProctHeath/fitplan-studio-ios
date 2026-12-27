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

    /// Objectif calorique journalier (Harris-Benedict), même calcul que la version Android.
    var dailyCalorieGoal: Int {
        let bmr: Double
        if gender == "femme" {
            bmr = 447.593 + (9.247 * weight) + (3.098 * height) - (4.330 * Double(age))
        } else {
            bmr = 88.362 + (13.397 * weight) + (4.799 * height) - (5.677 * Double(age))
        }

        let multiplier: Double
        switch daysPerWeek {
        case 1, 2: multiplier = 1.2
        case 3, 4: multiplier = 1.375
        case 5, 6: multiplier = 1.55
        default: multiplier = 1.725
        }

        let tdee = bmr * multiplier
        switch goal {
        case "weight_loss": return Int((tdee - 400).rounded())
        case "muscle_gain": return Int((tdee + 300).rounded())
        default: return Int(tdee.rounded())
        }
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

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        firstName = try c.decode(String.self, forKey: .firstName)
        age = try c.decode(Int.self, forKey: .age)
        weight = try c.decode(Double.self, forKey: .weight)
        height = try c.decode(Double.self, forKey: .height)
        goal = try c.decode(String.self, forKey: .goal)
        daysPerWeek = try c.decode(Int.self, forKey: .daysPerWeek)
        equipment = try c.decode([String].self, forKey: .equipment)
        level = try c.decode(String.self, forKey: .level)
        preferences = try c.decode([String].self, forKey: .preferences)
        // Absent des profils créés avant l'ajout du genre.
        gender = try c.decodeIfPresent(String.self, forKey: .gender) ?? "homme"
    }
}
