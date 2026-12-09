import SwiftUI

/// Custom SwiftUI vector logo mark matching Blink's vibrant deep-blue lightning beacon.
struct BlinkLogoMark: View {
    var size: CGFloat = 76

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [BlinkColors.brandPrimaryDeep, BlinkColors.brandPrimaryMid, BlinkColors.brandPrimary],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                        .stroke(BlinkColors.brandAccent.opacity(0.75), lineWidth: max(1.5, size * 0.025))
                )

            Circle()
                .stroke(BlinkColors.brandAccent.opacity(0.55), style: StrokeStyle(lineWidth: max(1.5, size * 0.026), dash: [size * 0.1, size * 0.06]))
                .frame(width: size * 0.72, height: size * 0.72)

            Circle()
                .stroke(BlinkColors.brandPrimaryLight.opacity(0.85), lineWidth: max(1.5, size * 0.025))
                .frame(width: size * 0.50, height: size * 0.50)

            Image(systemName: "bolt.fill")
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white, BlinkColors.brandAccent],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
        .frame(width: size, height: size)
        .shadow(color: BlinkColors.brandAccent.opacity(0.28), radius: 10, x: 0, y: 4)
    }
}

/// Layered deep-blue wave background for Login & Register screens.
struct BlinkAuthWaveBackground: View {
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                BlinkColors.surfaceBg.ignoresSafeArea()

                LinearGradient(
                    colors: [BlinkColors.brandPrimaryDeep, BlinkColors.brandPrimaryDark, BlinkColors.brandPrimaryMid],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: max(300, geo.size.height * 0.42))
                .clipShape(BottomWaveShape())
                .ignoresSafeArea(edges: .top)

                Circle()
                    .fill(BlinkColors.brandAccent.opacity(0.20))
                    .frame(width: 240, height: 240)
                    .blur(radius: 40)
                    .offset(x: geo.size.width * 0.32, y: -60)

                Circle()
                    .fill(BlinkColors.brandPrimaryLight.opacity(0.22))
                    .frame(width: 200, height: 200)
                    .blur(radius: 36)
                    .offset(x: -geo.size.width * 0.35, y: 60)
            }
        }
    }
}

struct BottomWaveShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        path.addLine(to: CGPoint(x: rect.width, y: rect.height * 0.80))
        path.addCurve(
            to: CGPoint(x: 0, y: rect.height * 0.88),
            control1: CGPoint(x: rect.width * 0.72, y: rect.height * 1.04),
            control2: CGPoint(x: rect.width * 0.28, y: rect.height * 0.70)
        )
        path.closeSubpath()
        return path
    }
}

enum BlinkHeroKind {
    case alerts
    case esp32
    case artists
    case broadcast
    case invites
    case analytics
    case verify
    case moderation
    case telemetry

    var symbolName: String {
        switch self {
        case .alerts: return "bell.badge.waveform.fill"
        case .esp32: return "cpu.fill"
        case .artists: return "sparkles"
        case .broadcast: return "dot.radiowaves.left.and.right"
        case .invites: return "ticket.fill"
        case .analytics: return "chart.bar.xaxis"
        case .verify: return "checkmark.shield.fill"
        case .moderation: return "exclamationmark.shield.fill"
        case .telemetry: return "antenna.radiowaves.left.and.right"
        }
    }
}

struct BlinkHeroArtwork: View {
    let kind: BlinkHeroKind
    var size: CGFloat = 60

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.14))
                .frame(width: size, height: size)
            Circle()
                .stroke(BlinkColors.brandAccent.opacity(0.65), lineWidth: 1.5)
                .frame(width: size * 0.84, height: size * 0.84)
            Image(systemName: kind.symbolName)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(.white)
        }
    }
}
