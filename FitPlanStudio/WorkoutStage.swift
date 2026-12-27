import Foundation

/// Ce que l'utilisateur peut faire depuis l'app, l'écran verrouillé ou la Dynamic Island.
enum WorkoutAction: String, Codable, Sendable {
    case finishSet, startTimer, skipRest, addRest
}

/// Une étape de la séance, prête à afficher.
struct WorkoutStage: Codable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        case ready, work, rest, done
    }

    var kind: Kind
    var title: String
    var detail: String
    /// Quantité à faire (« 10 rép. ») quand aucun décompte ne tourne.
    var amount = ""
    var isTimed = false
    var start: Date?
    var end: Date?

    var countdown: ClosedRange<Date>? {
        guard let start, let end, start < end else { return nil }
        return start...end
    }

    var action: WorkoutAction? {
        switch kind {
        case .ready: return isTimed ? .startTimer : .finishSet
        case .work: return .finishSet
        case .rest: return .skipRest
        case .done: return nil
        }
    }

    var actionTitle: String {
        switch action {
        case .startTimer: return "Lancer le chrono"
        case .finishSet: return "Série terminée"
        case .skipRest: return "Passer le repos"
        case .addRest: return "+15 s"
        case nil: return ""
        }
    }
}

/// `next` prend le relais après la fin du décompte, même si l'app est suspendue.
struct WorkoutState: Codable, Hashable, Sendable {
    var now: WorkoutStage
    var next: WorkoutStage?
}

struct WorkoutAlert: Hashable, Sendable {
    var date: Date
    var title: String
    var body: String
}
