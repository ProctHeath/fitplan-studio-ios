import SwiftUI

@main
struct FitPlanStudioApp: App {
    @State private var store = DataStore.shared
    @Environment(\.scenePhase) private var scenePhase
    /// Pas d'animation d'ouverture si une séance attend.
    @State private var isLaunching = DataStore.shared.workout == nil

    init() { WorkoutAlerts.shared.activate() }

    var body: some Scene {
        WindowGroup {
            Group {
                if store.profile == nil {
                    OnboardingView()
                } else {
                    MainTabView()
                }
            }
            .overlay { if isLaunching { LaunchView { isLaunching = false } } }
            .environment(store)
            .preferredColorScheme(.dark)
            .background { WorkoutFollower(store: store) }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
                store.refreshDay()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.refreshDay() }
        }
    }

}

/// Suit la séance en cours. Une vue à part : elle change sans redessiner toute l'app.
private struct WorkoutFollower: View {
    let store: DataStore

    var body: some View {
        Color.clear
            .task(id: store.workout?.countdown) { await waitForCountdown() }
            .onChange(of: store.workoutState, initial: true) { old, new in
                Task { await WorkoutAlerts.shared.sync() }
                if old == nil, new != nil { Task { await WorkoutAlerts.shared.requestPermission() } }
            }
    }

    private func waitForCountdown() async {
        guard let end = store.workout?.countdown?.ends else { return }
        try? await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow)))
        guard !Task.isCancelled else { return }
        store.catchUp()
    }
}
