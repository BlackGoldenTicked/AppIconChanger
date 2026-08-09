import Foundation

// MARK: - Language

enum AppLanguage: String, CaseIterable {
    case english = "en"
    case chinese = "zh"

    var displayName: String {
        switch self {
        case .english: "English"
        case .chinese: "中文"
        }
    }
}

// MARK: - Global accessor

@MainActor
var L: Strings { Strings.shared }

// MARK: - Strings table

@MainActor
final class Strings: ObservableObject {
    static let shared = Strings()

    @Published var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "com.appicm.language") }
    }

    private init() {
        let raw = UserDefaults.standard.string(forKey: "com.appicm.language") ?? "zh"
        language = AppLanguage(rawValue: raw) ?? .chinese
    }

    private var zh: Bool { language == .chinese }

    // MARK: - Common

    var done: String { zh ? "完成" : "Done" }
    var cancel: String { zh ? "取消" : "Cancel" }
    var save: String { zh ? "保存" : "Save" }
    var add: String { zh ? "添加" : "Add" }
    var delete: String { zh ? "删除" : "Delete" }
    var search: String { zh ? "搜索" : "Search" }
    var language_: String { zh ? "语言" : "Language" }

    // MARK: - Sidebar

    var applications: String { zh ? "应用程序" : "Applications" }
    func visibleCount(_ n: Int) -> String { zh ? "\(n) 个可见" : "\(n) visible" }
    var rescanApps: String { zh ? "重新扫描应用" : "Rescan applications" }
    var weeklySchedule: String { zh ? "每周图标日程" : "Weekly Icon Schedule" }
    var noAppSelected: String { zh ? "未选择应用" : "No Application Selected" }
    var selectAppHint: String { zh ? "从侧边栏选择一个应用。" : "Select an application from the sidebar." }
    var searchApps: String { zh ? "搜索应用" : "Search apps" }

    // MARK: - App detail

    func searchIconsOnWeb(_ name: String) -> String {
        zh ? "在 macosicons.com 搜索图标" : "Search icons on macosicons.com"
    }
    var replacementIcon: String { zh ? "替换图标" : "Replacement Icon" }
    var noIconSelected: String { zh ? "未选择 .icns 文件" : "No icon file selected" }
    var chooseIconHint: String { zh ? "选择一个图标文件作为此应用的 Finder 图标。" : "Choose an icon file to apply as this app's Finder icon." }
    var chooseIcon: String { zh ? "选择图标" : "Choose Icon" }
    var applyIcon: String { zh ? "应用图标" : "Apply Icon" }
    var restoreOriginal: String { zh ? "恢复原始" : "Restore Original" }
    var showInFinder: String { zh ? "在 Finder 中显示" : "Show in Finder" }
    var path: String { zh ? "路径" : "Path" }
    var bundleID: String { zh ? "Bundle ID" : "Bundle ID" }
    var version: String { zh ? "版本" : "Version" }

    // MARK: - Schedule shortcut

    var scheduleConfigured: String { zh ? "已配置 — 点击管理" : "Configured — click to manage" }
    var scheduleSetupHint: String { zh ? "为此应用设置每天自动切换图标" : "Set up daily auto icon switching for this app" }

    // MARK: - Status messages

    var ready: String { zh ? "就绪" : "Ready" }
    var scanning: String { zh ? "扫描中…" : "Scanning…" }
    func foundApps(_ n: Int) -> String { zh ? "找到 \(n) 个应用" : "Found \(n) applications" }
    var loadIconFailed: String { zh ? "加载图标文件失败" : "Failed to load icon file" }
    var applyingIcon: String { zh ? "正在应用图标…" : "Applying icon…" }
    func applySuccess(_ name: String) -> String {
        zh ? "图标已应用 — 重新启动 \(name) 以查看更改" : "Icon applied — relaunch \(name) to see changes"
    }
    func applyFailed(_ name: String) -> String {
        zh ? "失败 — 请检查 \(name) 的写入权限" : "Failed — check write permissions for \(name)"
    }
    var restoringIcon: String { zh ? "正在恢复图标…" : "Restoring icon…" }
    var restoreSuccess: String { zh ? "图标已恢复" : "Icon restored" }
    var restoreFailed: String { zh ? "恢复图标失败" : "Failed to restore icon" }

    // MARK: - Icon library

    var iconLibrary: String { zh ? "图标库" : "Icon Library" }
    var manageLibrary: String { zh ? "管理图标库" : "Manage Icon Library" }
    var noCollections: String { zh ? "没有收藏夹 — 点击右上角管理按钮添加" : "No collections — click manage to add one" }
    var noIcons: String { zh ? "没有图标 — 在管理页面添加来源" : "No icons — add sources in manage view" }
    func maxCollectionsHint(_ max: Int, _ maxIcons: Int) -> String {
        zh ? "最多 \(max) 个收藏夹，每个最多 \(maxIcons) 个图标" : "Up to \(max) collections, \(maxIcons) icons each"
    }
    var collectionName: String { zh ? "收藏夹名称" : "Collection name" }
    var newCollection: String { zh ? "新建收藏夹" : "New Collection" }
    func maxCollectionsReached(_ max: Int) -> String {
        zh ? "已达到最多 \(max) 个收藏夹" : "Maximum \(max) collections reached"
    }
    var nameField: String { zh ? "名称" : "Name" }
    var deleteCollection: String { zh ? "删除此收藏夹" : "Delete this collection" }
    var noSources: String { zh ? "暂无来源 — 添加文件夹或图标文件" : "No sources — add a folder or icon files" }
    var addFolder: String { zh ? "添加文件夹" : "Add Folder" }
    var addFile: String { zh ? "添加文件" : "Add File" }
    var pickFolderMessage: String { zh ? "选择包含图标文件的文件夹" : "Choose a folder containing icon files" }
    var pickFileMessage: String { zh ? "选择图标文件" : "Choose icon files" }
    var defaultCollectionName: String { zh ? "默认" : "Default" }

    // MARK: - Schedule view

    var scheduleTitle: String { zh ? "每周图标日程" : "Weekly Icon Schedule" }
    var scheduleSubtitle: String { zh ? "为应用配置一周七天的自动图标切换" : "Configure automatic daily icon switching for apps" }
    func todayIs(_ day: String) -> String { zh ? "今天是\(day)" : "Today is \(day)" }
    func enabledAppsCount(_ n: Int) -> String {
        zh ? "已为 \(n) 个应用启用自动切换" : "\(n) app(s) with auto-switch enabled"
    }
    var applyNow: String { zh ? "立即应用今日图标" : "Apply Today's Icons Now" }
    var addAppSchedule: String { zh ? "添加应用日程" : "Add App Schedule" }
    func daysConfigured(_ n: Int) -> String { zh ? "\(n)/7 天已配置" : "\(n)/7 days configured" }
    var deleteSchedule: String { zh ? "删除此日程" : "Delete this schedule" }
    func selectDayIcon(_ day: String) -> String { zh ? "选择 \(day) 图标" : "Select icon for \(day)" }
    var pickFromFile: String { zh ? "从文件选择图标" : "Choose icon from file" }
    var removeIcon: String { zh ? "移除图标" : "Remove Icon" }
    var libraryEmpty: String { zh ? "图标库为空 — 请先添加图标来源" : "Library empty — add icon sources first" }
    func pickFileForDay(_ day: String) -> String {
        zh ? "选择图标文件用于\(day)" : "Choose an icon file for \(day)"
    }
    var selectApp: String { zh ? "选择应用" : "Select App" }
    var searchApp: String { zh ? "搜索应用" : "Search apps" }

    // MARK: - Schedule log

    func logIconMissing(_ app: String, _ path: String) -> String {
        zh ? "⚠ \(app): 图标文件不存在 \(path)" : "⚠ \(app): icon file missing \(path)"
    }
    func logSwitched(_ app: String, _ day: String) -> String {
        zh ? "✓ \(app): 已切换到 \(day) 图标" : "✓ \(app): switched to \(day) icon"
    }
    func logFailed(_ app: String) -> String {
        zh ? "✗ \(app): 切换失败，请检查权限" : "✗ \(app): switch failed, check permissions"
    }

    // MARK: - Weekday names

    func weekdayLabel(_ wd: Weekday) -> String {
        switch wd {
        case .monday:    zh ? "周一" : "Mon"
        case .tuesday:   zh ? "周二" : "Tue"
        case .wednesday: zh ? "周三" : "Wed"
        case .thursday:  zh ? "周四" : "Thu"
        case .friday:    zh ? "周五" : "Fri"
        case .saturday:  zh ? "周六" : "Sat"
        case .sunday:    zh ? "周日" : "Sun"
        }
    }

    func weekdayShort(_ wd: Weekday) -> String {
        switch wd {
        case .monday:    "Mon"
        case .tuesday:   "Tue"
        case .wednesday: "Wed"
        case .thursday:  "Thu"
        case .friday:    "Fri"
        case .saturday:  "Sat"
        case .sunday:    "Sun"
        }
    }
}
