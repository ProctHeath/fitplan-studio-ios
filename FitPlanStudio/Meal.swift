import Foundation

enum MealType: Int, Codable, CaseIterable, Identifiable {
    case breakfast
    case lunch
    case dinner
    case snack

    var id: Self { self }

    var label: String {
        switch self {
        case .breakfast: return "Petit-déjeuner"
        case .lunch: return "Déjeuner"
        case .dinner: return "Dîner"
        case .snack: return "Collation"
        }
    }

    var symbol: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.fill"
        case .snack: return "carrot.fill"
        }
    }

    static func suggested(at date: Date = .now, calendar: Calendar = .current) -> MealType {
        switch calendar.component(.hour, from: date) {
        case 4..<11: return .breakfast
        case 11..<15: return .lunch
        case 18..<24: return .dinner
        default: return .snack
        }
    }
}

struct Meal: Identifiable, Codable, Equatable {
    let id: String
    var type: MealType
    var date: Date
    var items: [FoodItem]

    var nutrients: Nutrients {
        items.reduce(Nutrients()) { $0 + $1.nutrients }
    }
}
