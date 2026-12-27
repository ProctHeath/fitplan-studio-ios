import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(selectedTab: $selectedTab)
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Accueil")
                }
                .tag(0)

            ProgramsView()
                .tabItem {
                    Image(systemName: "dumbbell.fill")
                    Text("Programmes")
                }
                .tag(1)

            NutritionView()
                .tabItem {
                    Image(systemName: "leaf.fill")
                    Text("Nutrition")
                }
                .tag(2)

            StatsView()
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Statistiques")
                }
                .tag(3)
        }
        .preferredColorScheme(.dark)
        .tint(DesignSystem.neonBlue)
    }
}
