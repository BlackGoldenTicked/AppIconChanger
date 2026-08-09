import AppKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ApplicationStore
    @EnvironmentObject private var scheduleStore: IconScheduleStore
    @EnvironmentObject private var libraryStore: IconLibraryStore
    @EnvironmentObject private var strings: Strings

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
                    Text(strings.applications)
                        .font(.headline)
                    Text(strings.visibleCount(store.filteredApplications.count))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()

                languagePicker

                Button {
                    scheduleStore.showingSchedule = true
                } label: {
                    Image(systemName: "calendar.badge.clock")
                }
                .help(strings.weeklySchedule)

                Button {
                    store.scanApplications()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .help(strings.rescanApps)
                .disabled(store.isWorking)
            }
            .padding(16)

            List(store.filteredApplications, selection: $store.selectedApplication) { app in
                ApplicationRow(app: app)
                    .tag(app)
            }
            .listStyle(.sidebar)
            .searchable(text: $store.searchText, prompt: strings.searchApps)
        }
        .navigationSplitViewColumnWidth(min: 300, ideal: 360)
        .sheet(isPresented: $scheduleStore.showingSchedule) {
            IconScheduleView()
                .environmentObject(scheduleStore)
                .environmentObject(store)
                .environmentObject(libraryStore)
                .environmentObject(strings)
        }
    }

    private var languagePicker: some View {
        Button {
            let allLangs = AppLanguage.allCases
            let idx = allLangs.firstIndex(of: strings.language) ?? 0
            strings.language = allLangs[(idx + 1) % allLangs.count]
        } label: {
            HStack(spacing: 3) {
                Image(systemName: "globe")
                Text(strings.language.displayName)
                    .font(.caption2)
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .help(strings.language_)
    }

    private var detail: some View {
        ZStack {
            if let app = store.selectedApplication {
                ApplicationDetail(app: app)
            } else {
                ContentUnavailableView(
                    strings.noAppSelected,
                    systemImage: "app.badge",
                    description: Text(strings.selectAppHint)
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
    @EnvironmentObject private var strings: Strings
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
                .environmentObject(strings)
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
                        Label(strings.searchIconsOnWeb(app.name), systemImage: "arrow.up.right.square")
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
            Label(strings.replacementIcon, systemImage: "photo.badge.plus")
                .font(.headline)

            HStack(spacing: 14) {
                IconTransitionView(appID: app.id, originalIcon: app.icon, newIconURL: store.selectedIconURL)

                VStack(alignment: .leading, spacing: 8) {
                    Text(store.selectedIconURL?.lastPathComponent ?? strings.noIconSelected)
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                    Text(store.selectedIconURL?.path ?? strings.chooseIconHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .textSelection(.enabled)

                    Button {
                        store.chooseIcon()
                    } label: {
                        Label(strings.chooseIcon, systemImage: "folder")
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
                Label(strings.applyIcon, systemImage: "checkmark.circle")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(store.selectedIconURL == nil || store.isWorking)

            Button {
                store.restoreOriginalIcon()
            } label: {
                Label(strings.restoreOriginal, systemImage: "arrow.uturn.backward")
            }
            .controlSize(.large)
            .disabled(store.isWorking)

            Button {
                store.revealSelectedApplication()
            } label: {
                Label(strings.showInFinder, systemImage: "finder")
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
                    Text(strings.weeklySchedule)
                        .font(.subheadline.weight(.medium))
                    Text(scheduleStore.schedules.contains(where: { $0.appPath == app.path })
                         ? strings.scheduleConfigured
                         : strings.scheduleSetupHint)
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
                Text(strings.path).foregroundStyle(.secondary)
                Text(app.path).textSelection(.enabled)
            }
            GridRow {
                Text(strings.bundleID).foregroundStyle(.secondary)
                Text(app.displayIdentifier).textSelection(.enabled)
            }
            GridRow {
                Text(strings.version).foregroundStyle(.secondary)
                Text(app.displayVersion).textSelection(.enabled)
            }
        }
        .font(.callout)
    }
}
