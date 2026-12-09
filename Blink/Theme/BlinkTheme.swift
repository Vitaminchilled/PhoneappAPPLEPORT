import SwiftUI

enum BlinkColors {
    // Vibrant Deep Blue Brand Palette (1:1 parity with Android Blink)
    static let brandPrimary = Color(hex: 0x0B5FFF)
    static let brandPrimaryDark = Color(hex: 0x061E63)
    static let brandPrimaryDeep = Color(hex: 0x04123D)
    static let brandPrimaryMid = Color(hex: 0x0D3EC9)
    static let brandPrimaryLight = Color(hex: 0x3D8BFF)
    static let brandPrimaryContainer = Color(hex: 0xD9E8FF)

    static let brandAccent = Color(hex: 0x00D4FF)
    static let brandAccentDark = Color(hex: 0x0086B3)
    static let brandAccentContainer = Color(hex: 0xD6F6FF)
    static let brandPulse = Color(hex: 0xFF5A36)

    // Surfaces & Neutrals
    static let surfaceBg = Color(hex: 0xEAF1FF)
    static let cardBg = Color.white
    static let cardStroke = Color(hex: 0xC9DBFF)
    static let inputBg = Color(hex: 0xF3F7FF)
    static let textPrimary = Color(hex: 0x081433)
    static let textSecondary = Color(hex: 0x445880)
    static let textOnBrandMuted = Color(hex: 0xB8D4FF)

    static let errorRed = Color(hex: 0xD93025)
    static let errorContainer = Color(hex: 0xFDECEC)
    static let successGreen = Color(hex: 0x0D9488)
    static let successContainer = Color(hex: 0xE6F7F5)

    static var headerGradient: LinearGradient {
        LinearGradient(
            colors: [brandPrimaryDeep, brandPrimaryDark, brandPrimaryMid],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var heroBannerGradient: LinearGradient {
        LinearGradient(
            colors: [brandPrimaryDark, brandPrimaryMid, brandPrimary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

// MARK: - Reusable Blink Modifiers & Components

struct BlinkCardModifier: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(BlinkColors.cardBg)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(BlinkColors.cardStroke, lineWidth: 1)
            )
            .shadow(color: BlinkColors.brandPrimaryDeep.opacity(0.06), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func blinkCard(padding: CGFloat = 16) -> some View {
        modifier(BlinkCardModifier(padding: padding))
    }

    func blinkInputField() -> some View {
        self
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(BlinkColors.inputBg)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(BlinkColors.cardStroke, lineWidth: 1)
            )
            .foregroundStyle(BlinkColors.textPrimary)
    }
}

struct BlinkPrimaryButtonStyle: ButtonStyle {
    var backgroundColor: Color = BlinkColors.brandPrimary

    func makeBody(configuration: Configuration) -> Body {
        Body(configuration: configuration, backgroundColor: backgroundColor)
    }

    struct Body: View {
        let configuration: Configuration
        let backgroundColor: Color
        @Environment(\.isEnabled) private var isEnabled

        init(configuration: Configuration, backgroundColor: Color) {
            self.configuration = configuration
            self.backgroundColor = backgroundColor
        }

        var body: some View {
            configuration.label
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(backgroundColor.opacity(configuration.isPressed && isEnabled ? 0.85 : 1.0))
                )
                .opacity(isEnabled ? 1.0 : 0.45)
                .scaleEffect(configuration.isPressed && isEnabled ? 0.985 : 1.0)
                .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
        }
    }
}

struct BlinkSecondaryButtonStyle: ButtonStyle {
    var tint: Color = BlinkColors.brandPrimary
    var expands: Bool = false

    func makeBody(configuration: Configuration) -> Body {
        Body(configuration: configuration, tint: tint, expands: expands)
    }

    struct Body: View {
        let configuration: Configuration
        let tint: Color
        let expands: Bool
        @Environment(\.isEnabled) private var isEnabled

        init(configuration: Configuration, tint: Color, expands: Bool) {
            self.configuration = configuration
            self.tint = tint
            self.expands = expands
        }

        var body: some View {
            configuration.label
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(maxWidth: expands ? .infinity : nil)
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(tint.opacity(configuration.isPressed && isEnabled ? 0.16 : 0.10))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(tint.opacity(0.28), lineWidth: 1)
                )
                .opacity(isEnabled ? 1.0 : 0.45)
        }
    }
}

struct BlinkDashboardHeader: View {
    let title: String
    let subtitle: String
    let onLogout: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            BlinkLogoMark(size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(BlinkColors.textOnBrandMuted)
            }
            Spacer()
            Button("Logout", action: onLogout)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.18))
                .clipShape(Capsule())
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(BlinkColors.headerGradient)
    }
}

struct BlinkHeroBanner: View {
    let kind: BlinkHeroKind
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            BlinkHeroArtwork(kind: kind, size: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(BlinkColors.textOnBrandMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(BlinkColors.heroBannerGradient)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: BlinkColors.brandPrimaryDark.opacity(0.22), radius: 12, x: 0, y: 6)
    }
}
