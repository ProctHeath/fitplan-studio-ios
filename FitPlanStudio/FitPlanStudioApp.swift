import SwiftUI

@main
struct FitPlanStudioApp: App {
    @State private var store = DataStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if store.profile == nil {
                    OnboardingView()
                } else {
                    MainTabView()
                }
            }
            .environment(store)
            .preferredColorScheme(.dark)
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
                store.refreshDay()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.refreshDay() }
        }
    }
}
