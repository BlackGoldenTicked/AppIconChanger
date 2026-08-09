import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct IconLibraryManageView: View {
    @EnvironmentObject private var library: IconLibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var addingCollection = false
    @State private var newName = ""

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(library.config.collections) { col in
                        CollectionEditor(collection: col)
                    }
                    addCollectionSection
                }
                .padding(16)
            }
        }
        .frame(minWidth: 500, minHeight: 420)
    }

    private var toolbar: some View {
        HStack {
            Text("管理图标库")
                .font(.headline)
            Spacer()
            Text("最多 \(IconLibraryConfig.maxCollections) 个收藏夹，每个最多 \(IconLibraryConfig.maxIconsPerCollection) 个图标")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("完成") { dismiss() }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.bar)
    }

    @ViewBuilder
    private var addCollectionSection: some View {
        if library.config.collections.count < IconLibraryConfig.maxCollections {
            if addingCollection {
                HStack {
                    TextField("收藏夹名称", text: $newName)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { confirmAdd() }
                    Button("添加") { confirmAdd() }
                        .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    Button("取消") { addingCollection = false; newName = "" }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                }
            } else {
                Button {
                    addingCollection = true
                } label: {
                    Label("新建收藏夹", systemImage: "folder.badge.plus")
                }
                .buttonStyle(.bordered)
            }
        } else {
            Text("已达到最多 \(IconLibraryConfig.maxCollections) 个收藏夹")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func confirmAdd() {
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        library.addCollection(name: name)
        newName = ""
        addingCollection = false
    }
}

// MARK: - Per-collection editor

private struct CollectionEditor: View {
    @EnvironmentObject private var library: IconLibraryStore
    let collection: IconCollectionConfig
    @State private var editingName = false
    @State private var draftName = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            sourcesList
            addSourceButtons
        }
        .padding(12)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var header: some View {
        HStack(spacing: 8) {
            if editingName {
                TextField("名称", text: $draftName)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 200)
                    .onSubmit { saveName() }
                Button("保存") { saveName() }.controlSize(.small)
                Button("取消") { editingName = false }.buttonStyle(.plain).foregroundStyle(.secondary)
            } else {
                Text(collection.name).font(.subheadline.weight(.semibold))
                Button {
                    draftName = collection.name
                    editingName = true
                } label: {
                    Image(systemName: "pencil").font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
            Spacer()
            if library.config.collections.count > 1 {
                Button(role: .destructive) {
                    library.removeCollection(id: collection.id)
                } label: {
                    Image(systemName: "trash").font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.red.opacity(0.8))
                .help("删除此收藏夹")
            }
        }
    }

    @ViewBuilder
    private var sourcesList: some View {
        if collection.sources.isEmpty {
            Text("暂无来源 — 添加文件夹或单个 .icns 文件")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.leading, 2)
        } else {
            VStack(spacing: 4) {
                ForEach(collection.sources) { src in
                    SourceRow(source: src, collectionID: collection.id)
                }
            }
        }
    }

    private var addSourceButtons: some View {
        HStack(spacing: 8) {
            Button {
                pickFolder()
            } label: {
                Label("添加文件夹", systemImage: "folder")
            }
            .controlSize(.small)
            .buttonStyle(.bordered)

            Button {
                pickFiles()
            } label: {
                Label("添加文件", systemImage: "doc")
            }
            .controlSize(.small)
            .buttonStyle(.bordered)
        }
    }

    private func saveName() {
        let name = draftName.trimmingCharacters(in: .whitespaces)
        if !name.isEmpty { library.renameCollection(id: collection.id, to: name) }
        editingName = false
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "选择包含 .icns 文件的文件夹"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        library.addSource(to: collection.id, path: url.path, isFolder: true)
    }

    private func pickFiles() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [
            UTType(filenameExtension: "icns") ?? .data,
            .png,
        ]
        panel.message = "选择 .icns 图标文件"
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            library.addSource(to: collection.id, path: url.path, isFolder: false)
        }
    }
}

// MARK: - Source row

private struct SourceRow: View {
    @EnvironmentObject private var library: IconLibraryStore
    let source: IconSourceConfig
    let collectionID: UUID
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: source.isFolder ? "folder.fill" : "doc.fill")
                .font(.caption)
                .foregroundStyle(source.isFolder ? .yellow : .blue)
                .frame(width: 14)
            Text(source.path)
                .font(.caption)
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundColor(
                    FileManager.default.fileExists(atPath: source.path) ? .primary : .red
                )
            Spacer()
            Button {
                library.removeSource(collectionID: collectionID, sourceID: source.id)
            } label: {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .opacity(isHovered ? 1 : 0)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(nsColor: .windowBackgroundColor).opacity(0.7))
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .onHover { isHovered = $0 }
    }
}
