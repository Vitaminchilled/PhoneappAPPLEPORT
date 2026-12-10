import SwiftUI

/// Custom SwiftUI vector logo mark matching Blink's vibrant deep-blue lightning beacon.
struct BlinkLogoMark: View {
    var size: CGFloat = 76
    var animated: Bool = true

    @State private var pulse = false

    var body: some View {
        ZStack {
            // Subtle breathing outer cyan glow
            if animated {
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(BlinkColors.brandAccent.opacity(pulse ? 0.34 : 0.14))
                    .frame(width: size * 1.12, height: size * 1.12)
                    .blur(radius: size * 0.14)
                    .scaleEffect(pulse ? 1.07 : 0.96)
            }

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
                        .stroke(BlinkColors.brandAccent.opacity(0.85), lineWidth: max(1.5, size * 0.028))
                )

            Circle()
                .stroke(
                    BlinkColors.brandAccent.opacity(0.65),
                    style: StrokeStyle(lineWidth: max(1.5, size * 0.028), dash: [size * 0.1, size * 0.06])
                )
                .frame(width: size * 0.72, height: size * 0.72)
                .rotationEffect(.degrees(animated && pulse ? 24 : 0))

            Circle()
                .stroke(BlinkColors.brandPrimaryLight.opacity(0.90), lineWidth: max(1.5, size * 0.026))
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
                .scaleEffect(animated && pulse ? 1.06 : 0.98)
        }
        .frame(width: size, height: size)
        .shadow(color: BlinkColors.brandAccent.opacity(0.38), radius: 12, x: 0, y: 5)
        .offset(y: animated && pulse ? -3 : 0)
        .onAppear {
            guard animated, !pulse else { return }
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

/// Prominent layered deep-blue aurora & radar wave background for Login & Register screens.
struct BlinkAuthWaveBackground: View {
    @State private var drift = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let waveHeight = max(340, h * 0.47)

            ZStack(alignment: .top) {
                // Atmospheric blue-ice lower canvas with visible bottom wave & beacon
                BlinkDashboardBackdrop()

                // Primary deep-midnight to vibrant electric cobalt wave
                LinearGradient(
                    colors: [Color(hex: 0x020C2B), Color(hex: 0x072EA8), Color(hex: 0x0E6BFF)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: waveHeight)
                .clipShape(BottomWaveShape())
                .ignoresSafeArea(edges: .top)

                // Diagonal electric cyan light beam across top wave
                Path { path in
                    path.move(to: CGPoint(x: w * 0.54, y: 0))
                    path.addLine(to: CGPoint(x: w * 0.88, y: 0))
                    path.addLine(to: CGPoint(x: w * 0.58, y: waveHeight))
                    path.addLine(to: CGPoint(x: w * 0.28, y: waveHeight))
                    path.closeSubpath()
                }
                .fill(BlinkColors.brandAccent.opacity(0.18))
                .clipShape(BottomWaveShape())
                .frame(height: waveHeight)
                .ignoresSafeArea(edges: .top)

                // Prominent translucent secondary cyan wave ribbon
                SecondaryWaveShape()
                    .fill(BlinkColors.brandAccent.opacity(0.34))
                    .frame(height: waveHeight)
                    .clipShape(BottomWaveShape())
                    .ignoresSafeArea(edges: .top)

                // Crisp neon-cyan lower crest stroke
                BottomWaveCrestShape()
                    .stroke(Color(hex: 0x66ECFF).opacity(0.75), lineWidth: 2.5)
                    .frame(height: waveHeight)

                // Prominent glowing cyan & cobalt radial orbs
                Circle()
                    .fill(BlinkColors.brandAccent.opacity(0.34))
                    .frame(width: 240, height: 240)
                    .blur(radius: 34)
                    .offset(x: w * 0.34, y: drift ? -42 : -62)

                Circle()
                    .fill(BlinkColors.brandPrimaryLight.opacity(0.30))
                    .frame(width: 210, height: 210)
                    .blur(radius: 32)
                    .offset(x: -w * 0.36, y: drift ? 74 : 56)

                // Bold concentric Blink radar rings behind the brand logo
                ZStack {
                    Circle()
                        .stroke(Color(hex: 0x80EEFF).opacity(0.44), lineWidth: 2.2)
                        .frame(width: 144, height: 144)
                        .scaleEffect(drift ? 1.06 : 0.96)
                    Circle()
                        .stroke(Color(hex: 0x80EEFF).opacity(0.30), lineWidth: 1.8)
                        .frame(width: 212, height: 212)
                        .scaleEffect(drift ? 1.04 : 0.97)
                    Circle()
                        .stroke(Color.white.opacity(0.20), lineWidth: 1.4)
                        .frame(width: 288, height: 288)
                }
                .offset(y: 44)

                // Crisp starlight sparkles
                BlinkSparkle(size: 16, color: Color(hex: 0x80EEFF), opacity: drift ? 0.95 : 0.55)
                    .offset(x: -w * 0.34, y: 54)
                BlinkSparkle(size: 14, color: .white, opacity: drift ? 0.65 : 0.95)
                    .offset(x: w * 0.34, y: 128)
                Circle()
                    .fill(BlinkColors.brandAccent.opacity(0.80))
                    .frame(width: 8, height: 8)
                    .offset(x: -w * 0.24, y: 200)
            }
            .onAppear {
                guard !drift else { return }
                withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) {
                    drift = true
                }
            }
        }
        .ignoresSafeArea()
    }
}

