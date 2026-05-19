import SwiftUI

@main
struct MisoApp: App {
    @StateObject private var appStore = ApplicationStore()
    @StateObject private var libraryStore = IconLibraryStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appStore)
                .environmentObject(libraryStore)
                .frame(minWidth: 980, minHeight: 640)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}
