import AppKit
import SwiftUI
import UniformTypeIdentifiers

private let iconContentTypes: [UTType] = [
    UTType(filenameExtension: "icns") ?? .data,
    .png,
]

private let iconExtensions: Set<String> = ["icns", "png"]

// MARK: - Main schedule view (presented as sheet)

struct IconScheduleView: View {
    @EnvironmentObject private var scheduleStore: IconScheduleStore
    @EnvironmentObject private var appStore: ApplicationStore
    @EnvironmentObject private var libraryStore: IconLibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var showingAppPicker = false

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            Divider()
            todayBanner
            Divider()
            scheduleList
        }
        .frame(minWidth: 700, minHeight: 520)
        .onAppear { scheduleStore.loadThumbnails() }
        .sheet(isPresented: $showingAppPicker) {
            AppPickerSheet(apps: appStore.filteredApplications) { app in
                scheduleStore.addSchedule(appPath: app.path, appName: app.name)
                showingAppPicker = false
            }
        }
    }

    // MARK: - Title bar

    private var titleBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "calendar.badge.clock")
                .font(.title2)
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 2) {
                Text(L.scheduleTitle)
                    .font(.headline)
                Text(L.scheduleSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(L.done) { dismiss() }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(.bar)
    }

    // MARK: - Today banner

    private var todayBanner: some View {
        HStack(spacing: 12) {
            TodayBadge(weekday: scheduleStore.today)

            VStack(alignment: .leading, spacing: 2) {
                Text(L.todayIs(scheduleStore.today.label))
                    .font(.subheadline.weight(.medium))
                Text(L.enabledAppsCount(scheduleStore.enabledCount))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !scheduleStore.schedules.isEmpty {
                Button {
                    scheduleStore.forceApplyToday()
                } label: {
                    Label(L.applyNow, systemImage: "arrow.triangle.2.circlepath")
                }
                .controlSize(.small)
                .buttonStyle(.bordered)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.accentColor.opacity(0.04))
    }

    // MARK: - Schedule list

    private var scheduleList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !scheduleStore.applyLog.isEmpty {
                    applyLogSection
                }

                ForEach(scheduleStore.schedules) { schedule in
                    ScheduleCard(schedule: schedule)
                }

                addButton
            }
            .padding(20)
        }
    }

    private var applyLogSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(scheduleStore.applyLog, id: \.self) { entry in
                Text(entry)
                    .font(.caption)
                    .foregroundStyle(entry.hasPrefix("✓") ? .green : entry.hasPrefix("⚠") ? .orange : .red)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    @ViewBuilder
    private var addButton: some View {
        if scheduleStore.schedules.count < IconScheduleStore.maxSchedules {
            Button {
                showingAppPicker = true
            } label: {
                Label(L.addAppSchedule, systemImage: "plus.circle")
            }
            .buttonStyle(.bordered)
        }
    }
}

// MARK: - Today badge (animated)

private struct TodayBadge: View {
    let weekday: Weekday
    @State private var glowing = false

    var body: some View {
        Text(weekday.shortEnglish)
            .font(.caption.weight(.bold).monospaced())
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: weekday.isWeekend
                                ? [.orange, .pink]
                                : [.blue, .indigo],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(
                        color: (weekday.isWeekend ? Color.orange : Color.blue).opacity(glowing ? 0.5 : 0.15),
                        radius: glowing ? 10 : 4
                    )
            )
            .onAppear {
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                    glowing = true
                }
            }
    }
}

// MARK: - Schedule card (one app)

private struct ScheduleCard: View {
    @EnvironmentObject private var scheduleStore: IconScheduleStore
    let schedule: IconScheduleConfig

    @State private var isExpanded = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            cardHeader
            if isExpanded {
                Divider().padding(.vertical, 8)
                WeekdayGrid(schedule: schedule)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .animation(.easeInOut(duration: 0.2), value: isExpanded)
    }

