import Foundation

struct WorkoutProgram: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var description: String
    var category: ProgramCategory
    var difficulty: String
    var exercises: [Exercise]
    var durationMinutes: Int
    var isCustom: Bool = false
    /// Icône et couleur choisies pour une séance personnelle.
    var customStyle: ProgramStyle?

    var style: ProgramStyle { customStyle ?? category.style }

    var completedCount: Int { exercises.count(where: \.isCompleted) }
    var completedSets: Int { exercises.reduce(0) { $0 + $1.completedSets } }
    var totalSets: Int { exercises.reduce(0) { $0 + $1.sets } }

    /// Avancement compté en séries.
    var completionRate: Double {
        totalSets == 0 ? 0 : Double(completedSets) / Double(totalSets)
    }

    /// L'exercice à faire : celui en cours s'il lui reste des séries, sinon le prochain inachevé.
    func nextExercise(from id: String?) -> Exercise? {
        let start = exercises.firstIndex { $0.id == id } ?? 0
        return (exercises[start...] + exercises[..<start]).first { !$0.isCompleted }
    }

    /// Une séance personnelle dure ce que durent ses exercices.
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
