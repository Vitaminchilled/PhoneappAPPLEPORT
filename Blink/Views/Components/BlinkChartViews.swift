import SwiftUI

// MARK: - Monthly Activity Bar + Trend Line Chart

struct BlinkMonthlyBarChartView: View {
    let data: [MonthlyActivityPoint]
    var barLabel: String = "Broadcasts"
    var lineLabel: String = "Opens"

    private var maxBroadcasts: Int {
        max(1, data.map(\.broadcasts).max() ?? 1)
    }

    private var maxOpens: Int {
        max(1, data.map(\.opens).max() ?? 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(BlinkColors.brandPrimary)
                        .frame(width: 12, height: 10)
                    Text(barLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BlinkColors.textSecondary)
                }

                HStack(spacing: 6) {
                    Circle()
                        .fill(BlinkColors.successGreen)
                        .frame(width: 9, height: 9)
                    Text(lineLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BlinkColors.textSecondary)
                }

                Spacer()
            }

            if data.isEmpty {
                Text("No monthly activity data yet.")
                    .font(.caption)
                    .foregroundStyle(BlinkColors.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 110)
            } else {
                GeometryReader { geo in
                    let count = data.count
                    let topPadding: CGFloat = 18
                    let bottomLabelHeight: CGFloat = 22
                    let plotHeight = max(24, geo.size.height - topPadding - bottomLabelHeight)
                    let slotWidth = geo.size.width / CGFloat(max(1, count))
                    let maxAllowedBarWidth = min(28, slotWidth * 0.8)
                    let barWidth = min(maxAllowedBarWidth, max(min(10, maxAllowedBarWidth), slotWidth * 0.48))

                    ZStack(alignment: .topLeading) {
                        // Subtle horizontal grid lines
                        ForEach(0..<4, id: \.self) { step in
                            let y = topPadding + plotHeight * CGFloat(step) / 3.0
                            Path { path in
                                path.move(to: CGPoint(x: 0, y: y))
                                path.addLine(to: CGPoint(x: geo.size.width, y: y))
                            }
                            .stroke(
                                BlinkColors.cardStroke.opacity(0.75),
                                style: StrokeStyle(lineWidth: 1, dash: step == 3 ? [] : [4, 4])
                            )
                        }

                        // Vertical broadcast bars + value captions + month labels
                        ForEach(Array(data.enumerated()), id: \.offset) { idx, point in
                            let centerX = slotWidth * (CGFloat(idx) + 0.5)
                            let ratio = min(1.0, max(0.0, CGFloat(max(0, point.broadcasts)) / CGFloat(maxBroadcasts)))
                            let barHeight = point.broadcasts > 0 ? max(4, plotHeight * 0.72 * ratio) : 0
                            let barTopY = topPadding + (plotHeight - barHeight)
                            let openRatio = min(1.0, max(0.0, CGFloat(max(0, point.opens)) / CGFloat(maxOpens)))
                            let lineY = topPadding + plotHeight * (1.0 - openRatio * 0.88)
                            let baseLabelY = barTopY - 9
                            let labelY = max(8, abs(baseLabelY - lineY) < 13 ? min(barTopY, lineY) - 11 : baseLabelY)

                            if barHeight > 0 {
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [BlinkColors.brandPrimaryMid, BlinkColors.brandPrimary],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: barWidth, height: barHeight)
                                    .position(x: centerX, y: barTopY + barHeight / 2.0)
                            }

                            Text("\(point.broadcasts)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(BlinkColors.brandPrimaryDark)
                                .position(x: centerX, y: labelY)

                            Text(point.month)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(BlinkColors.textSecondary)
                                .lineLimit(1)
                                .position(x: centerX, y: topPadding + plotHeight + 12)
                        }

                        // Green trend line for alert opens
                        if count >= 2 {
                            Path { path in
                                for (idx, point) in data.enumerated() {
                                    let x = slotWidth * (CGFloat(idx) + 0.5)
                                    let ratio = min(1.0, max(0.0, CGFloat(max(0, point.opens)) / CGFloat(maxOpens)))
                                    let y = topPadding + plotHeight * (1.0 - ratio * 0.88)
                                    if idx == 0 {
                                        path.move(to: CGPoint(x: x, y: y))
                                    } else {
                                        path.addLine(to: CGPoint(x: x, y: y))
                                    }
                                }
                            }
                            .stroke(
                                BlinkColors.successGreen,
                                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                            )
                        }

                        // Trend line nodes
                        ForEach(Array(data.enumerated()), id: \.offset) { idx, point in
                            let x = slotWidth * (CGFloat(idx) + 0.5)
                            let ratio = min(1.0, max(0.0, CGFloat(max(0, point.opens)) / CGFloat(maxOpens)))
                            let y = topPadding + plotHeight * (1.0 - ratio * 0.88)

                            Circle()
                                .fill(Color.white)
                                .frame(width: 8, height: 8)
                                .overlay(
                                    Circle()
                                        .stroke(BlinkColors.successGreen, lineWidth: 2.2)
                                )
                                .position(x: x, y: y)
                        }
                    }
                }
                .frame(height: 176)
            }
        }
    }
}

// MARK: - Horizontal Breakdown Bar Chart

struct BlinkGroupBreakdownBarEntry: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let value: Int
    let badgeText: String
}

struct BlinkGroupBreakdownChartView: View {
    let entries: [BlinkGroupBreakdownBarEntry]
    var onRowTap: ((BlinkGroupBreakdownBarEntry) -> Void)? = nil

    private var maxValue: Int {
        max(1, entries.map(\.value).max() ?? 1)
    }

    var body: some View {
        if entries.isEmpty {
            Text("No breakdown data available yet.")
                .font(.caption)
                .foregroundStyle(BlinkColors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
        } else {
            VStack(spacing: 12) {
                ForEach(entries) { entry in
                    if let onRowTap {
                        Button {
                            BlinkHaptics.impact(.light)
                            onRowTap(entry)
                        } label: {
                            rowContent(entry, interactive: true)
                        }
                        .buttonStyle(.plain)
                    } else {
                        rowContent(entry, interactive: false)
                    }
                }
            }
        }
    }

    private func rowContent(_ entry: BlinkGroupBreakdownBarEntry, interactive: Bool) -> some View {
        let ratio = min(1.0, max(0.0, CGFloat(max(0, entry.value)) / CGFloat(maxValue)))

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(entry.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(BlinkColors.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 6)

                Text(entry.badgeText)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(BlinkColors.brandPrimaryDark)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(BlinkColors.brandPrimaryContainer)
                    .clipShape(Capsule())
                    .fixedSize(horizontal: true, vertical: false)

                if interactive {
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(BlinkColors.textSecondary)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(BlinkColors.brandAccentContainer)
                        .frame(height: 10)

                    if entry.value > 0 {
                        let isLeader = entry.value == maxValue
                        let clampedWidth = min(geo.size.width, max(min(8, geo.size.width), geo.size.width * ratio))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: isLeader
                                        ? [BlinkColors.brandPrimary, BlinkColors.brandPrimaryDark]
                                        : [BlinkColors.brandPrimaryMid, BlinkColors.brandPrimary],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: clampedWidth, height: 10)
                    }
                }
            }
            .frame(height: 10)

            Text(entry.subtitle)
                .font(.caption)
                .foregroundStyle(BlinkColors.textSecondary)
                .lineLimit(2)
        }
        .padding(10)
        .background(BlinkColors.inputBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(BlinkColors.cardStroke.opacity(0.9), lineWidth: 1)
        )
        .contentShape(Rectangle())
    }
}
