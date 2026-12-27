import SwiftUI

extension Color {
    static let calories = Color.pink
    static let protein = Color.cyan
    static let carbs = Color.yellow
    static let fat = Color.purple
    static let workouts = Color.green
    static let burned = Color.orange
}

extension ProgramCategory {
    var symbol: String {
        switch self {
        case .beginner: return "figure.walk"
        case .weightLoss: return "flame.fill"
        case .muscleGain: return "dumbbell.fill"
        case .cardio: return "figure.run"
        case .fullBody: return "figure.strengthtraining.functional"
        case .custom: return "slider.horizontal.3"
        }
    }

    var color: Color {
        switch self {
        case .beginner: return .green
        case .weightLoss: return .orange
        case .muscleGain: return .indigo
        case .cardio: return .pink
        case .fullBody: return .blue
        case .custom: return .gray
        }
    }
}

extension MealType {
    var color: Color {
        switch self {
        case .breakfast: return .orange
        case .lunch: return .yellow
        case .dinner: return .indigo
        case .snack: return .green
        }
    }
}

enum Format {
    static func whole(_ value: Double) -> String { Int(value.rounded()).formatted() }

    static func duration(_ minutes: Int) -> String {
        guard minutes >= 60 else { return "\(minutes) min" }
        let rest = minutes % 60
        return rest == 0 ? "\(minutes / 60) h" : "\(minutes / 60) h \(rest < 10 ? "0" : "")\(rest)"
    }

    static func count(_ n: Int, _ word: String) -> String { "\(n.formatted()) \(word)\(n > 1 ? "s" : "")" }
}

/// Carte unie, comme dans Santé et Forme.
struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 26))
    }
}

struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: .rect(cornerRadius: size * 0.27))
            .accessibilityHidden(true)
    }
}

struct Ring: View {
    let progress: Double
    let color: Color
    var lineWidth: CGFloat = 14

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.22), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(color.gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
        .animation(.smooth(duration: 0.6), value: progress)
        .accessibilityHidden(true)
    }
}

struct Metric: View {
    let label: String
    let value: String
    var unit = ""
    var color: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            Text("\(Text(value).font(.system(.title2, design: .rounded, weight: .semibold)))\(Text(unit.isEmpty ? "" : " \(unit)").font(.system(.subheadline, design: .rounded, weight: .medium)))")
                .foregroundStyle(color)
                .contentTransition(.numericText())
        }
        .accessibilityElement(children: .combine)
    }
}

struct MacroBar: View {
    let label: String
    let value: Double
    let target: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            ProgressView(value: min(value, max(target, 1)), total: max(target, 1)).tint(color)
            Text("\(Format.whole(value)) / \(Format.whole(target)) g")
                .font(.caption.weight(.semibold)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct SessionRow: View {
    let session: WorkoutSession

    private var category: ProgramCategory {
        ProgramLibrary.all.first { $0.id == session.programId }?.category ?? .custom
    }

    var body: some View {
        HStack(spacing: 12) {
            IconTile(symbol: category.symbol, color: category.color, size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.programName).font(.body.weight(.medium))
                Text(session.date, format: .dateTime.weekday().day().month().hour().minute())
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(session.caloriesBurned) kcal").font(.body.weight(.semibold)).foregroundStyle(Color.burned)
                Text(Format.duration(session.durationMinutes)).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Champ numérique qui accepte la virgule et se met à jour pendant la saisie.
struct NumberField: View {
    let title: String
    let unit: String
    @Binding var value: Double?
    let range: ClosedRange<Double>
    var decimals = false

    @State private var text = ""
    @State private var selection: TextSelection?
    @FocusState private var isFocused: Bool

    private var isInvalid: Bool { !text.isEmpty && !(value.map(range.contains) ?? false) }

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 6) {
                TextField("0", text: $text, selection: $selection)
                    .focused($isFocused)
                    .keyboardType(decimals ? .decimalPad : .numberPad)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(isInvalid ? Color.red : .primary)
                Text(unit).foregroundStyle(.secondary)
            }
        }
        .onAppear {
            if text.isEmpty, let value {
                text = value.formatted(.number.grouping(.never).precision(.fractionLength(0...(decimals ? 1 : 0))))
            }
        }
        // Toucher le champ sélectionne la valeur : on tape directement la nouvelle.
        .onChange(of: isFocused) { _, focused in
            guard focused, !text.isEmpty else { return }
            Task { selection = TextSelection(range: text.startIndex..<text.endIndex) }
        }
        .onChange(of: text) { value = Double(text.replacingOccurrences(of: ",", with: ".")) }
    }
}

extension View {
    func groupedBackground() -> some View {
        background(Color(.systemGroupedBackground))
    }

    /// Le pavé numérique n'a pas de touche retour.
    func keyboardDoneButton() -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("OK") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
    }
}
