import SwiftUI

enum AppTab: Hashable {
    case summary, programs, nutrition, stats
}

struct MainTabView: View {
    @State private var selection = AppTab.summary

    var body: some View {
        TabView(selection: $selection) {
            Tab("Résumé", systemImage: "heart.text.square.fill", value: .summary) {
                HomeView(selection: $selection)
            }
            Tab("Programmes", systemImage: "dumbbell.fill", value: .programs) {
                ProgramsView()
            }
            Tab("Nutrition", systemImage: "fork.knife", value: .nutrition) {
                NutritionView()
            }
            Tab("Progrès", systemImage: "chart.bar.fill", value: .stats) {
                StatsView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}
