import SwiftUI

struct AddFoodView: View {
    private enum Online: Equatable {
        case idle, loading, results([Food]), failed(String)
    }

    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var meal: MealType
    @State private var query = ""
    @State private var online = Online.idle
    @State private var retry = 0

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private struct Request: Equatable {
        let query: String
        let retry: Int
    }

    var body: some View {
        NavigationStack {
            List {
                if trimmed.isEmpty {
                    Section {
                        Picker("Repas", selection: $meal) {
                            ForEach(MealType.allCases) { Text($0.label).tag($0) }
                        }
                    }
                    if !store.recentFoods.isEmpty {
                        Section("Récents") { rows(store.recentFoods) }
                    }
                    Section("Aliments courants") { rows(CommonFoods.all) }
                } else {
                    let common = CommonFoods.matching(trimmed)
                    if !common.isEmpty {
                        Section("Aliments courants") { rows(common) }
                    }
                    onlineSection
                }
            }
            .navigationTitle("Ajouter un aliment")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Food.self) { food in
                FoodQuantityView(food: food, grams: food.servingGrams ?? 100, confirmTitle: "Ajouter") { item in
                    store.addFood(item, to: meal)
                    dismiss()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer", systemImage: "xmark") { dismiss() }
                }
            }
            .searchable(text: $query, prompt: "Aliment, marque ou code-barres")
            .autocorrectionDisabled()
            .task(id: Request(query: trimmed, retry: retry)) { await search() }
        }
    }

    private func rows(_ foods: [Food]) -> some View {
        ForEach(foods) { food in
            NavigationLink(value: food) {
                FoodRow(name: food.name, detail: [food.brand, "pour 100 g"].compactMap { $0 }.joined(separator: " · "),
                        calories: food.per100g.calories)
            }
        }
    }

    private var onlineSection: some View {
        Section {
            switch online {
            case .idle:
                Text("Continue à écrire pour chercher en ligne.").foregroundStyle(.secondary)
            case .loading:
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Recherche en cours…").foregroundStyle(.secondary)
                }
            case .results(let foods) where foods.isEmpty:
                Text("Aucun produit trouvé pour « \(trimmed) ».").foregroundStyle(.secondary)
            case .results(let foods):
                rows(foods)
            case .failed(let message):
                VStack(alignment: .leading, spacing: 8) {
                    Text(message).foregroundStyle(.secondary)
                    Button("Réessayer") { retry += 1 }
                }
            }
        } header: {
            Text("Produits en ligne")
        } footer: {
            Text("Données Open Food Facts, base collaborative sous licence ODbL. Vérifie l'étiquette en cas de doute.")
        }
    }

    /// Relancée à chaque frappe : l'attente évite d'envoyer une requête par lettre.
    private func search() async {
        guard trimmed.count >= 2 else {
            online = .idle
            return
        }
        if case .results = online {} else { online = .loading }
        do {
            try await Task.sleep(for: .milliseconds(350))
            let foods = try await OpenFoodFacts.shared.search(trimmed)
            try Task.checkCancellation()
            online = .results(foods)
        } catch {
            guard !Task.isCancelled else { return }
            let offline = (error as? URLError)?.code == .notConnectedToInternet
            online = .failed(offline ? "Pas de connexion. Les aliments courants restent disponibles."
                                     : "Open Food Facts ne répond pas pour le moment.")
        }
    }
}

struct FoodQuantityView: View {
    let food: Food
    let confirmTitle: String
    let onConfirm: (FoodItem) -> Void
    @State private var grams: Double?

    init(food: Food, grams: Double, confirmTitle: String, onConfirm: @escaping (FoodItem) -> Void) {
        self.food = food
        self.confirmTitle = confirmTitle
        self.onConfirm = onConfirm
        _grams = State(initialValue: grams)
    }

    private static let range = 1.0...3000.0

    private var validGrams: Double? { grams.flatMap { Self.range.contains($0) ? $0 : nil } }

    var body: some View {
        let values = food.per100g.scaled(by: (validGrams ?? 0) / 100)
        Form {
            Section {
                VStack(alignment: .leading, spacing: 2) {
                    Text(food.name).font(.title3.weight(.semibold))
                    if let brand = food.brand { Text(brand).foregroundStyle(.secondary) }
                }
            }
            Section("Quantité") {
                NumberField(title: "Poids", unit: "g", value: $grams, range: Self.range)
            }
            Section("Apports") {
                nutrient("Calories", values.calories, "kcal", .calories)
                nutrient("Protéines", values.protein, "g", .protein)
                nutrient("Glucides", values.carbs, "g", .carbs)
                nutrient("Lipides", values.fat, "g", .fat)
            }
        }
        .navigationTitle("Quantité")
        .navigationBarTitleDisplayMode(.inline)
        .keyboardDoneButton()
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(confirmTitle, systemImage: "checkmark") {
                    if let validGrams { onConfirm(food.item(grams: validGrams)) }
                }
                .disabled(validGrams == nil)
            }
        }
    }

    private func nutrient(_ label: String, _ value: Double, _ unit: String, _ color: Color) -> some View {
        LabeledContent {
            Text("\(value.formatted(.number.precision(.fractionLength(unit == "g" ? 0...1 : 0...0)))) \(unit)").monospacedDigit()
        } label: {
            Label { Text(label) } icon: { Image(systemName: "circle.fill").font(.caption2).foregroundStyle(color) }
        }
    }
}
