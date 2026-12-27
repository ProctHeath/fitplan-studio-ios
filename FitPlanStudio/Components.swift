import SwiftUI

// MARK: - Mini Chip (comme Flutter MiniChip)
struct MiniChip: View {
    let label: String
    var icon: String?

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10))
                    .foregroundColor(DesignSystem.neonBlue)
            }
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(DesignSystem.textPrimary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(DesignSystem.surface, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(DesignSystem.divider, lineWidth: 0.5))
    }
}

// MARK: - Info Chip (comme Flutter _InfoChip / ChipGradient)
struct InfoChip: View {
    let icon: String
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundColor(DesignSystem.neonBlue)
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(DesignSystem.textPrimary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial.opacity(0.6), in: RoundedRectangle(cornerRadius: 6))
    }
}

// MARK: - Header Chip (comme Flutter _HeaderChip)
struct HeaderChip: View {
    let icon: String
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.7))
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial.opacity(0.3), in: RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Gradient Card (comme Flutter CardGradient)
struct GradientCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(LinearGradient(
                        colors: [DesignSystem.cardBg, Color(hex: "0A0A20")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .shadow(color: .black.opacity(0.3), radius: 16, x: 0, y: 6)
            )
    }
}

// MARK: - Neon Progress Bar (comme Flutter NeonProgressBar)
struct NeonProgressBar: View {
    let progress: Double
    var height: CGFloat = 8
    var gradientColors: [Color] = [DesignSystem.neonBlue, DesignSystem.neonPurple]

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(DesignSystem.divider)
                    .frame(height: height)
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(LinearGradient(colors: gradientColors, startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(0, geo.size.width * CGFloat(progress)), height: height)
                    .shadow(color: DesignSystem.neonBlue.opacity(0.3), radius: 4, x: 0, y: 0)
            }
        }
        .frame(height: height)
    }
}

// MARK: - Screen Header (comme Flutter ScreenHeader)
struct ScreenHeader: View {
    let title: String
    let subtitle: String
    let icon: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(DesignSystem.neonBlue)
                .frame(width: 40, height: 40)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.title)
                    .foregroundColor(DesignSystem.textPrimary)
                Text(subtitle)
                    .font(DesignSystem.caption)
                    .foregroundColor(DesignSystem.textSecondary)
            }
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }
}
