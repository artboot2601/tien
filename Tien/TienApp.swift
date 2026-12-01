import SwiftUI

@main
struct TienApp: App {
    @StateObject private var store = EntryStore()
    @StateObject private var settings = AppSettings()
    @StateObject private var ai = AIStore.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(settings)
                .environmentObject(ai)
                .tint(Theme.accent)
        }
    }
}
