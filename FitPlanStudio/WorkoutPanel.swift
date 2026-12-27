import SwiftUI

/// Dit toujours quoi faire : la série à valider, le temps à tenir ou le repos.
struct WorkoutPanel: View {
    @Environment(DataStore.self) private var store
    let program: WorkoutProgram
    let onFinish: () -> Void

    private var color: Color { program.style.color }

    var body: some View {
        Group {
            if program.completedSets == program.totalSets {
                action("Terminer la séance", tint: .green, perform: onFinish)
            } else if store.workout?.programId == program.id, let stage = store.workoutState?.now {
                running(stage)
            } else {
                action(program.completedSets > 0 ? "Reprendre la séance" : "Commencer la séance", tint: color) {
                    store.startWorkout(program.id)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private func running(_ stage: WorkoutStage) -> some View {
        let tint = stage.kind == .rest ? Color.orange : color
        return VStack(spacing: 14) {
            status(stage.title, stage.detail) {
                if let countdown = stage.countdown { clock(countdown) } else { bigText(stage.amount) }
            }
            if let countdown = stage.countdown { bar(countdown, tint: tint) }
            HStack(spacing: 10) {
                if stage.kind == .rest {
                    Button { store.perform(.addRest) } label: {
                        Text("+15 s").font(.headline).padding(.horizontal, 6)
                    }
                    .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.extraLarge).tint(tint)
                    .accessibilityLabel("Ajouter 15 secondes de repos")
                }
                if let next = stage.action {
                    action(stage.actionTitle, tint: tint) { store.perform(next) }
                }
            }
        }
        .padding(18)
        .glassEffect(.regular, in: .rect(cornerRadius: 34))
    }

    private func status(_ title: String, _ detail: String, @ViewBuilder value: () -> some View) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).lineLimit(2)
                Text(detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer(minLength: 0)
            value()
        }
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
    }

    private func bigText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 38, weight: .semibold, design: .rounded)).monospacedDigit()
            .lineLimit(1).fixedSize()
    }

    private func clock(_ countdown: ClosedRange<Date>) -> some View {
        ticking(countdown) { left in
            bigText(Duration.seconds(left).formatted(.time(pattern: .minuteSecond)))
                .contentTransition(.numericText(countsDown: true))
                .animation(.snappy, value: left)
        }
    }

    private func bar(_ countdown: ClosedRange<Date>, tint: Color) -> some View {
        CountdownBar(countdown: countdown, tint: tint).frame(height: 4).accessibilityHidden(true)
    }

    /// Un rafraîchissement par seconde, calé sur la fin du décompte.
    private func ticking(_ countdown: ClosedRange<Date>, @ViewBuilder content: @escaping (Double) -> some View) -> some View {
        TimelineView(.periodic(from: countdown.lowerBound, by: 1)) { context in
            content(min(max(0, countdown.upperBound.timeIntervalSince(context.date)).rounded(.up), countdown.seconds))
        }
    }

    private func action(_ title: String, tint: Color, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(title).font(.headline).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.extraLarge)
        .tint(tint)
    }
}

private extension ClosedRange<Date> {
    var seconds: Double { upperBound.timeIntervalSince(lowerBound) }
}

/// Se vide en continu. L'animation est confiée une fois pour toutes à Core Animation : elle suit la
/// fréquence de l'écran sans réveiller l'app, alors que `ProgressView(timerInterval:)` avance par à-coups.
private struct CountdownBar: UIViewRepresentable {
    let countdown: ClosedRange<Date>
    let tint: Color

    func makeUIView(context: Context) -> BarView { BarView() }

    func updateUIView(_ view: BarView, context: Context) {
        view.fill.backgroundColor = UIColor(tint).cgColor
        view.countdown = countdown
    }

    final class BarView: UIView {
        let fill = CALayer()
        var countdown: ClosedRange<Date>? {
            didSet { if countdown != oldValue { run() } }
        }

        init() {
            super.init(frame: .zero)
            backgroundColor = .systemFill
            clipsToBounds = true
            layer.addSublayer(fill)
            // iOS retire les animations quand l'app passe en arrière-plan.
            NotificationCenter.default.addObserver(
                self, selector: #selector(restart), name: UIApplication.willEnterForegroundNotification, object: nil)
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) n'est pas utilisé") }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard fill.bounds.size != bounds.size else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            layer.cornerRadius = bounds.height / 2
            fill.cornerRadius = bounds.height / 2
            fill.frame = bounds
            CATransaction.commit()
            restart()
        }

        @objc private func restart() {
            fill.removeAllAnimations()
            run()
        }

        /// La barre pleine glisse vers la gauche, derrière le bord arrondi.
        private func run() {
            guard let countdown, bounds.width > 0 else { return }
            let total = countdown.seconds
            let left = countdown.upperBound.timeIntervalSinceNow
            guard total > 0, left > 0 else {
                fill.removeAllAnimations()
                fill.setAffineTransform(CGAffineTransform(translationX: -bounds.width, y: 0))
                return
            }
            func offset(_ left: TimeInterval) -> CGFloat { -bounds.width * (1 - min(max(left / total, 0), 1)) }
            // « +15 s » : la barre rejoint sa nouvelle place en douceur, puis reprend son rythme.
            let current = fill.animation(forKey: "countdown") == nil ? nil : fill.presentation()?.affineTransform().tx
            let catchUp = current == nil ? 0 : min(0.35, left / 2)
            let animation = CAKeyframeAnimation(keyPath: "transform.translation.x")
            animation.values = [current ?? offset(left), offset(left - catchUp), -bounds.width]
            animation.keyTimes = [0, NSNumber(value: catchUp / left), 1]
            animation.timingFunctions = [CAMediaTimingFunction(name: .easeOut), CAMediaTimingFunction(name: .linear)]
            animation.duration = left
            animation.fillMode = .forwards
            animation.isRemovedOnCompletion = false
            fill.add(animation, forKey: "countdown")
        }
    }
}
