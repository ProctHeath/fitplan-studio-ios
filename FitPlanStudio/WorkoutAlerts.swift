import ActivityKit
import UIKit
import UserNotifications

/// Recopie la séance en cours vers la Dynamic Island et programme les notifications.
@MainActor
final class WorkoutAlerts: NSObject, UNUserNotificationCenterDelegate {
    static let shared = WorkoutAlerts()

    /// Sur l'écran de la séance, le son suffit : pas de bannière par-dessus.
    var isWorkoutOnScreen = false

    private let center = UNUserNotificationCenter.current()
    private var running: Task<Void, Never>?
    /// Mise à jour qui n'a pas encore lu l'état : elle vaut pour toutes les demandes suivantes.
    private var queued: Task<Void, Never>?
    /// Notifications déjà programmées.
    private var scheduledIds: Set<String>?
    /// Séance déjà affichée : si l'utilisateur retire l'activité, on ne la remet pas.
    private var shownWorkout: Date?

    func activate() { center.delegate = self }

    /// Les mises à jour se suivent dans l'ordre, chacune avec l'état le plus récent.
    /// Une rafale d'appuis sur + n'en demande qu'une ou deux.
    func sync() async {
        if let queued { return await queued.value }
        let previous = running
        let task = Task {
            await previous?.value
            queued = nil
            await syncNotifications()
            await syncActivity()
        }
        queued = task
        running = task
        await task.value
    }

    /// La question n'est posée qu'au début d'une première séance.
    func requestPermission() async {
        guard await center.notificationSettings().authorizationStatus == .notDetermined else { return }
        if (try? await center.requestAuthorization(options: [.alert, .sound])) == true {
            scheduledIds = nil
            await sync()
        }
    }

    // MARK: - Notifications

    private static let prefix = "seance-"

    /// La date est dans l'identifiant : une notification sur le point de sonner n'est pas annulée
    /// par l'app, qui passe à l'étape suivante au même instant.
    private func syncNotifications() async {
        let now = Date.now
        var wanted: [String: WorkoutAlert] = [:]
        for alert in DataStore.shared.workoutAlerts where alert.date > now {
            wanted[Self.prefix + String(Int(alert.date.timeIntervalSince1970 * 1000))] = alert
        }
        guard Set(wanted.keys) != scheduledIds else { return }
        scheduledIds = Set(wanted.keys)
        let scheduled = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(Self.prefix) }
        center.removePendingNotificationRequests(withIdentifiers: scheduled.filter {
            wanted[$0] == nil && Self.date(of: $0) > now + 1
        })
        let delivered = await center.deliveredNotifications().map(\.request.identifier).filter { $0.hasPrefix(Self.prefix) }
        center.removeDeliveredNotifications(withIdentifiers: delivered.filter { Self.date(of: $0) < now - 2 })

        for (id, alert) in wanted where !scheduled.contains(id) {
            let content = UNMutableNotificationContent()
            content.title = alert.title
            content.body = alert.body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(alert.date.timeIntervalSinceNow, 0.1), repeats: false)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    private static func date(of id: String) -> Date {
        Date(timeIntervalSince1970: (Double(id.dropFirst(prefix.count)) ?? 0) / 1000)
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        await MainActor.run { isWorkoutOnScreen } ? [.sound] : [.sound, .banner]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        await MainActor.run { Router.shared.openWorkout() }
    }

    // MARK: - Dynamic Island et écran verrouillé

    private func syncActivity() async {
        let store = DataStore.shared
        let activities = Activity<WorkoutActivityAttributes>.activities
        guard let workout = store.workout, let state = store.workoutState,
              let program = store.program(workout.programId) else {
            for activity in activities { await activity.end(nil, dismissalPolicy: .immediate) }
            return
        }
        let content = ActivityContent(state: state, staleDate: state.now.end)
        var isShown = false
        for activity in activities {
            if activity.attributes.startedAt == workout.startedAt {
                isShown = true
                await activity.update(content)
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        guard !isShown, shownWorkout != workout.startedAt, ActivityAuthorizationInfo().areActivitiesEnabled else {
            shownWorkout = workout.startedAt
            return
        }
        let attributes = WorkoutActivityAttributes(
            programId: program.id, programName: program.name, style: program.style, startedAt: workout.startedAt)
        if (try? Activity.request(attributes: attributes, content: content)) != nil { shownWorkout = workout.startedAt }
    }
}
