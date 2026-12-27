import SwiftUI
import UIKit
import OSLog

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "fitplan.studio.ios", category: "icon")

@main
struct FitPlanStudioApp: App {
    @StateObject private var dataStore = DataStore()

    var body: some Scene {
        WindowGroup {
            ContentView(dataStore: dataStore)
                .environmentObject(dataStore)
        }
    }
}

struct ContentView: View {
    let dataStore: DataStore
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase

    @State private var lastSetIcon: String? = ""

    var body: some View {
        Group {
            if dataStore.isOnboarded {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .onChange(of: colorScheme) { _, newScheme in
            updateAppIcon(for: newScheme)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                updateAppIcon(for: colorScheme)
            }
        }
    }

    private func updateAppIcon(for scheme: ColorScheme) {
        let iconName = scheme == .dark ? "DarkIcon" : nil
        guard iconName != lastSetIcon else { return }
        lastSetIcon = iconName
        logger.log("updateAppIcon called: scheme=\(scheme == .dark ? "dark" : "light"), icon=\(iconName ?? "nil")")
        guard UIApplication.shared.supportsAlternateIcons else {
            logger.error("Alternate icons not supported")
            return
        }
        UIApplication.shared.setAlternateIconName(iconName) { error in
            if let error = error {
                logger.error("Icon change error: \(error.localizedDescription)")
            } else {
                logger.log("Icon changed successfully to \(iconName ?? "default")")
            }
        }
    }
}
