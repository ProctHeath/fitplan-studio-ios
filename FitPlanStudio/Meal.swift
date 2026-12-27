import Foundation

enum MealType: Int, Codable, CaseIterable {
    case breakfast
    case lunch
    case dinner
    case snack

    var label: String {
        switch self {
        case .breakfast: return "Petit-déjeuner"
        case .lunch: return "Déjeuner"
        case .dinner: return "Dîner"
        case .snack: return "Collation"
        }
    }

    var icon: String {
        switch self {
        case .breakfast: return "☀️"
        case .lunch: return "🥗"
        case .dinner: return "🌙"
        case .snack: return "🍎"
        }
    }

    var systemImage: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "leaf.fill"
        }
    }
}

struct Meal: Identifiable, Codable, Equatable {
    let id: String
    var type: MealType
    var date: Date
    var items: [FoodItem]

    var totalCalories: Double {
        items.reduce(0) { $0 + $1.calories }
    }
    var totalProtein: Double {
        items.reduce(0) { $0 + $1.protein }
    }
    var totalCarbs: Double {
        items.reduce(0) { $0 + $1.carbs }
    }
    var totalFat: Double {
        items.reduce(0) { $0 + $1.fat }
    }

    init(id: String, type: MealType, date: Date, items: [FoodItem]) {
        self.id = id
        self.type = type
        self.date = date
        self.items = items
    }
}
