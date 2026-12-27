import Charts
import SwiftUI

struct HomeView: View {
    @Environment(DataStore.self) private var store
    @Binding var selection: AppTab
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    TodayCard(selection: $selection)
                    if let program = store.recommendedProgram {
                        NavigationLink(value: program.id) { ProgramOfTheDay(program: program) }
                            .buttonStyle(.plain)
                    }
                    WeekCard(days: store.stats.week, summary: store.stats.weekSummary)
                    recentSessions
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .groupedBackground()
            .navigationTitle("Bonjour \(store.profile?.firstName ?? "")")
            .navigationSubtitle(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
            .navigationDestination(for: String.self) { WorkoutDetailView(programId: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Réglages", systemImage: "person.crop.circle") { showSettings = true }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
    }

    private var recentSessions: some View {
        Card(title: "Dernières séances") {
            if store.sessions.isEmpty {
                Text("Tes séances terminées apparaîtront ici.")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                ForEach(store.sessions.prefix(3)) { session in
                    SessionRow(session: session)
                    if session.id != store.sessions.prefix(3).last?.id { Divider() }
                }
            }
        }
    }
}

private struct TodayCard: View {
    @Environment(DataStore.self) private var store
    @Binding var selection: AppTab

    var body: some View {
        let eaten = store.todayNutrients
        let target = store.plan?.target ?? Nutrients(calories: 2000, protein: 100, carbs: 225, fat: 65)
        let sessions = store.stats.weekSummary.sessions

        Card {
            HStack(spacing: 22) {
                ZStack {
                    Ring(progress: eaten.calories / target.calories, color: .calories)
                    Ring(progress: Double(sessions) / Double(store.weeklyGoal), color: .workouts).padding(17)
                    Ring(progress: eaten.protein / max(target.protein, 1), color: .protein).padding(34)
                }
                .frame(width: 132, height: 132)

                VStack(alignment: .leading, spacing: 10) {
                    Metric(label: "Mangé", value: Format.whole(eaten.calories),
                           unit: "/ \(Format.whole(target.calories)) kcal", color: .calories)
                    Metric(label: "Séances cette semaine", value: "\(sessions)", unit: "/ \(store.weeklyGoal)", color: .workouts)
                    Metric(label: "Protéines", value: Format.whole(eaten.protein),
                           unit: "/ \(Format.whole(target.protein)) g", color: .protein)
                }
                .minimumScaleFactor(0.8)
            }
            if store.stats.currentStreak > 1 {
                Label("\(store.stats.currentStreak) jours d'affilée", systemImage: "flame.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.burned)
            }
            Button { selection = .nutrition } label: {
                Label("Ajouter un repas", systemImage: "plus").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
    }
}

private struct ProgramOfTheDay: View {
    @Environment(DataStore.self) private var store
    let program: WorkoutProgram

    var body: some View {
        Card(title: "Conseillé pour toi") {
            HStack(spacing: 14) {
                IconTile(symbol: program.category.symbol, color: program.category.color, size: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(program.name).font(.title3.weight(.semibold))
                    Text(program.facts(weight: store.weight)).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
            }
            if program.completedCount > 0 {
                ProgressView(value: program.completionRate).tint(program.category.color)
            }
        }
        .contentShape(.rect)
    }
}

struct WeekCard: View {
    let days: [DayTotal]
    let summary: FitnessStats.Summary

    var body: some View {
        Card(title: "Cette semaine") {
            HStack {
                Metric(label: "Dépensé", value: summary.burned.formatted(), unit: "kcal", color: .burned)
                Spacer()
                Metric(label: "Entraînement", value: Format.duration(summary.minutes), color: .workouts)
                Spacer()
            }
            DayChart(days: days, value: { Double($0.burned) }, color: .burned, unit: "kcal", isWeek: true)
                .frame(height: 130)
        }
    }
}

struct DayChart: View {
    let days: [DayTotal]
    let value: (DayTotal) -> Double
    let color: Color
    let unit: String
    let isWeek: Bool
    var target: Double?

    private var maximum: Double {
        max(days.map(value).max() ?? 0, target ?? 0)
    }

    var body: some View {
        Chart {
            ForEach(days) { day in
                BarMark(x: .value("Jour", day.date, unit: .day), y: .value(unit, value(day)),
                        width: .ratio(isWeek ? 0.55 : 0.7))
                    .foregroundStyle(color.gradient)
                    .cornerRadius(isWeek ? 6 : 3)
            }
            if let target {
                RuleMark(y: .value("Objectif", target))
                    .foregroundStyle(Color(.secondaryLabel))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
        }
        .chartYScale(domain: 0...(maximum > 0 ? maximum * 1.1 : 100))
        .chartXAxis {
            if isWeek {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                }
            } else {
                AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3))
        }
    }
}

extension WorkoutProgram {
    func facts(weight: Double) -> String {
        guard !exercises.isEmpty else { return "Aucun exercice pour l'instant" }
        return "\(Format.duration(plannedMinutes)) · \(calories(weight: weight, minutes: plannedMinutes)) kcal · \(difficulty)"
    }
}
