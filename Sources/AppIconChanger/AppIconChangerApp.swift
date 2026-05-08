import SwiftUI

@main
struct AppIconChangerApp: App {
    @StateObject private var appStore = ApplicationStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appStore)
                .frame(minWidth: 980, minHeight: 640)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}
