import AppKit
import Foundation

// MARK: - Persisted config

struct IconLibraryConfig: Codable {
    var collections: [IconCollectionConfig]
    static let maxCollections = 4
    static let maxIconsPerCollection = 32
}

struct IconCollectionConfig: Identifiable, Codable {
    var id: UUID
    var name: String
    var sources: [IconSourceConfig]

    @MainActor
    var displayName: String {
        if name == "默认" || name == "Default" {
            return L.defaultCollectionName
        }
        return name
    }

    init(id: UUID = .init(), name: String, sources: [IconSourceConfig] = []) {
        self.id = id
        self.name = name
        self.sources = sources
    }
}

struct IconSourceConfig: Identifiable, Codable, Hashable {
    var id: UUID
    var path: String
    var isFolder: Bool

    init(id: UUID = .init(), path: String, isFolder: Bool) {
        self.id = id
        self.path = path
        self.isFolder = isFolder
    }
}

// MARK: - Runtime icon

struct ResolvedIcon: Identifiable, Sendable {
    let id: String   // file path used as stable identity
    let url: URL
    let name: String
}

// MARK: - Store

@MainActor
final class IconLibraryStore: ObservableObject {
    @Published var config: IconLibraryConfig
    @Published private(set) var resolved: [UUID: [ResolvedIcon]] = [:]
    @Published private(set) var thumbnails: [String: NSImage] = [:]
    @Published var expandedIDs: Set<UUID> = []
    @Published var showingManagement = false

    private static let udKey = "com.appicm.iconLibrary.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.udKey),
           let cfg = try? JSONDecoder().decode(IconLibraryConfig.self, from: data) {
            config = cfg
        } else {
            config = IconLibraryConfig(collections: [
                IconCollectionConfig(name: L.defaultCollectionName)
            ])
        }
    }

    // MARK: Expansion

    func toggleExpand(_ id: UUID) {
        if expandedIDs.contains(id) {
            expandedIDs.remove(id)
        } else {
            expandedIDs.insert(id)
            if resolved[id] == nil { reload(id) }
        }
    }

    // MARK: Icon resolution

    func reload(_ id: UUID) {
        guard let col = config.collections.first(where: { $0.id == id }) else { return }
        let sources = col.sources
        Task {
            let icons = await Self.resolveIcons(sources: sources)
            let capped = Array(icons.prefix(IconLibraryConfig.maxIconsPerCollection))
            resolved[id] = capped
            for icon in capped where thumbnails[icon.id] == nil {
                if let img = NSImage(contentsOf: icon.url) {
                    thumbnails[icon.id] = img
                }
            }
        }
    }

    nonisolated private static func resolveIcons(sources: [IconSourceConfig]) async -> [ResolvedIcon] {
        var seen = Set<String>()
        var result: [ResolvedIcon] = []

        for src in sources {
            let url = URL(fileURLWithPath: src.path)
            if src.isFolder {
                guard let items = try? FileManager.default.contentsOfDirectory(
                    at: url, includingPropertiesForKeys: nil, options: .skipsHiddenFiles
                ) else { continue }
                for f in items.sorted(by: { $0.lastPathComponent < $1.lastPathComponent })
                where ["icns", "png"].contains(f.pathExtension.lowercased()) {
                    guard seen.insert(f.path).inserted else { continue }
                    result.append(ResolvedIcon(id: f.path, url: f,
                        name: f.deletingPathExtension().lastPathComponent))
                }
            } else {
                guard ["icns", "png"].contains(url.pathExtension.lowercased()),
                      FileManager.default.fileExists(atPath: url.path),
                      seen.insert(url.path).inserted else { continue }
                result.append(ResolvedIcon(id: url.path, url: url,
                    name: url.deletingPathExtension().lastPathComponent))
            }
        }
        return result
    }

    // MARK: Mutations

    func addCollection(name: String) {
        guard config.collections.count < IconLibraryConfig.maxCollections else { return }
        config.collections.append(IconCollectionConfig(name: name))
        persist()
    }

    func removeCollection(id: UUID) {
        config.collections.removeAll { $0.id == id }
        resolved[id] = nil
        expandedIDs.remove(id)
        persist()
    }

    func renameCollection(id: UUID, to name: String) {
        guard let i = config.collections.firstIndex(where: { $0.id == id }) else { return }
        config.collections[i].name = name
        persist()
    }

    func addSource(to collectionID: UUID, path: String, isFolder: Bool) {
        guard let i = config.collections.firstIndex(where: { $0.id == collectionID }) else { return }
        config.collections[i].sources.append(IconSourceConfig(path: path, isFolder: isFolder))
        invalidate(collectionID)
        persist()
    }

    func removeSource(collectionID: UUID, sourceID: UUID) {
        guard let i = config.collections.firstIndex(where: { $0.id == collectionID }) else { return }
        config.collections[i].sources.removeAll { $0.id == sourceID }
        invalidate(collectionID)
        persist()
    }

    private func invalidate(_ id: UUID) {
        resolved[id] = nil
        if expandedIDs.contains(id) { reload(id) }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(config) else { return }
        UserDefaults.standard.set(data, forKey: Self.udKey)
    }
}
