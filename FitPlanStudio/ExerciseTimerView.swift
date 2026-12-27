import SwiftUI

/// Guide une série après l'autre. Les temps sont calés sur l'horloge :
/// le décompte reste juste même si l'app passe en arrière-plan.
struct ExerciseTimerView: View {
    private enum Phase: Equatable {
        case ready
        case work(ends: Date?)
        case rest(ends: Date)
        case done
    }

    @Environment(\.dismiss) private var dismiss
    let exercise: Exercise
    let color: Color
    let onComplete: () -> Void

    @State private var set = 1
    @State private var phase = Phase.ready
    @State private var startedAt: Date?
    @State private var totalSeconds = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                Text(phase == .done ? "Exercice terminé" : "Série \(set) sur \(exercise.sets)")
                    .font(.title3.weight(.medium)).foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                dial.frame(width: 270, height: 270)
                setDots
                Text(caption).font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center).frame(minHeight: 40, alignment: .top)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
            .safeAreaBar(edge: .bottom) { mainButton.padding(.horizontal, 20).padding(.bottom, 8) }
            .navigationTitle(exercise.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer", systemImage: "xmark") { dismiss() }
                }
                if phase != .ready {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Recommencer", systemImage: "arrow.counterclockwise", action: restart)
                    }
                }
            }
        }
        .task(id: phase) { await waitForEnd() }
        .sensoryFeedback(.success, trigger: phase) { _, new in new != .ready }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    // MARK: - Cadran

    @ViewBuilder
    private var dial: some View {
        switch phase {
        case .ready:
            dialFace(progress: 0, tint: color) { bigText(exercise.amountLabel) }
        case .work(let ends?):
            countdown(to: ends, total: exercise.workSeconds ?? 1, tint: color)
        case .work(nil):
            dialFace(progress: 1, tint: color) { bigText(exercise.amountLabel) }
        case .rest(let ends):
            countdown(to: ends, total: exercise.restSeconds, tint: .orange)
        case .done:
            dialFace(progress: 1, tint: .green) {
                Image(systemName: "checkmark").font(.system(size: 80, weight: .bold)).foregroundStyle(.green)
            }
        }
    }

    private func countdown(to end: Date, total: Int, tint: Color) -> some View {
        TimelineView(.periodic(from: end.addingTimeInterval(-Double(total)), by: 1)) { context in
            let left = max(0, end.timeIntervalSince(context.date))
            dialFace(progress: left / Double(max(total, 1)), tint: tint) {
                bigText(Duration.seconds(left.rounded(.up)).formatted(.time(pattern: .minuteSecond)))
                    .contentTransition(.numericText(countsDown: true))
            }
            .animation(.linear(duration: 1), value: left)
        }
    }

    private func dialFace(progress: Double, tint: Color, @ViewBuilder label: () -> some View) -> some View {
        ZStack {
            Circle().stroke(tint.opacity(0.2), lineWidth: 16)
            Circle().trim(from: 0, to: progress)
                .stroke(tint, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
            label()
        }
        .padding(8)
    }

    private func bigText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 58, weight: .semibold, design: .rounded)).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 30)
    }

    private var setDots: some View {
        HStack(spacing: 8) {
            ForEach(1...max(exercise.sets, 1), id: \.self) { i in
                Capsule()
                    .fill(i < set || phase == .done || (i == set && isResting) ? color : i == set ? color.opacity(0.5) : Color(.systemFill))
                    .frame(width: i == set ? 28 : 16, height: 6)
            }
        }
        .animation(.smooth, value: set)
        .accessibilityHidden(true)
    }

    private var isResting: Bool {
        if case .rest = phase { return true }
        return false
    }

    private var caption: String {
        switch phase {
        case .ready: return exercise.notes ?? "Mets-toi en place, puis lance la première série."
        case .work(nil): return "Prends ton temps, puis valide ta série."
        case .work: return exercise.notes ?? "Tiens jusqu'au bout !"
        case .rest: return "Repos. Prochaine : série \(set + 1) sur \(exercise.sets)."
        case .done: return "\(exercise.summary)\nTemps total : \(Duration.seconds(totalSeconds).formatted(.time(pattern: .minuteSecond)))"
        }
    }

    private var mainButton: some View {
        Button(action: advance) {
            Text(buttonTitle).font(.headline).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.extraLarge)
        .tint(isResting ? .orange : phase == .done ? .green : color)
    }

    private var buttonTitle: String {
        switch phase {
        case .ready: return "Commencer"
        case .work: return "Série terminée"
        case .rest: return "Passer le repos"
        case .done: return "OK"
        }
    }

    // MARK: - Déroulé

    private func advance() {
        switch phase {
        case .ready:
            startedAt = .now
            startWork(at: .now)
        case .work:
            finishSet(at: .now)
        case .rest:
            set += 1
            startWork(at: .now)
        case .done:
            dismiss()
        }
    }

    private func startWork(at date: Date) {
        phase = .work(ends: exercise.workSeconds.map { date.addingTimeInterval(Double($0)) })
    }

    private func finishSet(at date: Date) {
        if set >= exercise.sets {
            totalSeconds = startedAt.map { Int(date.timeIntervalSince($0).rounded()) } ?? 0
            phase = .done
            onComplete()
        } else if exercise.restSeconds > 0 {
            phase = .rest(ends: date.addingTimeInterval(Double(exercise.restSeconds)))
        } else {
            set += 1
            startWork(at: date)
        }
    }

    private func restart() {
        set = 1
        startedAt = nil
        phase = .ready
    }

    private func waitForEnd() async {
        let end: Date
        switch phase {
        case .work(let ends?): end = ends
        case .rest(let ends): end = ends
        default: return
        }
        try? await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow)))
        guard !Task.isCancelled else { return }
        advance()
    }
}
