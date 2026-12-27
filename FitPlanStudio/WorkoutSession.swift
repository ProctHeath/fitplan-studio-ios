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

    init(
        id: String,
        date: Date,
        programId: String,
        programName: String,
        completedExercises: Int,
        totalExercises: Int,
        caloriesBurned: Int,
        durationMinutes: Int
    ) {
        self.id = id
        self.date = date
        self.programId = programId
        self.programName = programName
        self.completedExercises = completedExercises
        self.totalExercises = totalExercises
        self.caloriesBurned = caloriesBurned
        self.durationMinutes = durationMinutes
    }
}
