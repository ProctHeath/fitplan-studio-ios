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
