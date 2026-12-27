import SwiftUI

struct NutritionView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var searchText = ""
    @State private var showAddFood = false
    @State private var addFoodMealType: MealType = .breakfast
    @State private var expandedMeal: MealType? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.liquidGlassBackground

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        ScreenHeader(title: "Nutrition", subtitle: "Suis tes apports", icon: "leaf.fill")

                        calorieRingCard
                        macrosSummaryCard
                        mealSuggestionsSection
                        mealCardsSection
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddFood = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(DesignSystem.neonBlue)
                    }
                }
            }
            .sheet(isPresented: $showAddFood) {
                AddFoodSheet(mealType: addFoodMealType)
            }
        }
    }

    private var calorieGoal: Double {
        if let profile = dataStore.profile {
            let bmr: Double
            if profile.gender == "femme" {
                bmr = 447.593 + (9.247 * profile.weight) + (3.098 * profile.height) - (4.330 * Double(profile.age))
            } else {
                bmr = 88.362 + (13.397 * profile.weight) + (4.799 * profile.height) - (5.677 * Double(profile.age))
            }
            let factor = 1.2 + Double(max(0, profile.daysPerWeek - 1)) * (0.7 / 6.0)
            return bmr * factor
        }
        return 2000
    }

    private var calorieRingCard: some View {
        let goal = calorieGoal
        let consumed = dataStore.todayCaloriesConsumed
        let progress = min(consumed / goal, 1.0)
        let remaining = max(goal - consumed, 0)

        return DesignSystem.glassCard {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(DesignSystem.divider, lineWidth: 8)
                        .frame(width: 100, height: 100)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            LinearGradient(colors: [DesignSystem.neonPink, Color(hex: "FF6B35")],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 100, height: 100)
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 2) {
                        Text("\(Int(consumed))")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundColor(DesignSystem.textPrimary)
                        Text("kcal")
                            .font(.system(size: 10))
                            .foregroundColor(DesignSystem.textSecondary)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Calories consommées")
                        .font(.system(size: 11))
                        .foregroundColor(DesignSystem.textSecondary)

                    calorieRow(label: "Objectif", value: "\(Int(goal)) kcal", color: DesignSystem.textSecondary)
                    calorieRow(label: "Consommées", value: "\(Int(consumed)) kcal", color: DesignSystem.neonPink)
                    calorieRow(label: "Restantes", value: "\(Int(remaining)) kcal", color: DesignSystem.neonCyan)

                    NeonProgressBar(progress: progress, gradientColors: consumed >= goal
                        ? [DesignSystem.accentOrange, DesignSystem.neonPink]
                        : [DesignSystem.neonPink, Color(hex: "FF6B35")])
                }
            }
            .padding()
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(DesignSystem.neonPink.opacity(0.15), lineWidth: 1)
        )
    }

    private func calorieRow(label: String, value: String, color: Color) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(DesignSystem.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(color)
        }
    }

    private var macrosSummaryCard: some View {
        let meals = dataStore.todayMeals
        let protein = meals.reduce(0) { $0 + $1.totalProtein }
        let carbs = meals.reduce(0) { $0 + $1.totalCarbs }
        let fat = meals.reduce(0) { $0 + $1.totalFat }

        return DesignSystem.glassCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Macronutriments")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)

                HStack(spacing: 8) {
                    macroChip(label: "Protéines", value: "\(Int(protein))g", color: DesignSystem.neonBlue)
                    macroChip(label: "Glucides", value: "\(Int(carbs))g", color: DesignSystem.accentOrange)
                    macroChip(label: "Lipides", value: "\(Int(fat))g", color: DesignSystem.neonPink)
                }

                let total = protein + carbs + fat
                if total > 0 {
                    GeometryReader { proxy in
                        HStack(spacing: 0) {
                            macroBar(value: protein, total: total, color: DesignSystem.neonBlue, availableWidth: proxy.size.width)
                            macroBar(value: carbs, total: total, color: DesignSystem.accentOrange, availableWidth: proxy.size.width)
                            macroBar(value: fat, total: total, color: DesignSystem.neonPink, availableWidth: proxy.size.width)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .frame(height: 8)

                    Text("Total : \(Int(total))g")
                        .font(.system(size: 11))
                        .foregroundColor(DesignSystem.textSecondary)
                }
            }
            .padding()
        }
    }

    private func macroChip(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(color.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.25), lineWidth: 0.5))
    }

    private func macroBar(value: Double, total: Double, color: Color, availableWidth: CGFloat) -> some View {
        Rectangle()
            .fill(color)
            .frame(width: max(0, CGFloat(value / total) * availableWidth))
    }

    private var mealSuggestionsSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(FrenchFoods.all.prefix(6)) { food in
                    mealSuggestionCard(food)
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func mealSuggestionCard(_ food: FoodItem) -> some View {
        DesignSystem.glassCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: foodIcon(for: food))
                        .font(.title3)
                    Text(food.name)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(DesignSystem.textPrimary)
                        .lineLimit(1)
                }
                Text("\(Int(food.protein))g P • \(Int(food.carbs))g G • \(Int(food.fat))g L")
                    .font(.system(size: 9))
                    .foregroundColor(DesignSystem.textSecondary)
                    .lineLimit(1)
                Spacer()
                HStack {
                    Text("\(Int(food.calories)) kcal")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(DesignSystem.neonPink)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(DesignSystem.neonPink.opacity(0.1), in: RoundedRectangle(cornerRadius: 4))
                    Spacer()
                    Button {
                        dataStore.addFoodToMeal(.snack, food)
                    } label: {
                        Text("+")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(DesignSystem.neonPink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(DesignSystem.neonPink.opacity(0.4), lineWidth: 0.5))
                    }
                }
            }
            .padding(14)
            .frame(width: 160, height: 160)
        }
    }

    private func foodIcon(for food: FoodItem) -> String {
        switch food.name {
        case _ where food.name.contains("Poulet") || food.name.contains("Steak") || food.name.contains("Thon") || food.name.contains("Saumon"): return "fish.fill"
        case _ where food.name.contains("Riz") || food.name.contains("Pâtes") || food.name.contains("Pain") || food.name.contains("Avoine"): return "laurel.trailing"
        case _ where food.name.contains("Œuf") || food.name.contains("Fromage") || food.name.contains("Yaourt"): return "eggs.fill"
        case _ where food.name.contains("Avocat") || food.name.contains("Amande") || food.name.contains("Chocolat"): return "leaf.fill"
        case _ where food.name.contains("Banane") || food.name.contains("Pomme"): return "applelogo"
        case _ where food.name.contains("Salade") || food.name.contains("Patate"): return "carrot.fill"
        default: return "fork.knife"
        }
    }

    private var mealCardsSection: some View {
        VStack(spacing: 12) {
            ForEach(MealType.allCases, id: \.self) { type in
                mealCard(type)
            }
        }
    }

    private func mealCard(_ type: MealType) -> some View {
        let meals = dataStore.todayMeals.filter { $0.type == type }
        let totalCal = meals.reduce(0) { $0 + $1.totalCalories }
        let isExpanded = expandedMeal == type

        return DesignSystem.glassCard {
            VStack(spacing: 0) {
                Button {
                    withAnimation(.spring()) {
                        expandedMeal = isExpanded ? nil : type
                    }
                } label: {
                    HStack(spacing: 12) {
                        Text(type.icon)
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(type.label)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(DesignSystem.textPrimary)
                            Text(meals.isEmpty ? "Aucun aliment" : "\(meals.first?.items.count ?? 0) aliment(s)")
                                .font(.system(size: 11))
                                .foregroundColor(DesignSystem.textSecondary)
                        }
                        Spacer()
                        if totalCal > 0 {
                            Text("\(Int(totalCal)) kcal")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(DesignSystem.neonPink)
                        }
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption)
                            .foregroundColor(DesignSystem.textSecondary)
                    }
                    .padding(16)
                }

                if isExpanded {
                    Divider()
                        .background(DesignSystem.divider)

                    if meals.isEmpty {
                        Text("Aucun aliment enregistré")
                            .font(.system(size: 11))
                            .foregroundColor(DesignSystem.textSecondary)
                            .padding()
                            .frame(maxWidth: .infinity)
                    } else {
                        ForEach(meals) { meal in
                            ForEach(meal.items) { item in
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.name)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(DesignSystem.textPrimary)
                                        HStack(spacing: 6) {
                                            macroPill("P:\(Int(item.protein))g", color: DesignSystem.neonBlue)
                                            macroPill("G:\(Int(item.carbs))g", color: DesignSystem.accentOrange)
                                            macroPill("L:\(Int(item.fat))g", color: DesignSystem.neonPink)
                                            if item.grams > 0 {
                                                macroPill("\(Int(item.grams))g", color: DesignSystem.textSecondary)
                                            }
                                        }
                                    }
                                    Spacer()
                                    Text("\(Int(item.calories))")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(DesignSystem.neonPink)
                                    Button {
                                        withAnimation(.spring()) {
                                            dataStore.removeFoodFromMeal(meal.id, item.id)
                                        }
                                    } label: {
                                        Image(systemName: "trash.fill")
                                            .font(.system(size: 9))
                                            .foregroundColor(DesignSystem.neonPink.opacity(0.6))
                                            .padding(6)
                                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 6))
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                            }
                        }
                    }

                    Divider()
                        .background(DesignSystem.divider)

                    Button {
                        addFoodMealType = type
                        showAddFood = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 12))
                            Text("Ajouter un aliment")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(DesignSystem.neonPink)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private func macroPill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9))
            .foregroundColor(color)
            .padding(.horizontal, 4)
            .padding(.vertical, 1)
            .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 3))
    }
}