/// Prominent atmospheric deep-blue wave, orb, and Blink beacon backdrop for all dashboard tabs.
struct BlinkDashboardBackdrop: View {
    @State private var breathe = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Luminous ice-to-cobalt gradient canvas
                LinearGradient(
                    colors: [Color(hex: 0xC7DFFF), Color(hex: 0xDFEDFF), Color(hex: 0xB8D6FF)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // Prominent upper deep-cobalt sweeping wave
                UpperBackdropWave()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: 0x0A38B8).opacity(0.28),
                                BlinkColors.brandPrimary.opacity(0.22),
                                BlinkColors.brandAccent.opacity(0.12)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                // Mid-screen electric cyan flowing ribbon
                MidBackdropRibbon()
                    .fill(Color(hex: 0x00C4FF).opacity(0.24))

                // Lower sweeping deep-blue aurora wave
                LowerBackdropWave()
                    .fill(
                        LinearGradient(
                            colors: [
                                BlinkColors.brandPrimary.opacity(0.24),
                                Color(hex: 0x06247A).opacity(0.32)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // Prominent luminous radial orbs
                Circle()
                    .fill(BlinkColors.brandPrimary.opacity(0.28))
                    .frame(width: 240, height: 240)
                    .blur(radius: 28)
                    .position(x: w * 0.92, y: h * 0.12)
                    .scaleEffect(breathe ? 1.07 : 0.95)

                Circle()
                    .fill(BlinkColors.brandAccent.opacity(0.26))
                    .frame(width: 140, height: 140)
                    .blur(radius: 20)
                    .position(x: w * 0.86, y: h * 0.15)

                Circle()
                    .fill(Color(hex: 0x00C4FF).opacity(0.30))
                    .frame(width: 260, height: 260)
                    .blur(radius: 30)
                    .position(x: w * 0.08, y: h * 0.84)
                    .scaleEffect(breathe ? 0.95 : 1.06)

                Circle()
                    .fill(Color(hex: 0x0934B2).opacity(0.20))
                    .frame(width: 170, height: 170)
                    .blur(radius: 24)
                    .position(x: w * 0.08, y: h * 0.36)

                // Prominent Blink Beacon Watermark & Concentric Radar Rings (Bottom-Right)
                ZStack {
                    Circle()
                        .stroke(Color(hex: 0x00B8FF).opacity(0.20), lineWidth: 1.8)
                        .frame(width: 248, height: 248)
                        .scaleEffect(breathe ? 1.05 : 0.97)
                    Circle()
                        .stroke(BlinkColors.brandPrimary.opacity(0.30), lineWidth: 2.2)
                        .frame(width: 178, height: 178)
                        .scaleEffect(breathe ? 1.04 : 0.98)
                    Circle()
                        .stroke(Color(hex: 0x0842D6).opacity(0.40), lineWidth: 2.6)
                        .frame(width: 108, height: 108)

                    BlinkEyeEmblem()
                        .fill(BlinkColors.brandPrimary.opacity(0.14))
                        .overlay(
                            BlinkEyeEmblem()
                                .stroke(Color(hex: 0x062994).opacity(0.38), lineWidth: 3.0)
                        )
                        .frame(width: 104, height: 66)

                    Circle()
                        .fill(BlinkColors.brandAccent.opacity(0.36))
                        .frame(width: 36, height: 36)

                    Image(systemName: "bolt.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.65))
                }
                .position(x: w * 0.82, y: h * 0.82)

                // Top-left crisp radar accent rings
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.26), lineWidth: 2)
                        .frame(width: 92, height: 92)
                    Circle()
                        .stroke(BlinkColors.brandPrimary.opacity(0.16), lineWidth: 1.6)
                        .frame(width: 152, height: 152)
                }
                .position(x: w * 0.12, y: h * 0.18)

                // Starlight sparkles
                BlinkSparkle(size: 18, color: .white, opacity: breathe ? 0.75 : 0.45)
                    .position(x: w * 0.22, y: h * 0.27)
                BlinkSparkle(size: 15, color: BlinkColors.brandAccent, opacity: breathe ? 0.48 : 0.78)
                    .position(x: w * 0.86, y: h * 0.44)
                BlinkSparkle(size: 15, color: .white, opacity: 0.58)
                    .position(x: w * 0.15, y: h * 0.70)
            }
            .onAppear {
                guard !breathe else { return }
                withAnimation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true)) {
                    breathe = true
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct BlinkSparkle: View {
    var size: CGFloat = 14
    var color: Color = .white
    var opacity: Double = 0.8

    var body: some View {
        Path { path in
            let mid = size / 2
            let inner = size * 0.18
            path.move(to: CGPoint(x: mid, y: 0))
            path.addLine(to: CGPoint(x: mid + inner, y: mid - inner))
            path.addLine(to: CGPoint(x: size, y: mid))
            path.addLine(to: CGPoint(x: mid + inner, y: mid + inner))
            path.addLine(to: CGPoint(x: mid, y: size))
            path.addLine(to: CGPoint(x: mid - inner, y: mid + inner))
            path.addLine(to: CGPoint(x: 0, y: mid))
            path.addLine(to: CGPoint(x: mid - inner, y: mid - inner))
            path.closeSubpath()
        }
        .fill(color.opacity(opacity))
        .frame(width: size, height: size)
    }
}

struct BlinkEyeEmblem: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midY = rect.midY
        path.move(to: CGPoint(x: rect.minX, y: midY))
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control1: CGPoint(x: rect.width * 0.16, y: rect.height * 0.12),
            control2: CGPoint(x: rect.width * 0.32, y: rect.minY)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: midY),
            control1: CGPoint(x: rect.width * 0.68, y: rect.minY),
            control2: CGPoint(x: rect.width * 0.84, y: rect.height * 0.12)
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY),
            control1: CGPoint(x: rect.width * 0.84, y: rect.height * 0.88),
            control2: CGPoint(x: rect.width * 0.68, y: rect.maxY)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX, y: midY),
            control1: CGPoint(x: rect.width * 0.32, y: rect.maxY),
            control2: CGPoint(x: rect.width * 0.16, y: rect.height * 0.88)
        )
        path.closeSubpath()
        return path
    }
}

