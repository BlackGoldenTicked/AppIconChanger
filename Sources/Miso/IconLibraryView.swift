import AppKit
import SwiftUI

struct IconLibraryView: View {
    @EnvironmentObject private var library: IconLibraryStore
    let onSelect: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            libraryHeader
            Divider().padding(.vertical, 8)
            collectionsBody
        }
    }

    private var libraryHeader: some View {
        HStack {
            Label(L.iconLibrary, systemImage: "photo.stack")
                .font(.headline)
            Spacer()
            Button { library.showingManagement = true } label: {
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(L.manageLibrary)
        }
    }

    private var collectionsBody: some View {
        VStack(alignment: .leading, spacing: 4) {
            if library.config.collections.isEmpty {
                Text(L.noCollections)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(library.config.collections) { col in
                    CollectionRow(collection: col, onSelect: onSelect)
                }
            }
        }
    }
}

// MARK: - Collection row

private struct CollectionRow: View {
    @EnvironmentObject private var library: IconLibraryStore
    let collection: IconCollectionConfig
    let onSelect: (URL) -> Void

    private var isExpanded: Bool { library.expandedIDs.contains(collection.id) }
    private var icons: [ResolvedIcon] { library.resolved[collection.id] ?? [] }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            rowHeader
            if isExpanded {
                rowContent
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                    .padding(.horizontal, 4)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isExpanded ? Color(nsColor: .controlBackgroundColor) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .animation(.easeInOut(duration: 0.18), value: isExpanded)
    }

    private var rowHeader: some View {
        Button {
            library.toggleExpand(collection.id)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .frame(width: 10)
                    .foregroundStyle(.secondary)
                Text(collection.displayName)
                    .font(.subheadline.weight(.medium))
                if let count = library.resolved[collection.id]?.count {
                    Text("\(count)")
                        .font(.caption2)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.secondary.opacity(0.18))
                        .clipShape(Capsule())
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var rowContent: some View {
        if library.resolved[collection.id] == nil {
            HStack { ProgressView().controlSize(.small); Spacer() }
        } else if icons.isEmpty {
            Text(L.noIcons)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.leading, 4)
        } else {
            IconGrid(icons: icons, thumbnails: library.thumbnails, onSelect: onSelect)
        }
    }
}

// MARK: - Icon grid

private struct IconGrid: View {
    let icons: [ResolvedIcon]
    let thumbnails: [String: NSImage]
    let onSelect: (URL) -> Void

    private let columns = [GridItem(.adaptive(minimum: 52, maximum: 52), spacing: 6)]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 6) {
            ForEach(icons) { icon in
                IconCell(icon: icon, image: thumbnails[icon.id], onSelect: onSelect)
            }
        }
    }
}

// MARK: - Icon cell

private struct IconCell: View {
    let icon: ResolvedIcon
    let image: NSImage?
    let onSelect: (URL) -> Void
    @State private var isHovered = false

    var body: some View {
        Button { onSelect(icon.url) } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(isHovered ? Color.accentColor.opacity(0.12) : Color(nsColor: .controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .strokeBorder(isHovered ? Color.accentColor.opacity(0.5) : Color.secondary.opacity(0.2))
                    )

                if let img = image {
                    Image(nsImage: img)
                        .resizable()
                        .scaledToFit()
                        .padding(6)
                } else {
                    ProgressView().controlSize(.mini)
                }
            }
            .frame(width: 52, height: 52)
            .scaleEffect(isHovered ? 1.08 : 1.0)
            .animation(.easeOut(duration: 0.12), value: isHovered)
        }
        .buttonStyle(.plain)
        .help(icon.name)
        .onHover { isHovered = $0 }
    }
}
