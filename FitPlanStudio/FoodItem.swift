import Foundation

struct FoodItem: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var grams: Double

    init(
        id: String,
        name: String,
        calories: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        grams: Double
    ) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.grams = grams
    }
}
