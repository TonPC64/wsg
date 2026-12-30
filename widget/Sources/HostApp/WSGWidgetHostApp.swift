import SwiftUI

@main
struct WSGWidgetHostApp: App {
    var body: some Scene {
        WindowGroup("WSG Widget") {
            WSGWidgetPreviewView()
        }
        .windowResizability(.contentSize)
    }
}

struct WSGWidgetPreviewView: View {
    @State private var snapshot = DiskSnapshot.current()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("WSG DESKTOP WIDGET")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundColor(WSGTheme.ink)
                Spacer()
                Button("Refresh") {
                    snapshot = DiskSnapshot.current()
                }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundColor(WSGTheme.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(WSGTheme.brandYellow)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(WSGTheme.ink, lineWidth: 2))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            WSGMediumWidgetView(snapshot: snapshot) {
                Button {
                    snapshot = DiskSnapshot.current()
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 11, weight: .black))
                        .foregroundColor(WSGTheme.ink)
                        .frame(width: 24, height: 24)
                        .background(WSGTheme.brandYellow)
                        .overlay(Circle().stroke(WSGTheme.ink, lineWidth: 1.5))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
            .frame(width: 364, height: 158)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            Text("Add \"WSG Disk Guard\" from macOS Desktop → Edit Widgets…")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(WSGTheme.inkMuted)
        }
        .frame(width: 364)
        .padding(18)
        .background(WSGTheme.bgCanvas)
    }
}