struct UpperBackdropWave: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        path.addLine(to: CGPoint(x: rect.width, y: rect.height * 0.33))
        path.addCurve(
            to: CGPoint(x: rect.width * 0.32, y: rect.height * 0.34),
            control1: CGPoint(x: rect.width * 0.78, y: rect.height * 0.41),
            control2: CGPoint(x: rect.width * 0.54, y: rect.height * 0.27)
        )
        path.addCurve(
            to: CGPoint(x: 0, y: rect.height * 0.34),
            control1: CGPoint(x: rect.width * 0.18, y: rect.height * 0.38),
            control2: CGPoint(x: rect.width * 0.08, y: rect.height * 0.36)
        )
        path.closeSubpath()
        return path
    }
}

struct MidBackdropRibbon: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height * 0.46))
        path.addCurve(
            to: CGPoint(x: rect.width, y: rect.height * 0.44),
            control1: CGPoint(x: rect.width * 0.28, y: rect.height * 0.38),
            control2: CGPoint(x: rect.width * 0.68, y: rect.height * 0.54)
        )
        path.addLine(to: CGPoint(x: rect.width, y: rect.height * 0.58))
        path.addCurve(
            to: CGPoint(x: 0, y: rect.height * 0.56),
            control1: CGPoint(x: rect.width * 0.72, y: rect.height * 0.66),
            control2: CGPoint(x: rect.width * 0.28, y: rect.height * 0.50)
        )
        path.closeSubpath()
        return path
    }
}

