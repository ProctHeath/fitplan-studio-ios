import SwiftUI

enum AppTab: Hashable {
    case summary, programs, nutrition, stats
}

/// Où se trouve l'utilisateur. Une notification ou la Dynamic Island peut l'amener à sa séance.
@MainActor @Observable
final class Router {
    static let shared = Router()

    var tab = AppTab.summary
    var homePath: [String] = []
    var programPath: [String] = []
    var isPlayerShown = false
    /// Séance demandée alors qu'une autre est en cours.
    var pendingProgramId: String?

    /// Lance ou reprend une séance.
    func play(_ programId: String) {
        let store = DataStore.shared
        if let current = store.workout, current.programId != programId {
            pendingProgramId = programId
        } else {
            store.startWorkout(programId)
            isPlayerShown = true
        }
    }

    func openWorkout() {
        if DataStore.shared.workout != nil { isPlayerShown = true }
    }

    /// Après l'enregistrement, le résumé montre la séance qui vient d'être ajoutée.
    func showSummary() {
        isPlayerShown = false
        homePath = []
        programPath = []
        tab = .summary
    }
}

struct MainTabView: View {
    @Environment(DataStore.self) private var store
    @Bindable private var router = Router.shared

    var body: some View {
        TabView(selection: $router.tab) {
            Tab("Résumé", systemImage: "heart.text.square.fill", value: .summary) {
                HomeView(selection: $router.tab, path: $router.homePath)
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
        .modifier(WorkoutAccessory(isShown: store.workout != nil))
        .fullScreenCover(isPresented: $router.isPlayerShown) { WorkoutPlayerView() }
        .alert("Une séance est déjà en cours", isPresented: Binding(
            get: { router.pendingProgramId != nil }, set: { if !$0 { router.pendingProgramId = nil } }
        ), presenting: router.pendingProgramId) { id in
            Button("Reprendre « \(currentName) »") { router.isPlayerShown = true }
            Button("L'abandonner", role: .destructive) {
                if let current = store.workout?.programId { store.discardWorkout(current) }
                router.play(id)
            }
            Button("Annuler", role: .cancel) {}
        } message: { _ in
            Text("Si tu l'abandonnes, ses séries cochées seront remises à zéro.")
        }
        .onOpenURL { _ in router.openWorkout() }
    }

    private var currentName: String { store.workout.flatMap { store.program($0.programId)?.name } ?? "" }
}

/// iOS 26.0 ne sait pas masquer cet accessoire : la séance y reste accessible depuis le résumé.
private struct WorkoutAccessory: ViewModifier {
    let isShown: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content.tabViewBottomAccessory(isEnabled: isShown) { MiniPlayer() }
        } else {
            content
        }
    }
}
