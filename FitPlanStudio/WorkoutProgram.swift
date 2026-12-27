import Foundation

enum ProgramCategory: Int, Codable, CaseIterable {
    case beginner
    case weightLoss
    case muscleGain
    case cardio
    case fullBody
    case custom

    /// Intensité moyenne (MET), d'après le Compendium of Physical Activities.
    var met: Double {
        switch self {
        case .beginner: return 3.8
        case .weightLoss: return 8.0
        case .muscleGain: return 5.0
        case .cardio: return 7.0
        case .fullBody: return 5.5
        case .custom: return 5.0
        }
    }
}

struct WorkoutProgram: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var description: String
    var category: ProgramCategory
    var difficulty: String
    var exercises: [Exercise]
    var durationMinutes: Int
    var isCustom: Bool = false

    var completedCount: Int { exercises.count(where: \.isCompleted) }

    var completionRate: Double {
        exercises.isEmpty ? 0 : Double(completedCount) / Double(exercises.count)
    }

    /// Un programme personnalisé dure ce que durent ses exercices.
    var plannedMinutes: Int {
        guard isCustom else { return durationMinutes }
        guard !exercises.isEmpty else { return 0 }
        let seconds = exercises.reduce(0) { $0 + $1.estimatedSeconds } + (exercises.count - 1) * 60
        return max(5, Int((Double(seconds) / 60).rounded()))
    }

    func calories(weight: Double, minutes: Int) -> Int {
        Int(Energy.burned(met: category.met, weight: weight, minutes: Double(minutes)).rounded())
    }
}
