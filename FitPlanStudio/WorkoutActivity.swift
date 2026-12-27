import ActivityKit
import AppIntents

/// Partagé entre l'app et l'extension qui dessine la Dynamic Island.
struct WorkoutActivityAttributes: ActivityAttributes {
    typealias ContentState = WorkoutState

    let programId: String
    let programName: String
    let style: ProgramStyle
    let startedAt: Date
}

/// Les boutons de l'écran verrouillé. iOS exécute l'action dans l'app, sans l'ouvrir.
struct WorkoutIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Action de la séance"
    static let isDiscoverable = false

    @Parameter(title: "Action") var action: String

    init() {}

    init(_ action: WorkoutAction) { self.action = action.rawValue }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !ACTIVITY_EXTENSION
        if let action = WorkoutAction(rawValue: action) {
            DataStore.shared.perform(action)
            await WorkoutAlerts.shared.sync()
        }
        #endif
        return .result()
    }
}
