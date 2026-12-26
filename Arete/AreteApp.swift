import SwiftUI

@main
struct AreteApp: App {
    @State private var store = AreteStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(store)
                .onOpenURL { url in
                    store.handleDeepLink(url)
                }
                .task {
                    store.refreshCalendarWindow()
                }
        }
    }
}
