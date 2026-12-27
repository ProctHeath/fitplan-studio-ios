import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct FitPlanActivite: WidgetBundle {
    var body: some Widget { WorkoutLiveActivity() }
}

struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            LockScreenView(stage: context.stage, attributes: context.attributes)
                .padding(16)
                .activityBackgroundTint(.black.opacity(0.6))
                .activitySystemActionForegroundColor(.white)
                .environment(\.colorScheme, .dark)
        } dynamicIsland: { context in
            let stage = context.stage
            let tint = stage.tint(context.attributes.style)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading, priority: 1) {
                    StageTitle(stage: stage).padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    StageValue(stage: stage, size: 32).padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 10) {
                        StageBar(stage: stage, tint: tint)
                        StageButtons(stage: stage, tint: tint)
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                StageIcon(stage: stage, style: context.attributes.style)
            } compactTrailing: {
                if let countdown = stage.countdown {
                    Text(timerInterval: countdown, countsDown: true, showsHours: false)
                        .monospacedDigit().multilineTextAlignment(.trailing)
                        .frame(width: 42).foregroundStyle(tint)
                } else {
                    Text(stage.amount).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.7)
                }
            } minimal: {
                if let countdown = stage.countdown {
                    ProgressView(timerInterval: countdown, countsDown: true) {} currentValueLabel: {
                        StageIcon(stage: stage, style: context.attributes.style).font(.system(size: 9))
                    }
                    .progressViewStyle(.circular).tint(tint)
                } else {
                    StageIcon(stage: stage, style: context.attributes.style)
                }
            }
            .keylineTint(tint)
            .widgetURL(URL(string: "fitplan://seance"))
        }
    }
}

private extension ActivityViewContext<WorkoutActivityAttributes> {
    /// Après la fin du décompte, iOS redessine l'activité sans réveiller l'app (jusqu'à une minute plus tard).
    var stage: WorkoutStage { isStale ? state.next ?? state.now : state.now }
}

private extension WorkoutStage {
    func tint(_ style: ProgramStyle) -> Color {
        switch kind {
        case .rest: return .orange
        case .done: return .green
        case .ready, .work: return style.color
        }
    }
}

private struct LockScreenView: View {
    let stage: WorkoutStage
    let attributes: WorkoutActivityAttributes

    var body: some View {
        let tint = stage.tint(attributes.style)
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                StageTitle(stage: stage)
                Spacer(minLength: 0)
                StageValue(stage: stage, size: 38)
            }
            StageBar(stage: stage, tint: tint)
            StageButtons(stage: stage, tint: tint)
        }
        .widgetURL(URL(string: "fitplan://seance"))
    }
}

private struct StageIcon: View {
    let stage: WorkoutStage
    let style: ProgramStyle

    private var symbol: String {
        switch stage.kind {
        case .rest: return "timer"
        case .done: return "checkmark"
        case .ready, .work: return style.symbol
        }
    }

    var body: some View {
        Image(systemName: symbol).foregroundStyle(stage.tint(style))
    }
}

private struct StageTitle: View {
    let stage: WorkoutStage

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(stage.title).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
            Text(stage.detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
        }
    }
}

private struct StageValue: View {
    let stage: WorkoutStage
    let size: CGFloat

    var body: some View {
        Group {
            if let countdown = stage.countdown {
                Text(timerInterval: countdown, countsDown: true, showsHours: false)
                    .monospacedDigit().multilineTextAlignment(.trailing)
                    .frame(maxWidth: size * 3)
            } else {
                Text(stage.amount)
            }
        }
        .font(.system(size: size, weight: .semibold, design: .rounded))
        .lineLimit(1).minimumScaleFactor(0.6)
    }
}

private struct StageBar: View {
    let stage: WorkoutStage
    let tint: Color

    var body: some View {
        if let countdown = stage.countdown {
            ProgressView(timerInterval: countdown, countsDown: true) {} currentValueLabel: {}
                .tint(tint)
        }
    }
}

private struct StageButtons: View {
    let stage: WorkoutStage
    let tint: Color

    var body: some View {
        if let action = stage.action {
            HStack(spacing: 10) {
                if stage.kind == .rest {
                    Button(intent: WorkoutIntent(.addRest)) {
                        Text("+15 s").font(.subheadline.weight(.semibold)).padding(.vertical, 5).padding(.horizontal, 4)
                    }
                    .tint(tint)
                    .accessibilityLabel("Ajouter 15 secondes de repos")
                }
                Button(intent: WorkoutIntent(action)) {
                    // iOS peut mettre une minute à remplacer un repos fini : ce libellé reste juste à 0:00.
                    Text(stage.kind == .rest ? "Série suivante" : stage.actionTitle).font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 5)
                }
                .buttonStyle(.borderedProminent).tint(tint)
            }
            .buttonBorderShape(.capsule)
        }
    }
}
