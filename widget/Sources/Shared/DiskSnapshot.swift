import Foundation
import SwiftUI

enum WSGTheme {
    static let bgCanvas = Color(red: 0xF5 / 255, green: 0xEC / 255, blue: 0xD7 / 255)   // Newsprint Cream
    static let bgSurface = Color(red: 0xFA / 255, green: 0xF5 / 255, blue: 0xE8 / 255)  // Warm Paper
    static let ink = Color(red: 0x1A / 255, green: 0x1A / 255, blue: 0x1A / 255)        // Ink Black
    static let inkMuted = Color(red: 0x5A / 255, green: 0x52 / 255, blue: 0x48 / 255)   // Muted Ink
    static let brandRed = Color(red: 0xD6 / 255, green: 0x3A / 255, blue: 0x2F / 255)   // Comic Red
    static let brandBlue = Color(red: 0x2B / 255, green: 0x5B / 255, blue: 0x84 / 255)  // Hero Blue
    static let brandYellow = Color(red: 0xF2 / 255, green: 0xC1 / 255, blue: 0x4E / 255)// Burst Yellow
    static let statusSafe = Color(red: 0x2E / 255, green: 0x7D / 255, blue: 0x32 / 255) // Shield Green
}

enum DiskStatus: String, Sendable {
    case safe = "SAFE"
    case low = "LOW"
    case critical = "CRIT"

    var color: Color {
        switch self {
        case .safe: return WSGTheme.statusSafe
        case .low: return WSGTheme.brandYellow
        case .critical: return WSGTheme.brandRed
        }
    }

    var textColor: Color {
        switch self {
        case .low: return WSGTheme.ink
        case .safe, .critical: return .white
        }
    }
}

struct WSGConfig: Decodable, Sendable {
    let workspace: String?
    let minFreeGib: Int?
    let targetFreeGib: Int?

    enum CodingKeys: String, CodingKey {
        case workspace
        case minFreeGib = "min_free_gib"
        case targetFreeGib = "target_free_gib"
    }

    static func load() -> WSGConfig {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let xdgRoot = ProcessInfo.processInfo.environment["XDG_CONFIG_HOME"]
            .map { URL(fileURLWithPath: $0, isDirectory: true) }
            ?? home.appendingPathComponent(".config", isDirectory: true)
        let candidates = [
            xdgRoot.appendingPathComponent("wsg/config.json"),
            xdgRoot.appendingPathComponent("workspace-storage-guard/config.json"),
        ]
        for url in candidates where fm.fileExists(atPath: url.path) {
            if let data = try? Data(contentsOf: url),
               let parsed = try? JSONDecoder().decode(WSGConfig.self, from: data) {
                return parsed
            }
        }
        return WSGConfig(workspace: nil, minFreeGib: 40, targetFreeGib: 60)
    }
}

struct DiskSnapshot: Sendable {
    let volumeName: String
    let availableBytes: Int64
    let totalBytes: Int64
    let minFreeGib: Int
    let targetFreeGib: Int
    let timestamp: Date

    var usedBytes: Int64 { max(0, totalBytes - availableBytes) }
    var availableGib: Double { Double(availableBytes) / 1_073_741_824.0 }
    var usedGib: Double { Double(usedBytes) / 1_073_741_824.0 }
    var totalGib: Double { Double(totalBytes) / 1_073_741_824.0 }

    var availableFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return min(max(Double(availableBytes) / Double(totalBytes), 0), 1)
    }

    var usedFraction: Double {
        max(0, 1.0 - availableFraction)
    }

    var status: DiskStatus {
        if availableGib < Double(minFreeGib) { return .critical }
        if availableGib < Double(targetFreeGib) { return .low }
        return .safe
    }

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: timestamp)
    }

    static func formatGib(_ gib: Double) -> String {
        String(format: "%.1f GiB", gib)
    }

    static func formatPercent(_ fraction: Double) -> String {
        String(format: "%.2f%%", fraction * 100.0)
    }

    static func current() -> DiskSnapshot {
        let cfg = WSGConfig.load()
        let home = FileManager.default.homeDirectoryForCurrentUser
        let rawWorkspace = cfg.workspace.map { NSString(string: $0).expandingTildeInPath }
        let targetURL = rawWorkspace.map { URL(fileURLWithPath: $0, isDirectory: true) } ?? home
        let fallbackURL = URL(fileURLWithPath: "/", isDirectory: true)
        let probeURL = FileManager.default.fileExists(atPath: targetURL.path) ? targetURL : fallbackURL

        let keys: Set<URLResourceKey> = [
            .volumeNameKey,
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey,
        ]
        let values = try? probeURL.resourceValues(forKeys: keys)
        let total = Int64(values?.volumeTotalCapacity ?? 0)
        let availImportant = values?.volumeAvailableCapacityForImportantUsage ?? 0
        let availBasic = Int64(values?.volumeAvailableCapacity ?? 0)
        let available = availBasic > 0 ? availBasic : max(0, availImportant)
        let name = values?.volumeName ?? "Macintosh HD"

        return DiskSnapshot(
            volumeName: name,
            availableBytes: available,
            totalBytes: total > 0 ? total : 1,
            minFreeGib: max(1, cfg.minFreeGib ?? 40),
            targetFreeGib: max(cfg.minFreeGib ?? 40, cfg.targetFreeGib ?? 60),
            timestamp: Date()
        )
    }

    static let placeholder = DiskSnapshot(
        volumeName: "Macintosh HD",
        availableBytes: Int64(68.4 * 1_073_741_824.0),
        totalBytes: Int64(460.4 * 1_073_741_824.0),
        minFreeGib: 40,
        targetFreeGib: 60,
        timestamp: Date()
    )
}
