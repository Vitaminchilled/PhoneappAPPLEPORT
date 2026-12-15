import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum BlinkColors {
    // Balanced Light Orange & Light Grey Brand Palette (1:1 parity with Android Blink)
    static let brandPrimary = Color(hex: 0xB85A1F)
    static let brandPrimaryDark = Color(hex: 0x9A4714)
    static let brandPrimaryDeep = Color(hex: 0x545B66)
    static let brandPrimaryMid = Color(hex: 0xD47438)
    static let brandPrimaryLight = Color(hex: 0xF6B685)
    static let brandPrimaryContainer = Color(hex: 0xFCE9DA)

    static let brandAccent = Color(hex: 0xF5A66D)
    static let brandAccentDark = Color(hex: 0x5A626E)
    static let brandAccentContainer = Color(hex: 0xECEFF3)
    static let brandPulse = Color(hex: 0xD86B27)

    // Light Grey Surfaces & Balanced Slate Neutrals
    static let surfaceBg = Color(hex: 0xEFF1F4)
    static let cardBg = Color.white.opacity(0.96)
    static let cardStroke = Color(hex: 0xDDE1E8)
    static let inputBg = Color(hex: 0xF5F6F8)
    static let textPrimary = Color(hex: 0x2B2F38)
    static let textSecondary = Color(hex: 0x69707D)
    static let textOnBrandMuted = Color(hex: 0xFFF8F2)

    static let errorRed = Color(hex: 0xD14338)
    static let errorContainer = Color(hex: 0xFDEEEC)
    static let successGreen = Color(hex: 0x2A9D7C)
    static let successContainer = Color(hex: 0xE9F7F2)

    static var headerGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x9B4714), Color(hex: 0xAD511A), Color(hex: 0xB5581E)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var heroBannerGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x9B4714), Color(hex: 0xAD511A), Color(hex: 0xB5581E)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

enum BlinkHaptics {
    static func impact(_ style: ImpactKind) {
        #if os(iOS)
        let generator: UIImpactFeedbackGenerator
        switch style {
        case .light: generator = UIImpactFeedbackGenerator(style: .light)
        case .medium: generator = UIImpactFeedbackGenerator(style: .medium)
        }
        generator.impactOccurred()
        #endif
    }

    enum ImpactKind {
        case light
        case medium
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

// MARK: - Reusable Blink Modifiers & Motion Effects

struct BlinkCardModifier: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(BlinkColors.cardBg)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(BlinkColors.cardStroke, lineWidth: 1.2)
            )
            .shadow(color: Color(hex: 0x2B2F38).opacity(0.07), radius: 10, x: 0, y: 4)
    }
}

struct BlinkEntranceModifier: ViewModifier {
    let delay: Double
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible ? 0 : 16)
            .scaleEffect(isVisible ? 1.0 : 0.98)
            .onAppear {
                withAnimation(.spring(response: 0.44, dampingFraction: 0.80).delay(delay)) {
                    isVisible = true
                }
            }
    }
}

struct BlinkShakeEffect: GeometryEffect {
    var travelDistance: CGFloat = 8
    var shakesPerUnit: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let translation = travelDistance * sin(animatableData * .pi * shakesPerUnit)
        return ProjectionTransform(CGAffineTransform(translationX: translation, y: 0))
    }
}

extension View {
    func blinkCard(padding: CGFloat = 16) -> some View {
        modifier(BlinkCardModifier(padding: padding))
    }

    func blinkEntrance(delay: Double = 0) -> some View {
        modifier(BlinkEntranceModifier(delay: delay))
    }

    func blinkShake(trigger: Int) -> some View {
        modifier(BlinkShakeEffect(animatableData: CGFloat(trigger)))
    }

    func blinkInputField() -> some View {
        self
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(BlinkColors.inputBg)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(BlinkColors.cardStroke, lineWidth: 1.2)
            )
            .foregroundStyle(BlinkColors.textPrimary)
    }
}

// MARK: - Animated Blink Button Styles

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
            let pressed = configuration.isPressed && isEnabled
            configuration.label
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .padding(.horizontal, 16)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [backgroundColor, backgroundColor.opacity(0.88)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(pressed ? 0.18 : 0.0))
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(BlinkColors.brandAccent.opacity(pressed ? 0.85 : 0.35), lineWidth: 1.2)
                )
                .shadow(
                    color: backgroundColor.opacity(isEnabled ? (pressed ? 0.18 : 0.36) : 0),
                    radius: pressed ? 4 : 10,
                    x: 0,
                    y: pressed ? 2 : 5
                )
                .opacity(isEnabled ? 1.0 : 0.45)
                .scaleEffect(pressed ? 0.94 : 1.0)
                .animation(.spring(response: 0.26, dampingFraction: 0.56), value: configuration.isPressed)
                .onChange(of: configuration.isPressed) { _, isNowPressed in
                    if isNowPressed && isEnabled {
                        BlinkHaptics.impact(.medium)
                    }
                }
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
            let pressed = configuration.isPressed && isEnabled
            configuration.label
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(maxWidth: expands ? .infinity : nil)
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(tint.opacity(pressed ? 0.22 : 0.11))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(tint.opacity(pressed ? 0.55 : 0.32), lineWidth: 1.2)
                )
                .opacity(isEnabled ? 1.0 : 0.45)
                .scaleEffect(pressed ? 0.94 : 1.0)
                .animation(.spring(response: 0.25, dampingFraction: 0.58), value: configuration.isPressed)
                .onChange(of: configuration.isPressed) { _, isNowPressed in
                    if isNowPressed && isEnabled {
                        BlinkHaptics.impact(.light)
                    }
                }
        }
    }
}