    private var cardHeader: some View {
        HStack(spacing: 10) {
            // App icon
            appIconView
                .frame(width: 36, height: 36)
                .cornerRadius(8)

            VStack(alignment: .leading, spacing: 2) {
                Text(schedule.appName)
                    .font(.subheadline.weight(.semibold))
                Text(L.daysConfigured(schedule.configuredCount))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { schedule.enabled },
                set: { _ in scheduleStore.toggleEnabled(id: schedule.id) }
            ))
            .toggleStyle(.switch)
            .controlSize(.small)
            .labelsHidden()

            Button {
                isExpanded.toggle()
            } label: {
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)

            Button(role: .destructive) {
                scheduleStore.removeSchedule(id: schedule.id)
            } label: {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundStyle(.red.opacity(0.7))
            }
            .buttonStyle(.plain)
            .help(L.deleteSchedule)
        }
    }

    private var appIconView: some View {
        Group {
            let icon = NSWorkspace.shared.icon(forFile: schedule.appPath)
            Image(nsImage: icon)
                .resizable()
                .scaledToFit()
        }
    }
}

// MARK: - Weekday grid (7-day row)

private struct WeekdayGrid: View {
    @EnvironmentObject private var scheduleStore: IconScheduleStore
    @EnvironmentObject private var libraryStore: IconLibraryStore
    let schedule: IconScheduleConfig

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Weekday.allCases, id: \.rawValue) { weekday in
                WeekdaySlot(
                    weekday: weekday,
                    schedule: schedule,
                    isToday: weekday == scheduleStore.today
                )
            }
        }
    }
}

// MARK: - Single weekday slot

private struct WeekdaySlot: View {
    @EnvironmentObject private var scheduleStore: IconScheduleStore
    @EnvironmentObject private var libraryStore: IconLibraryStore
    let weekday: Weekday
    let schedule: IconScheduleConfig
    let isToday: Bool

    @State private var isHovered = false
    @State private var glowing = false
    @State private var showingPicker = false
    @State private var iconAppear = false

    private var iconPath: String? { schedule.iconPath(for: weekday) }
    private var hasIcon: Bool { iconPath != nil }

    var body: some View {
        VStack(spacing: 6) {
            slotBox
            dayLabel
        }
        .onAppear {
            if isToday {
                withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                    glowing = true
                }
            }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7).delay(Double(weekday.rawValue) * 0.04)) {
                iconAppear = true
            }
        }
    }

    private var slotBox: some View {
        Button {
            showingPicker = true
        } label: {
            ZStack {
                slotBackground
                slotContent
            }
            .frame(width: 72, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(slotBorder)
            .shadow(
                color: isToday
                    ? Color.accentColor.opacity(glowing ? 0.35 : 0.1)
                    : Color.clear,
                radius: isToday ? (glowing ? 10 : 4) : 0
            )
            .scaleEffect(isHovered ? 1.06 : 1.0)
            .animation(.easeOut(duration: 0.15), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .popover(isPresented: $showingPicker) {
            SlotPickerPopover(schedule: schedule, weekday: weekday)
                .environmentObject(scheduleStore)
                .environmentObject(libraryStore)
        }
    }

    private var slotBackground: some View {
        Group {
            if hasIcon {
                RoundedRectangle(cornerRadius: 10)
                    .fill(isToday
                        ? Color.accentColor.opacity(0.08)
                        : Color(nsColor: .controlBackgroundColor))
            } else {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.5))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                            .foregroundStyle(Color.secondary.opacity(0.3))
                    )
            }
        }
    }

    @ViewBuilder
    private var slotContent: some View {
        if let path = iconPath {
            ZStack(alignment: .topTrailing) {
                if let img = scheduleStore.thumbnail(for: path) {
                    Image(nsImage: img)
                        .resizable()
                        .scaledToFit()
                        .padding(10)
                        .scaleEffect(iconAppear ? 1.0 : 0.3)
                        .opacity(iconAppear ? 1.0 : 0)
                } else {
                    ProgressView()
                        .controlSize(.small)
                }

                if isHovered {
                    Button {
                        scheduleStore.clearSlot(scheduleID: schedule.id, weekday: weekday)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.white)
                            .background(Circle().fill(.red.opacity(0.8)))
                    }
                    .buttonStyle(.plain)
                    .offset(x: 3, y: -3)
                    .transition(.scale.combined(with: .opacity))
                }
            }
        } else {
            Image(systemName: "plus")
                .font(.title3)
                .foregroundStyle(.secondary.opacity(0.5))
        }
    }

    private var slotBorder: some View {
        RoundedRectangle(cornerRadius: 10)
            .strokeBorder(
                isToday
                    ? Color.accentColor.opacity(isHovered ? 0.8 : 0.5)
                    : (isHovered
                        ? Color.accentColor.opacity(0.3)
                        : Color.secondary.opacity(hasIcon ? 0.15 : 0)),
                lineWidth: isToday ? 2 : 1
            )
    }

    private var dayLabel: some View {
        VStack(spacing: 1) {
            Text(weekday.label)
                .font(.caption2.weight(isToday ? .bold : .medium))
                .foregroundStyle(isToday ? .primary : .secondary)
            if isToday {
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: 4, height: 4)
            }
        }
    }
}

