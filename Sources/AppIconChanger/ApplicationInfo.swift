import AppKit
import Foundation

struct ApplicationInfo: Identifiable, Hashable, @unchecked Sendable {
    let id: String
    let name: String
    let path: String
    let bundleIdentifier: String?
    let version: String?
    let icon: NSImage

    var displayIdentifier: String {
        bundleIdentifier ?? path
    }

    var displayVersion: String {
        guard let version else { return "Unknown version" }
        return "v\(version)"
    }

    static func == (lhs: ApplicationInfo, rhs: ApplicationInfo) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
