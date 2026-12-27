import Foundation

enum ProgramCategory: Int, Codable, CaseIterable {
    case beginner
    case weightLoss
    case muscleGain
    case cardio
    case fullBody
    case custom

    var label: String {
        switch self {
        case .beginner: return "Débutant"
        case .weightLoss: return "Perte de poids"
        case .muscleGain: return "Prise de masse"
        case .cardio: return "Cardio"
        case .fullBody: return "Full Body"
        case .custom: return "Personnalisé"
        }
    }

    var emoji: String {
        switch self {
        case .beginner: return "🌱"
        case .weightLoss: return "🔥"
        case .muscleGain: return "💪"
        case .cardio: return "🏃"
        case .fullBody: return "⚡"
        case .custom: return "✨"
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
    var estimatedCalories: Int
    var durationMinutes: Int
    var isCustom: Bool

    var completionRate: Double {
        guard !exercises.isEmpty else { return 0 }
        return Double(exercises.filter(\.isCompleted).count) / Double(exercises.count)
    }

    var completedCount: Int {
        exercises.filter(\.isCompleted).count
    }

    init(
        id: String,
        name: String,
        description: String,
        category: ProgramCategory,
        difficulty: String,
        exercises: [Exercise],
        estimatedCalories: Int,
        durationMinutes: Int,
        isCustom: Bool = false
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.category = category
        self.difficulty = difficulty
        self.exercises = exercises
        self.estimatedCalories = estimatedCalories
        self.durationMinutes = durationMinutes
        self.isCustom = isCustom
    }
}
