import SwiftUI

@main
struct MisoApp: App {
    @StateObject private var appStore = ApplicationStore()
    @StateObject private var libraryStore = IconLibraryStore()
    @StateObject private var scheduleStore = IconScheduleStore()
    @StateObject private var strings = Strings.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appStore)
                .environmentObject(libraryStore)
                .environmentObject(scheduleStore)
                .environmentObject(strings)
                .frame(minWidth: 980, minHeight: 640)
                .onAppear {
                    scheduleStore.checkAndApply()
                    scheduleStore.startTimer()
                }
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}

