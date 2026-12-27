import Foundation

/// Aliments courants non emballés, disponibles hors ligne.
/// Valeurs moyennes pour 100 g ; la portion est une quantité habituelle.
enum CommonFoods {
    static let all: [Food] = [
        // Viandes, poissons, œufs
        food("Blanc de poulet cuit", 165, 31, 0, 3.6, 150),
        food("Cuisse de poulet rôtie", 209, 26, 0, 11, 130),
        food("Escalope de dinde cuite", 150, 30, 0, 3, 130),
        food("Steak haché 5 % cuit", 155, 26, 0, 5.5, 125),
        food("Steak haché 15 % cuit", 235, 25, 0, 15, 125),
        food("Entrecôte grillée", 245, 26, 0, 15.5, 180),
        food("Filet de porc cuit", 170, 28, 0, 6, 130),
        food("Jambon blanc", 115, 21, 1, 3, 45),
        food("Saumon cuit", 206, 22, 0, 13, 130),
        food("Cabillaud cuit", 90, 20.5, 0, 0.8, 140),
        food("Thon au naturel", 112, 26, 0, 0.9, 100),
        food("Sardines à l'huile", 208, 24.5, 0, 12, 90),
        food("Crevettes cuites", 99, 23, 0.2, 0.6, 100),
        food("Œuf dur", 147, 12.6, 0.8, 10.2, 55),
        food("Œufs brouillés", 160, 11, 1.8, 12, 150),
        food("Tofu nature", 130, 13.5, 2, 7.5, 125),
        // Féculents
        food("Riz blanc cuit", 130, 2.7, 28, 0.3, 180),
        food("Riz complet cuit", 123, 2.7, 25.6, 1, 180),
        food("Pâtes cuites", 157, 5.8, 31, 0.9, 200),
        food("Pâtes complètes cuites", 140, 5.5, 27, 1.2, 200),
        food("Semoule cuite", 135, 4.5, 27, 0.6, 180),
        food("Quinoa cuit", 120, 4.4, 21, 1.9, 180),
        food("Pommes de terre vapeur", 80, 1.9, 17, 0.1, 200),
        food("Patate douce cuite", 86, 1.6, 20, 0.1, 200),
        food("Frites", 290, 3.5, 37, 14, 150),
        food("Lentilles cuites", 115, 9, 17, 0.5, 200),
        food("Pois chiches cuits", 150, 8.5, 22, 2.6, 150),
        food("Haricots rouges cuits", 115, 8.5, 17, 0.5, 150),
        food("Flocons d'avoine", 370, 13, 60, 7, 50),
        food("Pain blanc (baguette)", 275, 9, 55, 1.3, 60),
        food("Pain complet", 245, 9.5, 43, 2.8, 60),
        food("Croissant", 410, 8, 45, 21.5, 60),
        food("Couscous (plat complet)", 145, 8, 17, 4.8, 350),
        food("Pizza margherita", 245, 10, 32, 8, 300),
        // Légumes
        food("Salade verte", 15, 1.3, 1.6, 0.2, 80),
        food("Tomate", 19, 0.8, 3.2, 0.2, 120),
        food("Concombre", 14, 0.7, 2.3, 0.1, 100),
        food("Carottes", 38, 0.8, 7.6, 0.3, 100),
        food("Brocoli cuit", 32, 2.6, 3.5, 0.4, 150),
        food("Haricots verts cuits", 32, 2, 4.5, 0.2, 150),
        food("Courgette cuite", 18, 1, 2.5, 0.3, 150),
        food("Épinards cuits", 25, 3, 1.5, 0.4, 150),
        food("Poivron", 27, 1, 5, 0.3, 100),
        food("Champignons", 24, 2.8, 1.8, 0.4, 100),
        food("Petits pois cuits", 78, 5.5, 10.5, 0.6, 130),
        food("Avocat", 165, 1.8, 2.5, 16, 100),
        // Fruits
        food("Pomme", 53, 0.3, 12, 0.2, 150),
        food("Banane", 90, 1.1, 20.5, 0.3, 120),
        food("Orange", 46, 0.9, 9.5, 0.2, 150),
        food("Clémentine", 47, 0.8, 9.8, 0.2, 70),
        food("Poire", 55, 0.4, 12.5, 0.2, 150),
        food("Raisin", 70, 0.6, 16, 0.3, 120),
        food("Fraises", 34, 0.7, 6.5, 0.3, 150),
        food("Kiwi", 60, 1.1, 11.5, 0.6, 80),
        food("Mangue", 64, 0.7, 14, 0.3, 150),
        food("Pastèque", 34, 0.7, 7.5, 0.2, 250),
        food("Dattes séchées", 290, 2, 67, 0.3, 30),
        // Produits laitiers
        food("Lait demi-écrémé", 46, 3.3, 4.8, 1.5, 200),
        food("Lait entier", 64, 3.2, 4.7, 3.6, 200),
        food("Boisson à l'amande", 25, 0.6, 2.8, 1.2, 200),
        food("Yaourt nature", 55, 4, 5, 2, 125),
        food("Yaourt à la grecque", 115, 4, 4.5, 9, 150),
        food("Skyr nature", 60, 10, 4, 0.2, 150),
        food("Fromage blanc 0 %", 47, 7.5, 4, 0.1, 150),
        food("Fromage blanc 3 %", 75, 7.3, 3.7, 3.2, 150),
        food("Emmental", 370, 28, 0.5, 28.5, 30),
        food("Camembert", 275, 20, 0.5, 21.5, 30),
        food("Mozzarella", 245, 18, 1.5, 18.5, 60),
        food("Feta", 265, 15.5, 1, 22, 40),
        // Matières grasses, oléagineux, sucré
        food("Huile d'olive", 900, 0, 0, 100, 10),
        food("Beurre", 745, 0.7, 0.7, 82, 10),
        food("Beurre de cacahuète", 610, 25, 15, 50, 20),
        food("Amandes", 620, 21, 9, 53, 30),
        food("Noix", 690, 15, 7, 66, 30),
        food("Miel", 325, 0.4, 81, 0, 15),
        food("Confiture", 245, 0.4, 60, 0.1, 20),
        food("Chocolat noir 70 %", 570, 8.5, 34, 42, 20),
        food("Whey (poudre)", 390, 78, 7, 5.5, 30),
    ]

    private static func food(_ name: String, _ calories: Double, _ protein: Double, _ carbs: Double,
                             _ fat: Double, _ serving: Double) -> Food {
        Food(id: "common-\(name)", name: name,
             per100g: Nutrients(calories: calories, protein: protein, carbs: carbs, fat: fat),
             servingGrams: serving)
    }

    static func matching(_ query: String) -> [Food] {
        let words = query.searchWords
        guard !words.isEmpty else { return all }
        return all.filter { food in
            let name = food.name.searchKey
            return words.allSatisfy { name.contains($0) }
        }
    }
}

extension String {
    /// Sans accents ni majuscules, « œ » compris.
    var searchKey: String {
        folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "fr_FR"))
            .lowercased()
            .replacingOccurrences(of: "œ", with: "oe")
    }

    var searchWords: [String] {
        searchKey.split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }
}
