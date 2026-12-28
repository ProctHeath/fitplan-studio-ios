import SwiftUI

/// Animation d'ouverture : le coureur du logo se dessine, puis l'app apparaît derrière lui.
struct LaunchView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onEnd: () -> Void
    @State private var isShown = false
    @State private var drawn = 0.0
    @State private var isLeaving = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea().opacity(isLeaving ? 0 : 1)
            ZStack {
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 0.22, green: 0.8, blue: 0.98), Color(red: 0.04, green: 0.36, blue: 1)],
                                         startPoint: .top, endPoint: .bottom))
                runner
            }
            .frame(width: 144, height: 144)
            .compositingGroup()
            .scaleEffect(isLeaving ? 5 : isShown ? 1 : 0.6)
            .opacity(isLeaving || !isShown ? 0 : 1)
        }
        .accessibilityHidden(true)
        .task {
            if reduceMotion {
                isShown = true
                drawn = 1
                try? await Task.sleep(for: .seconds(0.4))
            } else {
                withAnimation(.bouncy(duration: 0.45)) { isShown = true }
                withAnimation(.easeInOut(duration: 0.65).delay(0.15)) { drawn = 1 }
                try? await Task.sleep(for: .seconds(0.95))
            }
            withAnimation(.easeIn(duration: 0.35)) { isLeaving = true } completion: { onEnd() }
        }
    }

    private var runner: some View {
        ZStack {
            limb([(468, 572), (402, 734), (232, 778)], 98, 0.6)
            limb([(574, 384), (672, 496), (800, 450)], 88, 0.6)
            limb([(560, 376), (468, 566)], 130)
            limb([(468, 572), (630, 650), (590, 822)], 98)
            limb([(556, 356), (396, 392), (336, 520)], 88)
            Circle().fill(.white).frame(width: 156 * scale, height: 156 * scale)
                .position(x: 650 * scale, y: 226 * scale)
                .scaleEffect(drawn, anchor: UnitPoint(x: 650.0 / 1024, y: 226.0 / 1024))
        }
        .frame(width: 144, height: 144)
    }

    /// Le logo est dessiné sur une grille de 1024.
    private let scale = 144.0 / 1024

    private func limb(_ points: [(Double, Double)], _ width: Double, _ opacity: Double = 1) -> some View {
        Path { path in
            path.addLines(points.map { CGPoint(x: $0.0 * scale, y: $0.1 * scale) })
        }
        .trim(from: 0, to: drawn)
        .stroke(.white.opacity(opacity), style: StrokeStyle(lineWidth: width * scale, lineCap: .round, lineJoin: .round))
        .opacity(drawn > 0 ? 1 : 0)
    }
}
