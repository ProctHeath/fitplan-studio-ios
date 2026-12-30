import SwiftUI

/// Choix d'un aliment dans la table Ciqual, sans internet.
struct CiqualSearchView: View {
    let title: String
    let onPick: (Food) -> Void
    @State private var query: String
    @State private var results: [Food] = []
    @State private var searched = ""

    init(title: String, query: String = "", onPick: @escaping (Food) -> Void) {
        self.title = title
        self.onPick = onPick
        _query = State(initialValue: query)
    }

    /// Ce qu'une photo ne montre pas mais qui compte beaucoup, avec une quantité habituelle.
    static let hidden: [(name: String, grams: Double)] = [
        ("Huile d'olive vierge extra", 10),
        ("Huile de tournesol", 10),
        ("Beurre à 80% MG minimum, doux", 10),
        ("Sauce vinaigrette (50 à 75% d'huile), préemballée", 15),
        ("Mayonnaise (70% MG min.), préemballée", 15),
        ("Ketchup, préemballé", 15),
        ("Sauce (aliment moyen)", 30),
    ]

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        List {
            Section {
                ForEach(results) { food in
                    Button { onPick(food) } label: {
                        FoodRow(name: food.name, detail: "pour 100 g", calories: food.per100g.calories)
                    }
                    .tint(.primary)
                }
            } header: {
                if trimmed.isEmpty { Text("Souvent oubliés") }
            } footer: {
                Text("Valeurs : \(CiqualTable.source).")
            }
        }
        .overlay {
            if results.isEmpty, !searched.isEmpty, searched == trimmed { ContentUnavailableView.search(text: trimmed) }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Aliment, huile ou sauce")
        .autocorrectionDisabled()
        .task(id: trimmed) {
            let found = trimmed.isEmpty ? await Self.hiddenFoods() : await CiqualTable.shared.search(trimmed)
            guard !Task.isCancelled else { return }
            results = found
            searched = trimmed
        }
    }

    private static func hiddenFoods() async -> [Food] {
        var foods: [Food] = []
        for (name, grams) in hidden {
            guard var food = await CiqualTable.shared.food(named: name) else { continue }
            food.servingGrams = grams
            foods.append(food)
        }
        return foods
    }
}
