import SwiftUI

struct DiskDonutRing: View {
    let availableFraction: Double
    let availableColor: Color
    let lineWidth: CGFloat

    /// Clear angular gap (as a fraction of the full circle) between the two segments.
    private let visualGap: Double = 0.022

    var body: some View {
        GeometryReader { geo in
            let diameter = min(geo.size.width, geo.size.height) - lineWidth
            let circumference = max(1, Double.pi * diameter)
            let capFraction = Double(lineWidth / 2.0) / circumference
            let clampedAvail = min(max(availableFraction, 0.05), 0.92)
            // Total gap between the centerlines of each segment (visual gap + both rounded caps).
            let halfGap = (visualGap + 2.0 * capFraction) / 2.0
            let halfAvail = clampedAvail / 2.0

            let availEnd = max(0.005, halfAvail - halfGap)
            let usedStart = min(0.49, halfAvail + halfGap)
            let usedEnd = max(usedStart + 0.005, 1.0 - usedStart)

            ZStack {
                // Used segment (Hero Blue)
                Circle()
                    .trim(from: usedStart, to: usedEnd)
                    .rotation(.degrees(-90))
                    .stroke(WSGTheme.brandBlue, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

                // Available segment (centered at 12 o'clock, clean gap on both sides)
                Circle()
                    .trim(from: 0.0, to: availEnd)
                    .rotation(.degrees(-90))
                    .stroke(availableColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                Circle()
                    .trim(from: 1.0 - availEnd, to: 1.0)
                    .rotation(.degrees(-90))
                    .stroke(availableColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            }
            .frame(width: diameter, height: diameter)
            .position(x: geo.size.width / 2.0, y: geo.size.height / 2.0)
        }
    }
}

struct StatusBadge: View {
    let status: DiskStatus

    var body: some View {
        Text(status.rawValue)
            .font(.system(size: 9, weight: .black, design: .rounded))
            .tracking(0.5)
            .foregroundColor(status.textColor)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(status.color)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(WSGTheme.ink, lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

struct StatRow: View {
    let label: String
    let value: String
    let percent: String

    var body: some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .foregroundColor(WSGTheme.inkMuted)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(value)
                .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                .foregroundColor(WSGTheme.ink)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Text(percent)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundColor(WSGTheme.inkMuted)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .frame(minWidth: 44, alignment: .trailing)
        }
    }
}

struct WSGMediumWidgetView<RefreshControl: View>: View {
    let snapshot: DiskSnapshot
    let refreshControl: RefreshControl

    init(snapshot: DiskSnapshot, @ViewBuilder refreshControl: () -> RefreshControl) {
        self.snapshot = snapshot
        self.refreshControl = refreshControl()
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            WSGTheme.bgCanvas

            HStack(spacing: 12) {
                // Left: Comic Donut Gauge
                ZStack {
                    DiskDonutRing(
                        availableFraction: snapshot.availableFraction,
                        availableColor: snapshot.status.color,
                        lineWidth: 13
                    )

                    VStack(spacing: 1) {
                        Text("Available")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundColor(WSGTheme.inkMuted)
                        Text(String(format: "%.1f", snapshot.availableGib))
                            .font(.system(size: 16.5, weight: .black, design: .rounded))
                            .foregroundColor(WSGTheme.ink)
                        Text("GiB")
                            .font(.system(size: 8, weight: .bold, design: .rounded))
                            .foregroundColor(WSGTheme.inkMuted)
                    }
                }
                .frame(width: 102, height: 102)
                .padding(.top, 16)
                .padding(.leading, 8)

                // Right: Volume header, stats table, and WSG threshold strip
                VStack(alignment: .leading, spacing: 7) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Image(systemName: "internaldrive.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(WSGTheme.ink)
                            Text(snapshot.volumeName)
                                .font(.system(size: 13.5, weight: .black, design: .rounded))
                                .foregroundColor(WSGTheme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Spacer(minLength: 4)
                            StatusBadge(status: snapshot.status)
                        }
                        Text("WSG  •  \(snapshot.formattedTime)")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundColor(WSGTheme.inkMuted)
                    }

                    VStack(spacing: 3) {
                        StatRow(
                            label: "Available",
                            value: DiskSnapshot.formatGib(snapshot.availableGib),
                            percent: DiskSnapshot.formatPercent(snapshot.availableFraction)
                        )
                        StatRow(
                            label: "Used",
                            value: DiskSnapshot.formatGib(snapshot.usedGib),
                            percent: DiskSnapshot.formatPercent(snapshot.usedFraction)
                        )
                        Divider()
                            .overlay(WSGTheme.ink.opacity(0.18))
                        StatRow(
                            label: "Total",
                            value: DiskSnapshot.formatGib(snapshot.totalGib),
                            percent: "100%"
                        )
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 6)
                    .background(WSGTheme.bgSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(WSGTheme.ink, lineWidth: 1.5)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                    HStack(spacing: 4) {
                        Text("MIN \(snapshot.minFreeGib)G")
                        Text("/")
                        Text("TARGET \(snapshot.targetFreeGib)G")
                    }
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .foregroundColor(WSGTheme.ink)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(WSGTheme.brandYellow)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(WSGTheme.ink, lineWidth: 1.2)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)

            // Top-left refresh button (comic badge style)
            refreshControl
                .padding(.top, 12)
                .padding(.leading, 12)
        }
    }
}

struct WSGSmallWidgetView: View {
    let snapshot: DiskSnapshot

    var body: some View {
        ZStack {
            WSGTheme.bgCanvas

            VStack(spacing: 6) {
                HStack {
                    Text("WSG")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundColor(WSGTheme.ink)
                    Spacer()
                    StatusBadge(status: snapshot.status)
                }

                ZStack {
                    DiskDonutRing(
                        availableFraction: snapshot.availableFraction,
                        availableColor: snapshot.status.color,
                        lineWidth: 12
                    )
                    .padding(4)

                    VStack(spacing: 0) {
                        Text(String(format: "%.1f", snapshot.availableGib))
                            .font(.system(size: 17, weight: .black, design: .rounded))
                            .foregroundColor(WSGTheme.ink)
                        Text("GiB FREE")
                            .font(.system(size: 8, weight: .bold, design: .rounded))
                            .foregroundColor(WSGTheme.inkMuted)
                    }
                }
                .frame(width: 90, height: 90)

                Text(snapshot.formattedTime)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundColor(WSGTheme.inkMuted)
            }
            .padding(12)
        }
    }
}
