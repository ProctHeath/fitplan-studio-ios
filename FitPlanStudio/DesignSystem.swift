import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

struct DesignSystem {
    // MARK: - Colors
    static let background = Color(hex: "050510")
    static let surface = Color(hex: "0D0D1F")
    static let cardBg = Color(hex: "0F1028")
    static let neonBlue = Color(hex: "00B4FF")
    static let neonPurple = Color(hex: "8B5CF6")
    static let neonCyan = Color(hex: "00FFD4")
    static let neonPink = Color(hex: "FF2D9B")
    static let textPrimary = Color(hex: "EEEEFF")
    static let textSecondary = Color(hex: "8888AA")
    static let divider = Color(hex: "1A1A3A")

    static let accentOrange = Color(hex: "FFB800")
    static let accentGreen = Color(hex: "00C9A7")

    // MARK: - Category Gradients
    static func categoryGradient(for category: ProgramCategory) -> [Color] {
        switch category {
        case .beginner: return [Color(hex: "00C9A7"), Color(hex: "00B4FF")]
        case .weightLoss: return [Color(hex: "FF6B35"), Color(hex: "FFB800")]
        case .muscleGain: return [Color(hex: "8B5CF6"), Color(hex: "EC4899")]
        case .cardio: return [Color(hex: "FF2D9B"), Color(hex: "FF6B35")]
        case .fullBody: return [Color(hex: "00B4FF"), Color(hex: "8B5CF6")]
        case .custom: return [Color(hex: "667EEA"), Color(hex: "764BA2")]
        }
    }

    // MARK: - Liquid Glass
    static var liquidGlassBackground: some View {
        ZStack {
            background
                .ignoresSafeArea()
            AnimatedOrbs()
        }
    }

    struct AnimatedOrbs: View {
        @State private var phase: CGFloat = 0
        private let timer = Timer.publish(every: 0.066, on: .main, in: .common).autoconnect()

        let orbs: [(color: Color, x: CGFloat, y: CGFloat, speed: CGFloat)] = [
            (neonBlue.opacity(0.15), 0.2, 0.15, 0.3),
            (neonPurple.opacity(0.1), 0.85, 0.25, 0.4),
            (neonCyan.opacity(0.08), 0.5, 0.8, 0.35),
        ]

        var body: some View {
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                ZStack {
                    ForEach(0..<orbs.count, id: \.self) { i in
                        let orb = orbs[i]
                        Circle()
                            .fill(orb.color)
                            .frame(width: 240, height: 240)
                            .blur(radius: 70)
                            .position(
                                x: w * orb.x + sin(phase * orb.speed + CGFloat(i) * 2) * 35,
                                y: h * orb.y + cos(phase * orb.speed * 0.8 + CGFloat(i) * 3) * 35
                            )
                    }
                }
                .drawingGroup()
            }
            .onReceive(timer) { _ in
                phase += 0.05
                if phase > .pi * 4 { phase = 0 }
            }
        }
    }

    // MARK: - Glass Card Modifier
    struct GlassModifier: ViewModifier {
        func body(content: Content) -> some View {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(.linearGradient(
                            colors: [.white.opacity(0.2), .white.opacity(0.05)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ), lineWidth: 0.5)
                )
                .compositingGroup()
                .shadow(color: .black.opacity(0.3), radius: 16, x: 0, y: 8)
                .shadow(color: neonBlue.opacity(0.06), radius: 30, x: 0, y: -5)
        }
    }

    static func glassCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .modifier(GlassModifier())
    }

    // MARK: - Neon Gradient
    static let primaryGradient = LinearGradient(
        colors: [neonBlue, neonPurple],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Typography
    static let largeTitle = Font.system(.largeTitle, design: .rounded).weight(.black)
    static let title = Font.system(.title2, design: .rounded).weight(.bold)
    static let headline = Font.system(.headline, design: .rounded).weight(.semibold)
    static let body = Font.system(.body, design: .rounded)
    static let caption = Font.system(.caption, design: .rounded)

    // MARK: - Neon Button
    struct NeonButton: View {
        let title: String
        let action: () -> Void

        var body: some View {
            Button(action: action) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(neonBlue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        .ultraThinMaterial,
                        in: RoundedRectangle(cornerRadius: 16)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(neonBlue.opacity(0.4), lineWidth: 1)
                    )
            }
        }
    }

    // MARK: - Glass Button
    struct GlassButton: View {
        let title: String
        let systemImage: String?
        let action: () -> Void

        init(title: String, systemImage: String? = nil, action: @escaping () -> Void) {
            self.title = title
            self.systemImage = systemImage
            self.action = action
        }

        var body: some View {
            Button(action: action) {
                HStack(spacing: 8) {
                    if let systemImage = systemImage {
                        Image(systemName: systemImage)
                            .font(.caption)
                    }
                    Text(title)
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(
                    .ultraThinMaterial,
                    in: RoundedRectangle(cornerRadius: 14)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(.white.opacity(0.15), lineWidth: 0.5)
                )
            }
        }
    }

    // MARK: - Stat Display
    struct StatView: View {
        let value: String
        let label: String
        let icon: String
        var color: Color = neonBlue

        var body: some View {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(textPrimary)
                Text(label)
                    .font(.caption2)
                    .foregroundColor(textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                .ultraThinMaterial.opacity(0.4),
                in: RoundedRectangle(cornerRadius: 16)
            )
        }
    }

    // MARK: - Tag Chip
    struct Chip: View {
        let label: String
        var icon: String? = nil
        var color: Color = neonBlue

        var body: some View {
            HStack(spacing: 4) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.caption2)
                }
                Text(label)
                    .font(.caption2)
                    .fontWeight(.medium)
            }
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                .ultraThinMaterial.opacity(0.5),
                in: RoundedRectangle(cornerRadius: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(color.opacity(0.3), lineWidth: 0.5)
            )
        }
    }
}
