import AppIntents
import SwiftUI
import WidgetKit

struct RefreshDiskIntent: AppIntent {
    static var title: LocalizedStringResource = "Refresh WSG Disk Status"
    static var description = IntentDescription("Reload available disk space and WSG threshold status.")

    func perform() async throws -> some IntentResult {
        WidgetCenter.shared.reloadTimelines(ofKind: "WSGDiskWidget")
        return .result()
    }
}

struct DiskEntry: TimelineEntry {
    let date: Date
    let snapshot: DiskSnapshot
}

struct WSGProvider: TimelineProvider {
    func placeholder(in context: Context) -> DiskEntry {
        DiskEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (DiskEntry) -> Void) {
        completion(DiskEntry(date: Date(), snapshot: context.isPreview ? .placeholder : .current()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DiskEntry>) -> Void) {
        let now = Date()
        let entry = DiskEntry(date: now, snapshot: .current())
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 5, to: now) ?? now.addingTimeInterval(300)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

struct WSGDiskWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WSGProvider.Entry

    var body: some View {
        switch family {
        case .systemSmall:
            WSGSmallWidgetView(snapshot: entry.snapshot)
                .containerBackground(WSGTheme.bgCanvas, for: .widget)
        default:
            WSGMediumWidgetView(snapshot: entry.snapshot) {
                Button(intent: RefreshDiskIntent()) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 11, weight: .black))
                        .foregroundColor(WSGTheme.ink)
                        .frame(width: 24, height: 24)
                        .background(WSGTheme.brandYellow)
                        .overlay(
                            Circle().stroke(WSGTheme.ink, lineWidth: 1.5)
                        )
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
            .containerBackground(WSGTheme.bgCanvas, for: .widget)
        }
    }
}

struct WSGDiskWidget: Widget {
    let kind = "WSGDiskWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WSGProvider()) { entry in
            WSGDiskWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("WSG Disk Guard")
        .description("Comic-style disk donut gauge with WSG thresholds and live refresh.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
