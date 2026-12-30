import SwiftUI

struct NutritionView: View {
    @Environment(DataStore.self) private var store
    @State private var addingTo: MealType?
    @State private var editing: EditedFood?
    @State private var photographing: MealType?

    private struct EditedFood: Identifiable {
        let item: FoodItem
        let food: Food
        let meal: MealType
        var id: String { item.id }
    }

    var body: some View {
        NavigationStack {
            List {
                if let target = store.plan?.target {
                    Section { DaySummary(eaten: store.todayNutrients, target: target) }
                }
                Section {
                    Button("Analyser une photo", systemImage: "camera") { photographing = .suggested() }
                }
                ForEach(MealType.allCases) { meal in
                    section(for: meal)
                }
            }
            .navigationTitle("Nutrition")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Ajouter un aliment", systemImage: "plus") { addingTo = .suggested() }
                }
            }
            .sheet(item: $addingTo) { AddFoodView(meal: $0) }
            .sheet(item: $photographing) { PhotoMealView(type: $0) }
            .sheet(item: $editing) { edited in
                NavigationStack {
                    FoodQuantityView(food: edited.food, grams: edited.item.grams, confirmTitle: "Enregistrer") { item in
                        store.replaceFood(edited.item.id, with: item, in: edited.meal)
                        editing = nil
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Annuler", systemImage: "xmark", role: .cancel) { editing = nil }
                        }
                    }
                }
                .presentationDetents([.medium, .large])
            }
        }
    }

    private func section(for meal: MealType) -> some View {
        let items = store.todayMeals[meal]?.items ?? []
        return Section {
            ForEach(items) { item in
                Button {
                    if let food = item.food { editing = EditedFood(item: item, food: food, meal: meal) }
                } label: {
                    FoodRow(name: item.name, detail: [item.brand, "\(Format.whole(item.grams)) g"].compactMap { $0 }.joined(separator: " · "),
                            calories: item.calories)
                }
                .tint(.primary)
            }
            .onDelete { offsets in
                store.removeFoods(Set(offsets.map { items[$0].id }), from: meal)
            }
            Button("Ajouter un aliment", systemImage: "plus") { addingTo = meal }
        } header: {
            HStack {
                Label { Text(meal.label) } icon: { Image(systemName: meal.symbol).foregroundStyle(meal.color) }
                Spacer()
                if !items.isEmpty {
                    Text("\(Format.whole(items.reduce(0) { $0 + $1.calories })) kcal").foregroundStyle(.secondary)
                }
            }
            .font(.headline).foregroundStyle(.primary).textCase(nil)
        }
    }
}

private struct DaySummary: View {
    let eaten: Nutrients
    let target: Nutrients

    var body: some View {
        let left = target.calories - eaten.calories
        VStack(spacing: 20) {
            HStack(spacing: 22) {
                ZStack {
                    Ring(progress: eaten.calories / target.calories, color: .calories, lineWidth: 15)
                    VStack(spacing: 0) {
                        Text(Format.whole(abs(left)))
                            .font(.system(.title, design: .rounded, weight: .semibold)).contentTransition(.numericText())
                        Text(left >= 0 ? "restantes" : "en trop").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 128, height: 128)
                VStack(alignment: .leading, spacing: 12) {
                    Metric(label: "Mangé", value: Format.whole(eaten.calories), unit: "kcal", color: .calories)
                    Metric(label: "Objectif", value: Format.whole(target.calories), unit: "kcal")
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 16) {
                MacroBar(label: "Protéines", value: eaten.protein, target: target.protein, color: .protein)
                MacroBar(label: "Glucides", value: eaten.carbs, target: target.carbs, color: .carbs)
                MacroBar(label: "Lipides", value: eaten.fat, target: target.fat, color: .fat)
            }
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .contain)
    }
}

struct FoodRow: View {
    let name: String
    let detail: String
    let calories: Double

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(name).lineLimit(2)
                Text(detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 12)
            Text("\(Format.whole(calories)) kcal").foregroundStyle(.secondary).monospacedDigit()
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
