import AppKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ApplicationStore
    @EnvironmentObject private var scheduleStore: IconScheduleStore
    @EnvironmentObject private var libraryStore: IconLibraryStore

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            detail
        }
        .onAppear {
            if store.applications.isEmpty {
                store.scanApplications()
            }
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "app.dashed")
                    .font(.title2)
                    .foregroundStyle(.blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Applications")
                        .font(.headline)
                    Text("\(store.filteredApplications.count) visible")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    scheduleStore.showingSchedule = true
                } label: {
                    Image(systemName: "calendar.badge.clock")
                }
                .help("每周图标日程")

                Button {
                    store.scanApplications()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Rescan applications")
                .disabled(store.isWorking)
            }
            .padding(16)

            List(store.filteredApplications, selection: $store.selectedApplication) { app in
                ApplicationRow(app: app)
                    .tag(app)
            }
            .listStyle(.sidebar)
            .searchable(text: $store.searchText, prompt: "Search apps")
        }
        .navigationSplitViewColumnWidth(min: 300, ideal: 360)
        .sheet(isPresented: $scheduleStore.showingSchedule) {
            IconScheduleView()
                .environmentObject(scheduleStore)
                .environmentObject(store)
                .environmentObject(libraryStore)
        }
    }

    private var detail: some View {
        ZStack {
            if let app = store.selectedApplication {
                ApplicationDetail(app: app)
            } else {
                ContentUnavailableView(
                    "No Application Selected",
                    systemImage: "app.badge",
                    description: Text("Select an application from the sidebar.")
                )
            }
        }
        .safeAreaInset(edge: .bottom) {
            statusBar
        }
    }

    private var statusBar: some View {
        HStack(spacing: 8) {
            if store.isWorking {
                ProgressView()
                    .controlSize(.small)
            }
            Text(store.statusMessage)
                .lineLimit(1)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .font(.caption)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

private struct ApplicationRow: View {
    let app: ApplicationInfo

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 34, height: 34)
                .cornerRadius(7)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(.body)
                    .lineLimit(1)
                Text(app.displayIdentifier)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct ApplicationDetail: View {
    @EnvironmentObject private var store: ApplicationStore
    @EnvironmentObject private var library: IconLibraryStore
    @EnvironmentObject private var scheduleStore: IconScheduleStore
    let app: ApplicationInfo

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                iconPicker
                actions
                scheduleShortcut
                iconLibrarySection
                metadata
            }
            .padding(32)
            .frame(maxWidth: 720, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $library.showingManagement) {
            IconLibraryManageView()
                .environmentObject(library)
        }
    }

    private var iconLibrarySection: some View {
        IconLibraryView { url in
            store.selectedIconURL = url
            store.applySelectedIcon()
        }
        .environmentObject(library)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 18) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 96, height: 96)
                .cornerRadius(20)
                .shadow(color: .black.opacity(0.16), radius: 10, x: 0, y: 4)

            VStack(alignment: .leading, spacing: 6) {
                Text(app.name)
                    .font(.largeTitle.weight(.semibold))
                    .lineLimit(2)
                Text(app.displayIdentifier)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                Text(app.displayVersion)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                if let url = macosIconsURL {
                    Link(destination: url) {
                        Label("Search icons on macosicons.com", systemImage: "arrow.up.right.square")
                            .font(.caption)
                    }
                }
            }
            Spacer()
        }
    }

    private var macosIconsURL: URL? {
        guard let query = app.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return URL(string: "https://macosicons.com/?query=\(query)")
    }

    private var iconPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Replacement Icon", systemImage: "photo.badge.plus")
                .font(.headline)

            HStack(spacing: 14) {
                IconTransitionView(appID: app.id, originalIcon: app.icon, newIconURL: store.selectedIconURL)

                VStack(alignment: .leading, spacing: 8) {
                    Text(store.selectedIconURL?.lastPathComponent ?? "No .icns file selected")
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                    Text(store.selectedIconURL?.path ?? "Choose an ICNS file to apply as this app's Finder icon.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .textSelection(.enabled)

                    Button {
                        store.chooseIcon()
                    } label: {
                        Label("Choose ICNS", systemImage: "folder")
                    }
                    .controlSize(.large)
                }
            }
            .padding(16)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private var actions: some View {
        HStack(spacing: 12) {
            Button {
                store.applySelectedIcon()
            } label: {
                Label("Apply Icon", systemImage: "checkmark.circle")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(store.selectedIconURL == nil || store.isWorking)

            Button {
                store.restoreOriginalIcon()
            } label: {
                Label("Restore Original", systemImage: "arrow.uturn.backward")
            }
            .controlSize(.large)
            .disabled(store.isWorking)

            Button {
                store.revealSelectedApplication()
            } label: {
                Label("Show in Finder", systemImage: "finder")
            }
            .controlSize(.large)

            Spacer()
        }
    }

    private var scheduleShortcut: some View {
        Button {
            if !scheduleStore.schedules.contains(where: { $0.appPath == app.path }) {
                scheduleStore.addSchedule(appPath: app.path, appName: app.name)
            }
            scheduleStore.showingSchedule = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "calendar.badge.clock")
                    .font(.title3)
                    .foregroundStyle(.blue)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("每周图标日程")
                        .font(.subheadline.weight(.medium))
                    Text(scheduleStore.schedules.contains(where: { $0.appPath == app.path })
                         ? "已配置 — 点击管理"
                         : "为此应用设置每天自动切换图标")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(12)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    private var metadata: some View {
        Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 10) {
            GridRow {
                Text("Path").foregroundStyle(.secondary)
                Text(app.path).textSelection(.enabled)
            }
            GridRow {
                Text("Bundle ID").foregroundStyle(.secondary)
                Text(app.displayIdentifier).textSelection(.enabled)
            }
            GridRow {
                Text("Version").foregroundStyle(.secondary)
                Text(app.displayVersion).textSelection(.enabled)
            }
        }
        .font(.callout)
    }
}

