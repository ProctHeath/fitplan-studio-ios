import Foundation

struct DailyStats: Identifiable, Codable, Equatable {
    var id: String { date.ISO8601Format() }
    var date: Date
    var caloriesConsumed: Double
    var caloriesBurned: Double
    var workoutCount: Int
    var streakDay: Int

    init(
        date: Date,
        caloriesConsumed: Double,
        caloriesBurned: Double,
        workoutCount: Int,
        streakDay: Int
    ) {
        self.date = date
        self.caloriesConsumed = caloriesConsumed
        self.caloriesBurned = caloriesBurned
        self.workoutCount = workoutCount
        self.streakDay = streakDay
    }
}
