import Foundation

enum ProgramCategory: Int, Codable, CaseIterable, Sendable {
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

    var style: ProgramStyle {
        switch self {
        case .beginner: return ProgramStyle(icon: .walk, tint: .green)
        case .weightLoss: return ProgramStyle(icon: .flame, tint: .orange)
        case .muscleGain: return ProgramStyle(icon: .dumbbell, tint: .indigo)
        case .cardio: return ProgramStyle(icon: .run, tint: .pink)
        case .fullBody: return ProgramStyle(icon: .strength, tint: .blue)
        case .custom: return ProgramStyle()
        }
    }
}
