import SwiftUI

@main
struct MisoApp: App {
    @StateObject private var appStore = ApplicationStore()
    @StateObject private var libraryStore = IconLibraryStore()
    @StateObject private var scheduleStore = IconScheduleStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appStore)
                .environmentObject(libraryStore)
                .environmentObject(scheduleStore)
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

