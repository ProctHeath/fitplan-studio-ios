import SwiftUI

struct ProgramsView: View {
    @EnvironmentObject var dataStore: DataStore

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.liquidGlassBackground

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        ScreenHeader(
                            title: "Programmes",
                            subtitle: "Choisissez votre programme d'entraînement",
                            icon: "dumbbell.fill"
                        )
                        .padding(.bottom, 16)

                        recommendedProgram
                        programList
                        exerciseSuggestions
                            .padding(.bottom, 100)
                    }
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

    @ViewBuilder
    private var recommendedProgram: some View {
        if let profile = dataStore.profile {
            let rec = DemoData.getProgramsForProfile(profile).first
            if let prog = rec {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundColor(DesignSystem.accentOrange)
                        Text("Recommandé pour toi")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(DesignSystem.textPrimary)
                    }
                    .padding(.horizontal)

                    NavigationLink(destination: WorkoutDetailView(program: prog)) {
                        DesignSystem.glassCard {
                            HStack(spacing: 0) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(LinearGradient(
                                            colors: DesignSystem.categoryGradient(for: prog.category),
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ))
                                        .frame(width: 80, height: 80)
                                        .cornerRadius(20, corners: [.topLeft])
                                    Text(prog.category.emoji)
                                        .font(.system(size: 32))
                                }

                                HStack(spacing: 0) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Text(prog.name)
                                                .font(.system(size: 15, weight: .heavy))
                                                .foregroundColor(DesignSystem.textPrimary)
                                            Spacer()
                                            HStack(spacing: 2) {
                                                Image(systemName: "star.fill")
                                                    .font(.system(size: 8))
                                                    .foregroundColor(DesignSystem.accentOrange)
                                                Text("Recommandé")
                                                    .font(.system(size: 8, weight: .bold))
                                                    .foregroundColor(DesignSystem.accentOrange)
                                            }
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(DesignSystem.accentOrange.opacity(0.15), in: RoundedRectangle(cornerRadius: 4))
                                        }
                                        Text(prog.description)
                                            .font(.system(size: 11))
                                            .foregroundColor(DesignSystem.textSecondary)
                                            .lineLimit(1)
                                        HStack(spacing: 6) {
                                            MiniChip(label: "\(prog.durationMinutes) min")
                                            MiniChip(label: "\(prog.estimatedCalories) kcal")
                                            MiniChip(label: prog.difficulty)
                                        }
                                    }
                                    .padding(.leading, 12)

                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(DesignSystem.textSecondary)
                                        .padding(.leading, 8)
                                        .padding(.trailing, 12)
                                }
                            }
                        }
                        .shadow(color: DesignSystem.neonPurple.opacity(0.2), radius: 20, x: 0, y: 0)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)
                }
                .padding(.bottom, 16)
            }
        }
    }

    private var programList: some View {
        VStack(spacing: 12) {
            ForEach(dataStore.programs) { program in
                NavigationLink(destination: WorkoutDetailView(program: program)) {
                    ProgramCardSwift(program: program)
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
            }
        }
    }

    @ViewBuilder
    private var exerciseSuggestions: some View {
        if let profile = dataStore.profile {
            let exercises = ExerciseAdvice.getExercisesForProfile(profile)
            if !exercises.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Divider()
                        .background(DesignSystem.divider)
                        .padding(.horizontal)

                    HStack(spacing: 6) {
                        Image(systemName: "lightbulb.fill")
                            .font(.caption)
                            .foregroundColor(DesignSystem.accentOrange)
                        Text("Exercices suggérés pour toi")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(DesignSystem.textPrimary)
                    }
                    .padding(.horizontal)

                    Text("Ajoute-les à ton programme personnalisé")
                        .font(.system(size: 11))
                        .foregroundColor(DesignSystem.textSecondary)
                        .padding(.horizontal)

                    ForEach(exercises) { suggestion in
                        suggestionCard(suggestion)
                            .padding(.horizontal)
                    }
                }
                .padding(.top, 12)
            }
        }
    }

    private func suggestionCard(_ s: ExerciseSuggestion) -> some View {
        DesignSystem.glassCard {
            HStack(spacing: 12) {
                Text(s.emoji)
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.name)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(DesignSystem.textPrimary)
                    Text(s.description)
                        .font(.system(size: 10))
                        .foregroundColor(DesignSystem.textSecondary)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        MiniChip(label: "\(s.defaultSets)×\(s.defaultReps)")
                        MiniChip(label: "\(s.defaultRest)s repos")
                    }
                }
                Spacer()
                Button {
                    let ex = Exercise(
                        id: "sug_\(UUID().uuidString)", name: s.name,
                        sets: s.defaultSets, reps: s.defaultReps,
                        restSeconds: s.defaultRest, category: s.category
                    )
                    dataStore.addExerciseToCustom(ex)
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(DesignSystem.neonBlue)
                }
            }
            .padding()
        }
    }
}

struct ProgramCardSwift: View {
    let program: WorkoutProgram
    @EnvironmentObject var dataStore: DataStore

    private var isRecommended: Bool {
        guard let profile = dataStore.profile else { return false }
        return DemoData.getProgramsForProfile(profile).first?.id == program.id
    }

    private var gradientColors: [Color] {
        DesignSystem.categoryGradient(for: program.category)
    }

    var body: some View {
        DesignSystem.glassCard {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Text(program.category.emoji)
                        .font(.system(size: 28))
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(program.name)
                                .font(.system(size: 17, weight: .heavy))
                                .foregroundColor(.white)
                            Spacer()
                            if isRecommended {
                                HStack(spacing: 2) {
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 8))
                                    Text("Recommandé")
                                        .font(.system(size: 9, weight: .bold))
                                }
                                .foregroundColor(DesignSystem.accentOrange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(DesignSystem.accentOrange.opacity(0.15), in: RoundedRectangle(cornerRadius: 4))
                            }
                        }
                        Text(program.description)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.8))
                            .lineLimit(1)
                    }
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(EdgeInsets(top: 18, leading: 18, bottom: 14, trailing: 18))
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(LinearGradient(
                            colors: gradientColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                )

                VStack(spacing: 12) {
                    HStack {
                        InfoChip(icon: "timer", label: "\(program.durationMinutes) min")
                        InfoChip(icon: "flame.fill", label: "\(program.estimatedCalories) kcal")
                        InfoChip(icon: "chart.bar.fill", label: program.difficulty)
                        Spacer()
                        InfoChip(icon: "dumbbell.fill", label: "\(program.exercises.count) ex.")
                    }

                    if program.completionRate > 0 {
                        HStack(spacing: 8) {
                            NeonProgressBar(
                                progress: program.completionRate,
                                gradientColors: gradientColors
                            )
                            Text("\(program.completedCount)/\(program.exercises.count)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(DesignSystem.textSecondary)
                        }
                    }
                }
                .padding(EdgeInsets(top: 12, leading: 18, bottom: 16, trailing: 18))
            }
        }
        .shadow(color: (gradientColors.first ?? DesignSystem.neonBlue).opacity(0.15), radius: 16, x: 0, y: 0)
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}
