import AppKit
import Foundation

// MARK: - Weekday

enum Weekday: Int, Codable, CaseIterable, Comparable {
    case monday = 1, tuesday, wednesday, thursday, friday, saturday, sunday

    var label: String {
        let zh = (UserDefaults.standard.string(forKey: "com.appicm.language") ?? "zh") == "zh"
        switch self {
        case .monday:    return zh ? "周一" : "Mon"
        case .tuesday:   return zh ? "周二" : "Tue"
        case .wednesday: return zh ? "周三" : "Wed"
        case .thursday:  return zh ? "周四" : "Thu"
        case .friday:    return zh ? "周五" : "Fri"
        case .saturday:  return zh ? "周六" : "Sat"
        case .sunday:    return zh ? "周日" : "Sun"
        }
    }

    var shortEnglish: String {
        switch self {
        case .monday:    "Mon"
        case .tuesday:   "Tue"
        case .wednesday: "Wed"
        case .thursday:  "Thu"
        case .friday:    "Fri"
        case .saturday:  "Sat"
        case .sunday:    "Sun"
        }
    }

    var isWeekend: Bool { self == .saturday || self == .sunday }

    /// Map `Calendar.component(.weekday)` (1=Sun … 7=Sat) to our enum.
    static func fromCalendar(_ calendarWeekday: Int) -> Weekday {
        switch calendarWeekday {
        case 1: return .sunday
        case 2: return .monday
        case 3: return .tuesday
        case 4: return .wednesday
        case 5: return .thursday
        case 6: return .friday
        case 7: return .saturday
        default: return .monday
        }
    }

    static func today() -> Weekday {
        let wd = Calendar.current.component(.weekday, from: Date())
        return fromCalendar(wd)
    }

    static func < (lhs: Weekday, rhs: Weekday) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Schedule config

struct IconScheduleConfig: Identifiable, Codable {
    let id: UUID
    var appPath: String
    var appName: String
    var enabled: Bool
    var slots: [Int: String]  // Weekday.rawValue → icns file path

    init(
        id: UUID = .init(),
        appPath: String,
        appName: String,
        enabled: Bool = true,
        slots: [Int: String] = [:]
    ) {
        self.id = id
        self.appPath = appPath
        self.appName = appName
        self.enabled = enabled
        self.slots = slots
    }

    func iconPath(for weekday: Weekday) -> String? {
        slots[weekday.rawValue]
    }

    mutating func setIcon(for weekday: Weekday, path: String?) {
        if let path {
            slots[weekday.rawValue] = path
        } else {
            slots.removeValue(forKey: weekday.rawValue)
        }
    }

    var configuredCount: Int { slots.count }
}

// MARK: - Persisted wrapper

private struct SchedulePersistence: Codable {
    var schedules: [IconScheduleConfig]
    var lastAppliedDate: String?
}

// MARK: - Store

@MainActor
final class IconScheduleStore: ObservableObject {
    @Published var schedules: [IconScheduleConfig] = []
    @Published private(set) var lastAppliedDate: String?
    @Published var showingSchedule = false
    @Published private(set) var applyLog: [String] = []

    /// Thumbnails cached for schedule slot icons (keyed by file path).
    @Published private(set) var slotThumbnails: [String: NSImage] = [:]

    private var timer: Timer?
    private static let udKey = "com.appicm.iconSchedule.v1"
    private static let dateFormat = "yyyy-MM-dd"

    static let maxSchedules = 20

    // MARK: Init

    init() {
        load()
    }

    // MARK: Today

    var today: Weekday { .today() }

    var todayDateString: String {
        let f = DateFormatter()
        f.dateFormat = Self.dateFormat
        return f.string(from: Date())
    }

    var enabledCount: Int { schedules.filter(\.enabled).count }

    // MARK: Check & apply

    /// Core method: for every enabled schedule, check today's slot and apply.
    func checkAndApply() {
        let todayStr = todayDateString
        guard todayStr != lastAppliedDate else { return }

        let weekday = today
        var log: [String] = []

        for schedule in schedules where schedule.enabled {
            guard let iconPath = schedule.iconPath(for: weekday) else { continue }
            let url = URL(fileURLWithPath: iconPath)
            guard FileManager.default.fileExists(atPath: iconPath),
                  let image = NSImage(contentsOf: url) else {
                log.append(L.logIconMissing(schedule.appName, iconPath))
                continue
            }
            let success = NSWorkspace.shared.setIcon(image, forFile: schedule.appPath, options: [])
            if success {
                log.append(L.logSwitched(schedule.appName, weekday.label))
            } else {
                log.append(L.logFailed(schedule.appName))
            }
        }

        lastAppliedDate = todayStr
        applyLog = log
        persist()
    }

    /// Force-apply today's icons regardless of lastAppliedDate.
    func forceApplyToday() {
        lastAppliedDate = nil
        checkAndApply()
    }

    // MARK: Timer

    func startTimer() {
        timer?.invalidate()
        // Check every 30 minutes
        timer = Timer.scheduledTimer(withTimeInterval: 1800, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.checkAndApply()
            }
        }
    }

    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: CRUD

    func addSchedule(appPath: String, appName: String) {
        guard schedules.count < Self.maxSchedules else { return }
        guard !schedules.contains(where: { $0.appPath == appPath }) else { return }
        schedules.append(IconScheduleConfig(appPath: appPath, appName: appName))
        persist()
    }

    func removeSchedule(id: UUID) {
        schedules.removeAll { $0.id == id }
        persist()
    }

    func toggleEnabled(id: UUID) {
        guard let i = schedules.firstIndex(where: { $0.id == id }) else { return }
        schedules[i].enabled.toggle()
        persist()
    }

    func setSlot(scheduleID: UUID, weekday: Weekday, iconPath: String?) {
        guard let i = schedules.firstIndex(where: { $0.id == scheduleID }) else { return }
        schedules[i].setIcon(for: weekday, path: iconPath)
        // Pre-load thumbnail
        if let path = iconPath, slotThumbnails[path] == nil {
            if let img = NSImage(contentsOf: URL(fileURLWithPath: path)) {
                slotThumbnails[path] = img
            }
        }
        persist()
    }

    func clearSlot(scheduleID: UUID, weekday: Weekday) {
        setSlot(scheduleID: scheduleID, weekday: weekday, iconPath: nil)
    }

    // MARK: Thumbnails

    func loadThumbnails() {
        for schedule in schedules {
            for (_, path) in schedule.slots {
                guard slotThumbnails[path] == nil else { continue }
                if let img = NSImage(contentsOf: URL(fileURLWithPath: path)) {
                    slotThumbnails[path] = img
                }
            }
        }
    }

    func thumbnail(for path: String) -> NSImage? {
        if let cached = slotThumbnails[path] { return cached }
        if let img = NSImage(contentsOf: URL(fileURLWithPath: path)) {
            slotThumbnails[path] = img
            return img
        }
        return nil
    }

    // MARK: Persistence

    private func persist() {
        let data = SchedulePersistence(schedules: schedules, lastAppliedDate: lastAppliedDate)
        guard let encoded = try? JSONEncoder().encode(data) else { return }
        UserDefaults.standard.set(encoded, forKey: Self.udKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.udKey),
              let decoded = try? JSONDecoder().decode(SchedulePersistence.self, from: data) else { return }
        schedules = decoded.schedules
        lastAppliedDate = decoded.lastAppliedDate
    }
}