struct LowerBackdropWave: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height * 0.75))
        path.addCurve(
            to: CGPoint(x: rect.width, y: rect.height * 0.72),
            control1: CGPoint(x: rect.width * 0.30, y: rect.height * 0.66),
            control2: CGPoint(x: rect.width * 0.66, y: rect.height * 0.82)
        )
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: rect.height))
        path.closeSubpath()
        return path
    }
}

struct BottomWaveShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        path.addLine(to: CGPoint(x: rect.width, y: rect.height * 0.83))
        path.addCurve(
            to: CGPoint(x: 0, y: rect.height * 0.88),
            control1: CGPoint(x: rect.width * 0.72, y: rect.height * 1.04),
            control2: CGPoint(x: rect.width * 0.28, y: rect.height * 0.72)
        )
        path.closeSubpath()
        return path
    }
}

struct SecondaryWaveShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height * 0.64))
        path.addCurve(
            to: CGPoint(x: rect.width, y: rect.height * 0.66),
            control1: CGPoint(x: rect.width * 0.30, y: rect.height * 0.48),
            control2: CGPoint(x: rect.width * 0.66, y: rect.height * 0.80)
        )
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: rect.height))
        path.closeSubpath()
        return path
    }
}

struct BottomWaveCrestShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.width, y: rect.height * 0.83))
        path.addCurve(
            to: CGPoint(x: 0, y: rect.height * 0.88),
            control1: CGPoint(x: rect.width * 0.72, y: rect.height * 1.04),
            control2: CGPoint(x: rect.width * 0.28, y: rect.height * 0.72)
        )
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

    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(BlinkColors.brandAccent.opacity(pulse ? 0.12 : 0.55), lineWidth: 2)
                .frame(width: size * 1.06, height: size * 1.06)
                .scaleEffect(pulse ? 1.14 : 0.94)

            Circle()
                .fill(Color.white.opacity(0.18))
                .frame(width: size, height: size)

            Circle()
                .stroke(BlinkColors.brandAccent.opacity(0.80), lineWidth: 1.8)
                .frame(width: size * 0.84, height: size * 0.84)

            Image(systemName: kind.symbolName)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(.white)
                .scaleEffect(pulse ? 1.07 : 0.97)
        }
        .offset(y: pulse ? -2.5 : 0)
        .onAppear {
            guard !pulse else { return }
            withAnimation(.easeInOut(duration: 2.3).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
