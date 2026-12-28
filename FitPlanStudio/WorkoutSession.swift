import Foundation

struct WorkoutSession: Identifiable, Codable, Equatable {
    let id: String
    var date: Date
    var programId: String
    var programName: String
    var completedExercises: Int
    var totalExercises: Int
    var caloriesBurned: Int
    var durationMinutes: Int
}

/// Séance en cours : l'exercice à faire et le décompte éventuel.
/// Les décomptes sont calés sur l'horloge : ils restent justes si l'app passe en arrière-plan.
struct ActiveWorkout: Codable, Equatable {
    struct Countdown: Codable, Equatable {
        var ends: Date
        var total: Int
        var starts: Date { ends.addingTimeInterval(-Double(total)) }
    }

    enum Phase: Codable, Equatable {
        /// Rien ne démarre seul : l'utilisateur lance chaque série.
        case ready
        /// Série comptée en répétitions.
        case lift
        /// Série à tenir.
        case work(Countdown)
        case rest(Countdown)
    }

    let programId: String
    let startedAt: Date
    var exerciseId: String?
    var phase = Phase.ready
    /// Fin du dernier repos, tant que la série suivante n'est pas lancée.
    var restEndedAt: Date?

    var countdown: Countdown? {
        switch phase {
        case .ready, .lift: return nil
        case .work(let countdown), .rest(let countdown): return countdown
        }
    }
}