// MARK: - Slot picker popover

private struct SlotPickerPopover: View {
    @EnvironmentObject private var scheduleStore: IconScheduleStore
    @EnvironmentObject private var libraryStore: IconLibraryStore
    @Environment(\.dismiss) private var dismiss
    let schedule: IconScheduleConfig
    let weekday: Weekday

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L.selectDayIcon(weekday.label))
                .font(.subheadline.weight(.medium))

            // Quick pick from library
            libraryQuickPick

            Divider()

            // Pick from file system
            Button {
                pickFromFileSystem()
            } label: {
                Label(L.pickFromFile, systemImage: "folder")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            if schedule.iconPath(for: weekday) != nil {
                Button(role: .destructive) {
                    scheduleStore.clearSlot(scheduleID: schedule.id, weekday: weekday)
                    dismiss()
                } label: {
                    Label(L.removeIcon, systemImage: "trash")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 300)
    }

    @ViewBuilder
    private var libraryQuickPick: some View {
        let allIcons = libraryStore.resolved.values.flatMap { $0 }
        if allIcons.isEmpty {
            Text(L.libraryEmpty)
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(allIcons.prefix(20)), id: \.id) { icon in
                        Button {
                            scheduleStore.setSlot(scheduleID: schedule.id, weekday: weekday, iconPath: icon.url.path)
                            dismiss()
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color(nsColor: .controlBackgroundColor))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .strokeBorder(Color.secondary.opacity(0.2))
                                    )
                                if let img = libraryStore.thumbnails[icon.id] {
                                    Image(nsImage: img)
                                        .resizable()
                                        .scaledToFit()
                                        .padding(5)
                                }
                            }
                            .frame(width: 40, height: 40)
                        }
                        .buttonStyle(.plain)
                        .help(icon.name)
                    }
                }
            }
            .frame(maxHeight: 46)
        }
    }

    private func pickFromFileSystem() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = iconContentTypes
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.message = L.pickFileForDay(weekday.label)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        scheduleStore.setSlot(scheduleID: schedule.id, weekday: weekday, iconPath: url.path)
        dismiss()
    }
}

// MARK: - App picker sheet

struct AppPickerSheet: View {
    let apps: [ApplicationInfo]
    let onSelect: (ApplicationInfo) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    private var filtered: [ApplicationInfo] {
        guard !search.isEmpty else { return apps }
        return apps.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(L.selectApp)
                    .font(.headline)
                Spacer()
                Button(L.cancel) { dismiss() }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.bar)

            Divider()

            TextField(L.searchApp, text: $search)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

            List(filtered) { app in
                Button {
                    onSelect(app)
                } label: {
                    HStack(spacing: 10) {
                        Image(nsImage: app.icon)
                            .resizable()
                            .frame(width: 28, height: 28)
                            .cornerRadius(6)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(app.name)
                                .font(.body)
                            Text(app.displayIdentifier)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.vertical, 2)
            }
            .listStyle(.plain)
        }
        .frame(width: 400, height: 480)
    }
}
