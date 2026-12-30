import Foundation

extension Calendar {
    /// Semaine du lundi au dimanche, quels que soient les réglages régionaux.
    static var fitness: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }

    /// Du début du jour au début du suivant.
    func day(of date: Date) -> Range<Date> {
        guard let day = dateInterval(of: .day, for: date) else { return date..<date.addingTimeInterval(1) }
        return day.start..<day.end
    }

    /// Dans quelques pays, l'heure change à minuit : ce jour-là commence à 1 h, et pas les voisins.
    func startOfDay(_ offset: Int, daysFrom date: Date) -> Date {
        self.date(byAdding: .day, value: offset, to: date).map(startOfDay(for:)) ?? date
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
        // Interroger le calendrier est lent, et les données se suivent : le même jour n'est cherché qu'une fois.
        var current = today..<today
        func dayStart(_ date: Date) -> Date {
            if !current.contains(date) {
                current = calendar.day(of: date)
            }
            return current.lowerBound
        }
        for session in sessions {
            let day = dayStart(session.date)
            var total = days[day] ?? DayTotal(date: day)
            total.burned += session.caloriesBurned
            total.minutes += session.durationMinutes
            total.sessions += 1
            days[day] = total
        }
        for meal in meals {
            let day = dayStart(meal.date)
            var total = days[day] ?? DayTotal(date: day)
            total.consumed += meal.nutrients.calories
            days[day] = total
        }

        let start = calendar.startOfDay(for: today)
        func range(from first: Date, count: Int) -> [DayTotal] {
            (0..<count).map { offset in
                let day = calendar.startOfDay(offset, daysFrom: first)
                return days[day] ?? DayTotal(date: day)
            }
        }
        let monday = calendar.dateInterval(of: .weekOfYear, for: start)?.start ?? start
        week = range(from: monday, count: 7)
        month = range(from: calendar.startOfDay(-29, daysFrom: start), count: 30)

        weekSummary = Self.summary(of: week)
        monthSummary = Self.summary(of: month)
        allTime = Self.summary(of: days.values.sorted { $0.date < $1.date })

        // La série en cours tient encore si la séance du jour n'est pas faite.
        var day = start
        if (days[day]?.sessions ?? 0) == 0 {
            day = calendar.startOfDay(-1, daysFrom: day)
        }
        while (days[day]?.sessions ?? 0) > 0 {
            currentStreak += 1
            day = calendar.startOfDay(-1, daysFrom: day)
        }
    }

    private static func summary(of days: [DayTotal]) -> Summary {
        var result = Summary()
        var streak = 0
        var previous: Date?
        for day in days where day.sessions > 0 {
            result.sessions += day.sessions
            result.minutes += day.minutes
            result.burned += day.burned
            result.activeDays += 1
            // Un jour dure de 23 à 25 h : deux débuts de jour à moins de 36 h se suivent.
            if let previous, day.date.timeIntervalSince(previous) < 36 * 3600 {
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
