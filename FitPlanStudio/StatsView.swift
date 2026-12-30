import SwiftUI

struct StatsView: View {
    private enum Period: String, CaseIterable, Identifiable {
        case week = "Semaine", month = "30 jours"
        var id: Self { self }
    }

    @Environment(DataStore.self) private var store
    @State private var period = Period.week

    var body: some View {
        let days = period == .week ? store.stats.week : store.stats.month
        let summary = period == .week ? store.stats.weekSummary : store.stats.monthSummary

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Période", selection: $period) {
                        ForEach(Period.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    Card(title: "Calories dépensées") {
                        HStack {
                            Metric(label: "Total", value: summary.burned.formatted(), unit: "kcal", color: .burned)
                            Spacer()
                            Metric(label: "Séances", value: "\(summary.sessions)", color: .workouts)
                            Spacer()
                            Metric(label: "Durée", value: Format.duration(summary.minutes))
                        }
                        DayChart(days: days, value: { Double($0.burned) }, color: .burned, unit: "kcal", isWeek: period == .week)
                            .frame(height: 160)
                    }

                    Card(title: "Calories mangées") {
                        let logged = days.filter { $0.consumed > 0 }
                        let average = logged.isEmpty ? 0 : logged.reduce(0) { $0 + $1.consumed } / Double(logged.count)
                        HStack {
                            Metric(label: "Moyenne par jour noté", value: Format.whole(average), unit: "kcal", color: .calories)
                            Spacer()
                            Metric(label: "Objectif", value: Format.whole(store.plan?.target.calories ?? 0), unit: "kcal")
                        }
                        DayChart(days: days, value: \.consumed, color: .calories, unit: "kcal", isWeek: period == .week,
                                 target: store.plan?.target.calories)
                            .frame(height: 160)
                    }

                    Card(title: "Depuis le début") {
                        Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 16) {
                            GridRow {
                                Metric(label: "Séances", value: store.stats.allTime.sessions.formatted(), color: .workouts)
                                Metric(label: "Dépensé", value: store.stats.allTime.burned.formatted(), unit: "kcal", color: .burned)
                            }
                            GridRow {
                                Metric(label: "Temps total", value: Format.duration(store.stats.allTime.minutes))
                                Metric(label: "Plus longue série", value: Format.count(store.stats.allTime.bestStreak, "jour"))
                            }
                        }
                    }

                    NavigationLink { SessionHistoryView() } label: {
                        Card {
                            HStack {
                                Label("Toutes les séances", systemImage: "clock.arrow.circlepath")
                                Spacer()
                                Text("\(store.sessions.count)").foregroundStyle(.secondary)
                                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .groupedBackground()
            .navigationTitle("Progrès")
        }
    }
}

private struct SessionHistoryView: View {
    @Environment(DataStore.self) private var store

    var body: some View {
        List {
            ForEach(store.sessions) { session in
                NavigationLink { SessionDetailView(session: session) } label: { SessionRow(session: session) }
            }
                .onDelete { offsets in
                    offsets.map { store.sessions[$0].id }.forEach(store.deleteSession)
                }
        }
        .overlay {
            if store.sessions.isEmpty {
                ContentUnavailableView("Aucune séance", systemImage: "figure.run",
                                       description: Text("Termine un programme pour la voir ici."))
            }
        }
        .navigationTitle("Séances")
        .navigationBarTitleDisplayMode(.inline)
    }
}
