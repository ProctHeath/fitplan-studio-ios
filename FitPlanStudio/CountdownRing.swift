import SwiftUI

/// Se vide en continu. L'animation est confiée une fois pour toutes à Core Animation : elle suit la
/// fréquence de l'écran sans réveiller l'app, alors que `ProgressView(timerInterval:)` avance par à-coups.
/// Si le décompte n'a pas commencé, l'anneau se remplit d'abord jusqu'à son départ.
struct CountdownRing: UIViewRepresentable {
    let countdown: ClosedRange<Date>
    let tint: Color
    let lineWidth: CGFloat

    func makeUIView(context: Context) -> RingView { RingView() }

    func updateUIView(_ view: RingView, context: Context) {
        view.ring.strokeColor = UIColor(tint).cgColor
        view.ring.lineWidth = lineWidth
        view.countdown = countdown
    }

    final class RingView: UIView {
        let ring = CAShapeLayer()
        var countdown: ClosedRange<Date>? {
            didSet { if countdown != oldValue { run() } }
        }

        init() {
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            ring.fillColor = nil
            ring.lineCap = .round
            layer.addSublayer(ring)
            // iOS retire les animations quand l'app passe en arrière-plan.
            NotificationCenter.default.addObserver(
                self, selector: #selector(restart), name: UIApplication.willEnterForegroundNotification, object: nil)
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) n'est pas utilisé") }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard ring.frame != bounds else { return }
            ring.frame = bounds
            ring.path = UIBezierPath(
                arcCenter: CGPoint(x: bounds.midX, y: bounds.midY),
                radius: (min(bounds.width, bounds.height) - ring.lineWidth) / 2,
                startAngle: -.pi / 2, endAngle: 1.5 * .pi, clockwise: true).cgPath
            restart()
        }

        @objc private func restart() {
            ring.removeAllAnimations()
            run()
        }

        private func run() {
            guard let countdown, bounds.width > 0 else { return }
            let total = countdown.upperBound.timeIntervalSince(countdown.lowerBound)
            let left = countdown.upperBound.timeIntervalSinceNow
            guard total > 0, left > 0 else {
                ring.removeAllAnimations()
                ring.isHidden = true
                return
            }
            ring.isHidden = false
            let position: (TimeInterval) -> Double = { min(max($0 / total, 0), 1) }
            let current = ring.animation(forKey: "countdown") == nil ? nil : ring.presentation().map { Double($0.strokeEnd) }
            let lead = left - total
            // Après « +15 s », l'anneau rejoint sa nouvelle place en douceur, puis reprend son rythme.
            let first = lead > 0 ? lead : current == nil ? 0 : min(0.35, left / 2)
            let animation = CAKeyframeAnimation(keyPath: "strokeEnd")
            animation.values = [current ?? (lead > 0 ? 0 : position(left)), position(left - first), 0]
            animation.keyTimes = [0, NSNumber(value: first / left), 1]
            animation.timingFunctions = [CAMediaTimingFunction(name: .easeOut), CAMediaTimingFunction(name: .linear)]
            animation.duration = left
            animation.fillMode = .forwards
            animation.isRemovedOnCompletion = false
            ring.add(animation, forKey: "countdown")
        }
    }
}
