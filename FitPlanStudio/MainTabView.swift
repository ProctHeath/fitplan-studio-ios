import SwiftUI

enum AppTab: Hashable {
    case summary, programs, nutrition, stats
}

/// Où se trouve l'utilisateur. Une notification ou la Dynamic Island peut l'amener à sa séance.
@MainActor @Observable
final class Router {
    static let shared = Router()

    var tab = AppTab.summary
    var programPath: [String] = []

    func openWorkout() {
        guard let id = DataStore.shared.workout?.programId, !WorkoutAlerts.shared.isWorkoutOnScreen else { return }
        tab = .programs
        programPath = [id]
    }
}

struct MainTabView: View {
    @Bindable private var router = Router.shared

    var body: some View {
        TabView(selection: $router.tab) {
            Tab("Résumé", systemImage: "heart.text.square.fill", value: .summary) {
                HomeView(selection: $router.tab)
            }
            Tab("Programmes", systemImage: "dumbbell.fill", value: .programs) {
                ProgramsView(path: $router.programPath)
            }
            Tab("Nutrition", systemImage: "fork.knife", value: .nutrition) {
                NutritionView()
            }
            Tab("Progrès", systemImage: "chart.bar.fill", value: .stats) {
                StatsView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .onOpenURL { _ in router.openWorkout() }
    }
}
