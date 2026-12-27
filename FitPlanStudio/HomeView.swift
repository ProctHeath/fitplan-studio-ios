import SwiftUI

struct HomeView: View {
    @EnvironmentObject var dataStore: DataStore
    @Binding var selectedTab: Int

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.liquidGlassBackground

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        header
                        heroStatsCard
                        weeklyProgressCard
                        weeklyChartCard
                        quickActionsRow
                        recentActivityCard
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: SettingsView()) {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(DesignSystem.textSecondary)
                    }
                }
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Bonjour\(dataStore.profile.map { ", \($0.firstName)" } ?? "")")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)
                Text("FitPlan Studio")
                    .font(.system(size: 13))
                    .foregroundColor(DesignSystem.textSecondary)
            }
            Spacer()
            if dataStore.winStreak > 0 {
                HStack(spacing: 4) {
                    Text("\u{1F525}")
                    Text("\(dataStore.winStreak) jours")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    LinearGradient(colors: [Color(hex: "FF6B35"), Color(hex: "FFB800")],
                                   startPoint: .leading, endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: 20)
                )
            }
        }
        .padding()
        .background(
            LinearGradient(colors: [DesignSystem.background, Color(hex: "0A0A22")],
                           startPoint: .top, endPoint: .bottom)
        )
    }

    private var heroStatsCard: some View {
        DesignSystem.glassCard {
            VStack(spacing: 16) {
                HStack {
                    Text("Aujourd'hui")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.clear)
                        .overlay(LinearGradient(colors: [DesignSystem.neonBlue, DesignSystem.neonPurple],
                                                 startPoint: .leading, endPoint: .trailing)
                            .mask(Text("Aujourd'hui")
                                .font(.system(size: 15, weight: .bold, design: .rounded))))
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 9))
                        Text(Date().formatted(date: .abbreviated, time: .omitted))
                            .font(.system(size: 9))
                    }
                    .foregroundColor(DesignSystem.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(DesignSystem.textSecondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 6))
                }

                HStack(spacing: 0) {
                    bigStatItem(value: "\(Int(dataStore.todayCaloriesConsumed))", unit: "kcal", label: "Consommées", icon: "fork.knife", color: DesignSystem.accentOrange)
                    Divider().frame(width: 1, height: 60).background(DesignSystem.divider)
                    bigStatItem(value: "\(Int(dataStore.todayCaloriesBurned))", unit: "kcal", label: "Brûlées", icon: "flame.fill", color: DesignSystem.neonCyan)
                    Divider().frame(width: 1, height: 60).background(DesignSystem.divider)
                    bigStatItem(value: "\(dataStore.todayWorkoutsCount)", unit: "", label: "Séances", icon: "figure.strengthtraining.traditional", color: DesignSystem.neonBlue)
                }

                let net = Int(dataStore.todayCaloriesConsumed - dataStore.todayCaloriesBurned)
                HStack(spacing: 6) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 10))
                        .foregroundColor(DesignSystem.textSecondary)
                    Text("Bilan net : \(net) kcal")
                        .font(.system(size: 11))
                        .foregroundColor(DesignSystem.textSecondary)
                }
            }
            .padding()
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(DesignSystem.neonBlue.opacity(0.15), lineWidth: 1)
        )
    }

    private func bigStatItem(value: String, unit: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(color)
                .padding(8)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            HStack(spacing: 2) {
                Text(value)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 9))
                        .foregroundColor(DesignSystem.textSecondary)
                }
            }
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(DesignSystem.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var weeklyProgressCard: some View {
        DesignSystem.glassCard {
            VStack(spacing: 14) {
                HStack {
                    Text("Objectif Semaine")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(DesignSystem.textPrimary)
                    Spacer()
                    NavigationLink(destination: SettingsView()) {
                        Text("Modifier")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(DesignSystem.neonBlue)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(DesignSystem.neonBlue.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(DesignSystem.neonBlue.opacity(0.3), lineWidth: 0.5))
                    }
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(dataStore.weekSessions.count)")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundColor(.clear)
                        .overlay(LinearGradient(colors: [DesignSystem.neonBlue, DesignSystem.neonPurple],
                                                 startPoint: .leading, endPoint: .trailing)
                            .mask(Text("\(dataStore.weekSessions.count)")
                                .font(.system(size: 32, weight: .heavy, design: .rounded))))
                    Text("/\(dataStore.weeklyGoal)")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(DesignSystem.textSecondary)
                    Text("séances")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(DesignSystem.textSecondary)
                    Spacer()
                    let pct = dataStore.weeklyProgress * 100
                    Text("\(Int(pct))%")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(DesignSystem.neonCyan)
                }

                NeonProgressBar(
                    progress: dataStore.weeklyProgress,
                    gradientColors: dataStore.weeklyProgress >= 1
                        ? [DesignSystem.accentGreen, DesignSystem.neonCyan]
                        : [DesignSystem.neonBlue, DesignSystem.neonPurple]
                )

                Text(dataStore.weeklyProgress >= 1
                    ? "Objectif atteint cette semaine !"
                    : "Encore \(dataStore.weeklyGoal - dataStore.weekSessions.count) séance(s) cette semaine")
                    .font(.system(size: 11))
                    .foregroundColor(DesignSystem.textSecondary)
            }
            .padding()
        }
    }

    private var weeklyChartCard: some View {
        DesignSystem.glassCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Calories brûlées")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(DesignSystem.textPrimary)
                    Spacer()
                    Text("Cette semaine")
                        .font(.system(size: 11))
                        .foregroundColor(DesignSystem.textSecondary)
                }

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
                                .fill(val > 0
                                    ? LinearGradient(colors: [DesignSystem.neonPurple, DesignSystem.neonBlue],
                                                     startPoint: .bottom, endPoint: .top)
                                    : LinearGradient(colors: [DesignSystem.divider, DesignSystem.divider],
                                                     startPoint: .bottom, endPoint: .top)
                                )
                                .frame(height: max(4, CGFloat(val / maxVal) * 90))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(DesignSystem.neonBlue.opacity(0.2), lineWidth: 0.5)
                                )
                            Text(dayLabel(i))
                                .font(.system(size: 9))
                                .foregroundColor(DesignSystem.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 120)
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

    private var quickActionsRow: some View {
        HStack(spacing: 12) {
            quickActionCard(
                icon: "dumbbell.fill",
                label: "Programmes",
                subtitle: "Trouve ton programme",
                gradient: [DesignSystem.neonBlue, DesignSystem.neonPurple],
                tab: 1
            )
            .frame(maxWidth: .infinity)

            quickActionCard(
                icon: "leaf.fill",
                label: "Nutrition",
                subtitle: "Suis tes repas",
                gradient: [Color(hex: "FF6B35"), Color(hex: "FFB800")],
                tab: 2
            )
            .frame(maxWidth: .infinity)
        }
    }

    private func quickActionCard(icon: String, label: String, subtitle: String, gradient: [Color], tab: Int) -> some View {
        Button {
            selectedTab = tab
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .foregroundColor(.white)
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.8))
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
            )
        }
        .buttonStyle(.plain)
    }

    private var recentActivityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Dernières séances")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(DesignSystem.textPrimary)
                Spacer()
            }

            if dataStore.sessions.isEmpty {
                DesignSystem.glassCard {
                    Text("Aucune séance pour le moment.\nCommence un programme !")
                        .font(DesignSystem.body)
                        .foregroundColor(DesignSystem.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding()
                        .frame(maxWidth: .infinity)
                }
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(dataStore.sessions.prefix(5)) { session in
                        SessionRow(session: session)
                    }
                }
            }
        }
    }
}

struct ProfileCircle: View {
    let profile: UserProfile

    var body: some View {
        ZStack {
            Circle()
                .fill(DesignSystem.primaryGradient)
                .frame(width: 48, height: 48)
            Text(profile.firstName.prefix(1).uppercased())
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.white)
        }
    }
}

struct SessionRow: View {
    let session: WorkoutSession

    var body: some View {
        DesignSystem.glassCard {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(DesignSystem.neonBlue.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: "figure.strengthtraining.traditional")
                        .foregroundColor(DesignSystem.neonBlue)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(session.programName)
                        .font(DesignSystem.headline)
                        .foregroundColor(DesignSystem.textPrimary)
                    Text(session.date.formatted(date: .abbreviated, time: .shortened))
                        .font(DesignSystem.caption)
                        .foregroundColor(DesignSystem.textSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(session.caloriesBurned) kcal")
                        .font(DesignSystem.headline)
                        .foregroundColor(DesignSystem.neonCyan)
                    Text("\(session.durationMinutes) min")
                        .font(DesignSystem.caption)
                        .foregroundColor(DesignSystem.textSecondary)
                }
            }
            .padding()
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
