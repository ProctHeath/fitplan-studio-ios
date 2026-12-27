import Foundation

struct Nutrients: Codable, Equatable, Hashable {
    var calories = 0.0
    var protein = 0.0
    var carbs = 0.0
    var fat = 0.0

    static func + (a: Nutrients, b: Nutrients) -> Nutrients {
        Nutrients(calories: a.calories + b.calories, protein: a.protein + b.protein,
                  carbs: a.carbs + b.carbs, fat: a.fat + b.fat)
    }

    func scaled(by factor: Double) -> Nutrients {
        Nutrients(calories: calories * factor, protein: protein * factor,
                  carbs: carbs * factor, fat: fat * factor)
    }
}

/// Aliment de référence, valeurs pour 100 g (ou 100 ml).
struct Food: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    var brand: String?
    let per100g: Nutrients
    var servingGrams: Double?

    func item(grams: Double) -> FoodItem {
        let n = per100g.scaled(by: grams / 100)
        return FoodItem(id: UUID().uuidString, name: name, brand: brand, calories: n.calories,
                        protein: n.protein, carbs: n.carbs, fat: n.fat, grams: grams)
    }
}

/// Aliment mangé : valeurs pour la quantité `grams`.
struct FoodItem: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var brand: String?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var grams: Double

    var nutrients: Nutrients {
        Nutrients(calories: calories, protein: protein, carbs: carbs, fat: fat)
    }

    /// Retrouve l'aliment de référence, pour changer la quantité ou le reprendre plus tard.
    var food: Food? {
        guard grams > 0 else { return nil }
        return Food(id: "recent-\(name)-\(brand ?? "")", name: name, brand: brand,
                    per100g: nutrients.scaled(by: 100 / grams), servingGrams: grams)
    }
}
