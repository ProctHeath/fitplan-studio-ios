import Foundation

extension Calendar {
    /// Semaine du lundi au dimanche, quels que soient les réglages régionaux.
    static var fitness: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }
}

struct DayTotal: Identifiable, Equatable {
    let date: Date
    var burned = 0
    var consumed = 0.0
    var sessions = 0
    var minutes = 0
    var id: Date { date }
}

/// Statistiques calculées une seule fois à chaque changement de données,
/// et non à chaque affichage.
struct FitnessStats: Equatable {
    struct Summary: Equatable {
        var sessions = 0
        var minutes = 0
        var burned = 0
        var activeDays = 0
        var bestStreak = 0
    }

    private(set) var week: [DayTotal] = []
    private(set) var month: [DayTotal] = []
    private(set) var weekSummary = Summary()
    private(set) var monthSummary = Summary()
    private(set) var allTime = Summary()
    private(set) var currentStreak = 0

    init() {}

    init(sessions: [WorkoutSession], meals: [Meal], today: Date, calendar: Calendar = .fitness) {
        var days: [Date: DayTotal] = [:]
        for session in sessions {
            let day = calendar.startOfDay(for: session.date)
            var total = days[day] ?? DayTotal(date: day)
            total.burned += session.caloriesBurned
            total.minutes += session.durationMinutes
            total.sessions += 1
            days[day] = total
        }
        for meal in meals {
            let day = calendar.startOfDay(for: meal.date)
            var total = days[day] ?? DayTotal(date: day)
            total.consumed += meal.nutrients.calories
            days[day] = total
        }

        let start = calendar.startOfDay(for: today)
        func range(from first: Date, count: Int) -> [DayTotal] {
            (0..<count).compactMap { offset in
                calendar.date(byAdding: .day, value: offset, to: first).map { days[$0] ?? DayTotal(date: $0) }
            }
        }
        let monday = calendar.dateInterval(of: .weekOfYear, for: start)?.start ?? start
        week = range(from: monday, count: 7)
        month = range(from: calendar.date(byAdding: .day, value: -29, to: start) ?? start, count: 30)

        weekSummary = Self.summary(of: week, calendar: calendar)
        monthSummary = Self.summary(of: month, calendar: calendar)
        allTime = Self.summary(of: days.values.sorted { $0.date < $1.date }, calendar: calendar)

        // La série en cours tient encore si la séance du jour n'est pas faite.
        var day = start
        if (days[day]?.sessions ?? 0) == 0 {
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        while (days[day]?.sessions ?? 0) > 0 {
            currentStreak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
    }

    private static func summary(of days: [DayTotal], calendar: Calendar) -> Summary {
        var result = Summary()
        var streak = 0
        var previous: Date?
        for day in days where day.sessions > 0 {
            result.sessions += day.sessions
            result.minutes += day.minutes
            result.burned += day.burned
            result.activeDays += 1
            if let previous, calendar.dateComponents([.day], from: previous, to: day.date).day == 1 {
                streak += 1
            } else {
                streak = 1
            }
            result.bestStreak = max(result.bestStreak, streak)
            previous = day.date
        }
        return result
    }
}
