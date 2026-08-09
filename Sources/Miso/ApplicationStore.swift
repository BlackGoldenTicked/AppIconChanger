import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class ApplicationStore: ObservableObject {
    @Published var applications: [ApplicationInfo] = []
    @Published var selectedApplication: ApplicationInfo?
    @Published var searchText: String = ""
    @Published var isWorking: Bool = false
    @Published var statusMessage: String = "Ready"
    @Published var selectedIconURL: URL?

    var filteredApplications: [ApplicationInfo] {
        guard !searchText.isEmpty else { return applications }
        return applications.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.displayIdentifier.localizedCaseInsensitiveContains(searchText)
        }
    }

    func scanApplications() {
        guard !isWorking else { return }
        isWorking = true
        statusMessage = "Scanning…"
        Task {
            let apps = await Self.collectApps()
            applications = apps
            isWorking = false
            statusMessage = "Found \(apps.count) applications"
        }
    }

    func chooseIcon() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [
            UTType(filenameExtension: "icns") ?? .data,
            .png,
        ]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK {
            selectedIconURL = panel.url
        }
    }

    func applySelectedIcon() {
        guard let app = selectedApplication, let iconURL = selectedIconURL else { return }
        guard let image = NSImage(contentsOf: iconURL) else {
            statusMessage = "Failed to load icon file"
            return
        }
        isWorking = true
        statusMessage = "Applying icon…"
        let path = app.path
        let appName = app.name
        Task {
            let success = await Self.setIcon(image, forFile: path)
            isWorking = false
            statusMessage = success
                ? "Icon applied — relaunch \(appName) to see changes"
                : "Failed — check write permissions for \(appName)"
        }
    }

    func restoreOriginalIcon() {
        guard let app = selectedApplication else { return }
        isWorking = true
        statusMessage = "Restoring icon…"
        let path = app.path
        Task {
            let success = await Self.setIcon(nil, forFile: path)
            isWorking = false
            statusMessage = success ? "Icon restored" : "Failed to restore icon"
        }
    }

    func revealSelectedApplication() {
        guard let app = selectedApplication else { return }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: app.path)])
    }

    nonisolated private static func collectApps() async -> [ApplicationInfo] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let dirs = ["/Applications", "\(home)/Applications"]
        var seen = Set<String>()
        var result: [ApplicationInfo] = []

        for dir in dirs {
            let url = URL(fileURLWithPath: dir)
            guard let contents = try? FileManager.default.contentsOfDirectory(
                at: url, includingPropertiesForKeys: nil, options: .skipsHiddenFiles
            ) else { continue }

            for appURL in contents where appURL.pathExtension == "app" {
                let path = appURL.path
                guard !seen.contains(path) else { continue }
                seen.insert(path)

                guard let bundle = Bundle(url: appURL) else { continue }
                let info = bundle.infoDictionary
                let name = info?["CFBundleDisplayName"] as? String
                    ?? info?["CFBundleName"] as? String
                    ?? appURL.deletingPathExtension().lastPathComponent
                let bundleID = bundle.bundleIdentifier
                let version = info?["CFBundleShortVersionString"] as? String
                let icon = NSWorkspace.shared.icon(forFile: path)

                result.append(ApplicationInfo(
                    id: bundleID ?? path,
                    name: name,
                    path: path,
                    bundleIdentifier: bundleID,
                    version: version,
                    icon: icon
                ))
            }
        }

        return result.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    nonisolated private static func setIcon(_ image: NSImage?, forFile path: String) async -> Bool {
        NSWorkspace.shared.setIcon(image, forFile: path, options: [])
    }
}