struct AddFoodSheet: View {
    let mealType: MealType
    @EnvironmentObject var dataStore: DataStore
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    @State private var selectedCategory: String? = nil

    private let categories = ["Tout", "Protéines", "Féculents", "Fruits & Légumes", "Produits laitiers", "Matières grasses", "Autres"]

    var filteredFoods: [FoodItem] {
        var items = FrenchFoods.all
        if !searchText.isEmpty {
            items = items.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        if let category = selectedCategory {
            items = items.filter { food in
                switch category {
                case "Protéines": return food.protein >= 15
                case "Féculents": return food.carbs >= 25
                case "Fruits & Légumes": return ["Banane", "Pomme", "Salade", "Patate", "Avocat"].contains { food.name.contains($0) }
                case "Produits laitiers": return ["Œuf", "Fromage", "Yaourt", "Lait"].contains { food.name.contains($0) }
                case "Matières grasses": return food.fat >= 10
                default: return true
                }
            }
        }
        return items
    }

    var body: some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(DesignSystem.divider)
                .frame(width: 40, height: 4)
                .padding(.top, 12)

            Text("Ajouter à \(mealType.label)")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(DesignSystem.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(DesignSystem.textSecondary)
                TextField("Rechercher un aliment...", text: $searchText)
                    .textFieldStyle(.plain)
                    .foregroundColor(DesignSystem.textPrimary)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(DesignSystem.textSecondary)
                    }
                }
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories, id: \.self) { cat in
                        Button {
                            selectedCategory = cat == "Tout" ? nil : cat
                        } label: {
                            Text(cat)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(selectedCategory == cat || (cat == "Tout" && selectedCategory == nil)
                                    ? .white : DesignSystem.textSecondary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(
                                    (selectedCategory == cat || (cat == "Tout" && selectedCategory == nil))
                                    ? DesignSystem.neonBlue : DesignSystem.cardBg,
                                    in: RoundedRectangle(cornerRadius: 10)
                                )
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(DesignSystem.divider, lineWidth: 0.5))
                        }
                    }
                }
            }

            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(filteredFoods) { food in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(food.name)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(DesignSystem.textPrimary)
                                HStack(spacing: 6) {
                                    pill("\(Int(food.calories)) kcal", DesignSystem.neonPink)
                                    pill("P:\(Int(food.protein))g", DesignSystem.neonBlue)
                                    pill("G:\(Int(food.carbs))g", DesignSystem.accentOrange)
                                    pill("L:\(Int(food.fat))g", DesignSystem.neonPink)
                                }
                            }
                            Spacer()
                            Button {
                                dataStore.addFoodToMeal(mealType, food)
                                dismiss()
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundColor(DesignSystem.neonBlue)
                                    .font(.title3)
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(DesignSystem.cardBg)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(DesignSystem.divider, lineWidth: 1))
                        )
                    }
                }
            }

            Button("Fermer") { dismiss() }
                .foregroundColor(DesignSystem.textSecondary)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 28)
                .fill(DesignSystem.surface)
                .ignoresSafeArea()
        )
    }

    private func pill(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 3))
    }
}
