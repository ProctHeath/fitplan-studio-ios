import SwiftUI

struct StatsView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var selectedTab: StatsTab = .weekly

    enum StatsTab: String, CaseIterable {
        case weekly = "Cette semaine"
        case monthly = "Ce mois"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.liquidGlassBackground

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        ScreenHeader(title: "Statistiques", subtitle: "Suis ta progression", icon: "chart.bar.fill")

                        globalStatsGrid

                        tabBar

                        if selectedTab == .weekly {
                            weeklyChartCard
                            weekSummaryCard
                        } else {
                            monthlyChartCard
                            monthSummaryCard
                        }

                        sessionHistoryCard
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var globalStatsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            globalStatCard(
                value: "\(dataStore.sessions.count)",
                label: "Séances totales",
                icon: "figure.strengthtraining.traditional",
                gradient: [DesignSystem.neonBlue, DesignSystem.neonPurple]
            )
            globalStatCard(
                value: "\(dataStore.sessions.reduce(0) { $0 + $1.caloriesBurned })",
                label: "Calories brûlées",
                icon: "flame.fill",
                gradient: [Color(hex: "FF6B35"), Color(hex: "FFB800")]
            )
            globalStatCard(
                value: formatDuration(dataStore.sessions.reduce(0) { $0 + $1.durationMinutes }),
                label: "Temps d'entraînement",
                icon: "clock.fill",
                gradient: [DesignSystem.accentGreen, DesignSystem.neonCyan]
            )
            globalStatCard(
                value: "\(dataStore.longestStreak)",
                label: "Plus longue série",
                icon: "flame.fill",
                gradient: [Color(hex: "FF2D9B"), Color(hex: "FF6B35")]
            )
        }
    }

    private func globalStatCard(value: String, label: String, icon: String, gradient: [Color]) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.white)
                .padding(10)
                .background(.ultraThinMaterial.opacity(0.3), in: RoundedRectangle(cornerRadius: 12))

            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: (gradient.first ?? DesignSystem.neonBlue).opacity(0.2), radius: 16, x: 0, y: 6)
        )
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(StatsTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.spring()) { selectedTab = tab }
                } label: {
                    Text(tab.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(selectedTab == tab ? .white : DesignSystem.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            selectedTab == tab
                            ? AnyShapeStyle(DesignSystem.primaryGradient)
                            : AnyShapeStyle(Color.clear),
                            in: RoundedRectangle(cornerRadius: 10)
                        )
                }
            }
        }
        .padding(4)
        .background(DesignSystem.cardBg, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(DesignSystem.divider, lineWidth: 1))
    }

    private var weeklyChartCard: some View {
        DesignSystem.glassCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Calories brûlées")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)

                let chartData = dataStore.weeklyCaloriesChart
                let maxVal = max(chartData.max() ?? 1, 1)

                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(Array(chartData.enumerated()), id: \.offset) { i, val in
                        VStack(spacing: 6) {
                            if val > 0 {
                                Text("\(Int(val))")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundColor(DesignSystem.neonBlue)
                            }
                            RoundedRectangle(cornerRadius: 6)
                                .fill(LinearGradient(colors: [DesignSystem.neonPurple, DesignSystem.neonBlue],
                                                     startPoint: .bottom, endPoint: .top))
                                .frame(height: max(4, CGFloat(val / maxVal) * 140))
                                .shadow(color: DesignSystem.neonBlue.opacity(0.15), radius: 4)
                            Text(dayLabel(i))
                                .font(.system(size: 10))
                                .foregroundColor(DesignSystem.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 160)
            }
            .padding()
        }
    }

    private func dayLabel(_ index: Int) -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let date = calendar.date(byAdding: .day, value: -(6 - index), to: today) else { return "" }
        let weekday = calendar.component(.weekday, from: date)
        let labels = ["", "D", "L", "M", "M", "J", "V", "S"]
        return labels[safe: weekday] ?? ""
    }

    private var weekSummaryCard: some View {
        DesignSystem.glassCard {
            HStack(spacing: 0) {
                weekSummaryItem(value: "\(dataStore.weekSessions.count)", label: "Séances", icon: "figure.strengthtraining.traditional", color: DesignSystem.neonBlue)
                Rectangle().fill(DesignSystem.divider).frame(width: 1, height: 40)
                weekSummaryItem(value: "\(dataStore.weekSessions.reduce(0) { $0 + $1.caloriesBurned })", label: "Calories", icon: "flame.fill", color: DesignSystem.accentOrange)
                Rectangle().fill(DesignSystem.divider).frame(width: 1, height: 40)
                weekSummaryItem(value: formatDuration(dataStore.weekSessions.reduce(0) { $0 + $1.durationMinutes }), label: "Durée", icon: "clock.fill", color: DesignSystem.neonCyan)
            }
            .padding()
        }
    }

    private func weekSummaryItem(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(DesignSystem.textPrimary)
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var monthlyChartCard: some View {
        DesignSystem.glassCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Calories (30 jours)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)

                let stats = dataStore.monthStats
                let maxVal = max(stats.map { max($0.caloriesBurned, $0.caloriesConsumed) }.max() ?? 1, 1)

                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(Array(stats.enumerated()), id: \.offset) { i, stat in
                        VStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(DesignSystem.accentOrange)
                                .frame(width: 6, height: max(2, CGFloat(stat.caloriesConsumed / maxVal) * 80))
                            RoundedRectangle(cornerRadius: 3)
                                .fill(DesignSystem.neonBlue)
                                .frame(width: 6, height: max(2, CGFloat(stat.caloriesBurned / maxVal) * 80))
                            if i % 7 == 0 {
                                Text("\(Calendar.current.component(.day, from: stat.date))")
                                    .font(.system(size: 6))
                                    .foregroundColor(DesignSystem.textSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 100)

                HStack(spacing: 16) {
                    legendDot(color: DesignSystem.accentOrange, label: "Consommées")
                    legendDot(color: DesignSystem.neonBlue, label: "Brûlées")
                }
            }
            .padding()
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(DesignSystem.textSecondary)
        }
    }

    private var monthSummaryCard: some View {
        let stats = dataStore.monthStats
        let totalSessions = stats.reduce(0) { $0 + $1.workoutCount }
        let totalBurned = stats.reduce(0) { $0 + $1.caloriesBurned }
        let totalConsumed = stats.reduce(0) { $0 + $1.caloriesConsumed }
        let daysTrained = stats.filter { $0.workoutCount > 0 }.count

        return DesignSystem.glassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Résumé du mois")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    monthStatRow(value: "\(totalSessions)", label: "Séances", dot: DesignSystem.neonBlue)
                    monthStatRow(value: formatDuration(dataStore.monthSessions.reduce(0) { $0 + $1.durationMinutes }), label: "Durée", dot: DesignSystem.neonCyan)
                    monthStatRow(value: "\(Int(totalBurned))", label: "Cal brûlées", dot: DesignSystem.accentOrange)
                    monthStatRow(value: "\(Int(totalConsumed))", label: "Cal consommées", dot: DesignSystem.neonPink)
                    monthStatRow(value: "\(daysTrained)", label: "Jours actifs", dot: DesignSystem.accentGreen)
                    monthStatRow(value: "\(dataStore.monthLongestStreak)", label: "Meilleure série", dot: DesignSystem.accentOrange)
                }
            }
            .padding()
        }
    }

    private func monthStatRow(value: String, label: String, dot: Color) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(dot)
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)
                Text(label)
                    .font(.system(size: 10))
                    .foregroundColor(DesignSystem.textSecondary)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(DesignSystem.cardBg)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(DesignSystem.divider, lineWidth: 0.5))
        )
    }

    private var sessionHistoryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Historique des séances")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)
                Spacer()
            }

            if dataStore.sessions.isEmpty {
                DesignSystem.glassCard {
                    Text("Aucune séance pour le moment")
                        .font(DesignSystem.body)
                        .foregroundColor(DesignSystem.textSecondary)
                        .padding()
                        .frame(maxWidth: .infinity)
                }
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(dataStore.sessions.prefix(10)) { session in
                        SessionRow(session: session)
                    }
                }
            }
        }
    }

    private func formatDuration(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        if h > 0 {
            return "\(h)h\(m)"
        }
        return "\(m)min"
    }
}
