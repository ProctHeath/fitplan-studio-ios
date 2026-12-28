import Foundation

/// Ce que l'utilisateur peut faire depuis l'app, l'écran verrouillé ou la Dynamic Island.
enum WorkoutAction: String, Codable, Sendable {
    case startSet, finishSet, skipRest, addRest
}

/// Une étape de la séance, prête à afficher.
struct WorkoutStage: Codable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        /// Présente un exercice avant sa première série.
        case intro
        /// Attend que l'utilisateur lance la série suivante.
        case ready
        case work, rest, done
    }

    var kind: Kind
    var title: String
    var detail: String
    /// Quantité à faire (« 10 rép. ») quand aucun décompte ne tourne.
    var amount = ""
    /// La série à faire, ou celle qui suit le repos.
    var set = 1
    /// Repos avant un nouvel exercice.
    var isNewExercise = false
    /// Début du décompte ; pour une série en attente, fin du repos.
    var start: Date?
    var end: Date?

    var countdown: ClosedRange<Date>? {
        guard let start, let end, start < end else { return nil }
        return start...end
    }

    var action: WorkoutAction? {
        switch kind {
        case .intro, .ready: return .startSet
        case .work: return .finishSet
        case .rest: return .skipRest
        case .done: return nil
        }
    }

    /// iOS peut mettre une minute à remplacer un repos fini sur l'écran verrouillé :
    /// les libellés du repos restent justes à 0:00.
    var actionTitle: String {
        switch kind {
        case .intro: return "Commencer"
        case .ready: return "Commencer la série \(set)"
        case .work: return "Série terminée"
        case .rest: return isNewExercise ? "Exercice suivant" : "Commencer la série \(set)"
        case .done: return ""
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
