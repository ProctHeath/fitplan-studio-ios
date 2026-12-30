import SwiftUI

/// Règle en direct ce qui est fait : répétitions et poids.
struct SetAdjuster: View {
    let unit: Exercise.Unit
    let tint: Color
    /// Une durée se mesure avec le chrono : elle n'est réglable qu'après la série.
    var showsAmount = true
    let log: SetLog
    let onChange: (SetLog) -> Void

    @State private var typed = ""
    @State private var isTypingAmount = false
    @State private var isTypingWeight = false

    var body: some View {
        HStack(spacing: 10) {
            if showsAmount {
                let step = unit == .seconds ? 5 : 1
                card(unit.label, "\(log.reps)", minus: { set(reps: log.reps - step) }, plus: { set(reps: log.reps + step) }) {
                    typed = "\(log.reps)"
                    isTypingAmount = true
                }
            }
            card("Poids", log.weightLabel ?? "Sans", minus: { set(weight: (log.weight ?? 0) - SetLog.weightStep) },
                 plus: { set(weight: (log.weight ?? 0) + SetLog.weightStep) }) {
                typed = log.weight?.formatted(.number.grouping(.never)) ?? ""
                isTypingWeight = true
            }
        }
        .sensoryFeedback(.selection, trigger: log)
        .alert(unit.label, isPresented: $isTypingAmount) {
            TextField("10", text: $typed).keyboardType(.numberPad)
            Button("Annuler", role: .cancel) {}
            Button("OK") { if let value = Int(typed) { set(reps: value) } }
        }
        .alert("Poids en kg", isPresented: $isTypingWeight) {
            TextField("60", text: $typed).keyboardType(.decimalPad)
            Button("Annuler", role: .cancel) {}
            Button("OK") { set(weight: Double(typed.replacingOccurrences(of: ",", with: ".")) ?? 0) }
        }
    }

    private func set(reps: Int) {
        onChange(SetLog(reps: min(max(reps, 0), 999), weight: log.weight))
    }

    private func set(weight: Double) {
        onChange(SetLog(reps: log.reps, weight: weight > 0 ? min(weight, 999) : nil))
    }

    private func card(_ title: String, _ value: String, minus: @escaping () -> Void, plus: @escaping () -> Void,
                      type: @escaping () -> Void) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 0) {
                button("minus", "Moins, \(title)", action: minus)
                Button(action: type) {
                    Text(value).font(.system(.title3, design: .rounded, weight: .semibold)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
                        .frame(maxWidth: .infinity, minHeight: 40).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(title) : \(value)").accessibilityHint("Touche pour saisir une valeur")
                button("plus", "Plus, \(title)", action: plus)
            }
        }
        .padding(.vertical, 8).padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 20))
        .animation(.snappy, value: value)
    }

    private func button(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.headline).foregroundStyle(tint)
                .frame(width: 42, height: 40).contentShape(.rect)
        }
        .buttonStyle(.plain).buttonRepeatBehavior(.enabled)
        .accessibilityLabel(label)
    }
}