struct BlinkPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color.white.opacity(configuration.isPressed ? 0.30 : 0.18))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(BlinkColors.brandAccent.opacity(configuration.isPressed ? 0.85 : 0.40), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.93 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.58), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isNowPressed in
                if isNowPressed {
                    BlinkHaptics.impact(.light)
                }
            }
    }
}

// MARK: - Branded Header & Hero Banner with Embedded Artwork

struct BlinkDashboardHeader: View {
    let title: String
    let subtitle: String
    let onLogout: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            BlinkLogoMark(size: 42, animated: true)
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
                .buttonStyle(BlinkPillButtonStyle())
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background {
            ZStack {
                BlinkColors.headerGradient
                GeometryReader { geo in
                    ZStack {
                        Path { path in
                            let w = geo.size.width
                            let h = geo.size.height
                            path.move(to: CGPoint(x: w * 0.52, y: 0))
                            path.addLine(to: CGPoint(x: w * 0.72, y: 0))
                            path.addLine(to: CGPoint(x: w * 0.60, y: h))
                            path.addLine(to: CGPoint(x: w * 0.40, y: h))
                            path.closeSubpath()
                        }
                        .fill(Color(hex: 0xFFF5EC).opacity(0.16))

                        Path { path in
                            let w = geo.size.width
                            let h = geo.size.height
                            path.move(to: CGPoint(x: w * 0.32, y: h))
                            path.addCurve(
                                to: CGPoint(x: w, y: h * 0.24),
                                control1: CGPoint(x: w * 0.54, y: h * 0.45),
                                control2: CGPoint(x: w * 0.78, y: h * 0.85)
                            )
                            path.addLine(to: CGPoint(x: w, y: h))
                            path.closeSubpath()
                        }
                        .fill(Color(hex: 0xFCE1CA).opacity(0.28))

                        Circle()
                            .stroke(Color(hex: 0xFFF4EB).opacity(0.46), lineWidth: 1.8)
                            .frame(width: 64, height: 64)
                            .position(x: geo.size.width - 36, y: 20)

                        Circle()
                            .stroke(Color.white.opacity(0.24), lineWidth: 1.4)
                            .frame(width: 112, height: 112)
                            .position(x: geo.size.width - 36, y: 20)
                    }
                }
            }
            .clipped()
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(BlinkColors.brandAccent.opacity(0.55))
                .frame(height: 1.5)
        }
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
        .background {
            ZStack {
                BlinkColors.heroBannerGradient

                GeometryReader { geo in
                    ZStack {
                        Path { path in
                            let w = geo.size.width
                            let h = geo.size.height
                            path.move(to: CGPoint(x: w * 0.58, y: 0))
                            path.addLine(to: CGPoint(x: w * 0.78, y: 0))
                            path.addLine(to: CGPoint(x: w * 0.65, y: h))
                            path.addLine(to: CGPoint(x: w * 0.45, y: h))
                            path.closeSubpath()
                        }
                        .fill(Color(hex: 0xFFF5EC).opacity(0.14))

                        Path { path in
                            let w = geo.size.width
                            let h = geo.size.height
                            path.move(to: CGPoint(x: w * 0.30, y: h))
                            path.addCurve(
                                to: CGPoint(x: w, y: h * 0.40),
                                control1: CGPoint(x: w * 0.52, y: h * 0.60),
                                control2: CGPoint(x: w * 0.74, y: h * 0.90)
                            )
                            path.addLine(to: CGPoint(x: w, y: h))
                            path.closeSubpath()
                        }
                        .fill(Color(hex: 0xFFE5CE).opacity(0.22))

                        Circle()
                            .stroke(Color(hex: 0xFFF2E6).opacity(0.36), lineWidth: 1.8)
                            .frame(width: 66, height: 66)
                            .position(x: geo.size.width - 36, y: 32)

                        Circle()
                            .stroke(Color.white.opacity(0.22), lineWidth: 1.4)
                            .frame(width: 116, height: 116)
                            .position(x: geo.size.width - 36, y: 32)

                        BlinkSparkle(size: 13, color: .white, opacity: 0.85)
                            .position(x: geo.size.width - 66, y: 22)
                    }
                }
            }
            .clipped()
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color(hex: 0xF9D7BA).opacity(0.75), lineWidth: 1.2)
        )
        .shadow(color: BlinkColors.brandPrimaryDark.opacity(0.18), radius: 12, x: 0, y: 5)
    }
}
