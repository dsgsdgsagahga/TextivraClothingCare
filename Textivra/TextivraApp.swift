import SwiftUI

@main
struct TextivraApp: App {
    @State private var store = ClosetStore()
    @State private var navigation = Navigation()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(navigation)
                .environment(\.locale, Locale(identifier: "en_US"))
                .environment(\.layoutDirection, .leftToRight)
                .preferredColorScheme(.light)
                .tint(.forest)
                .statusBarHidden(true)
        }
    }
}
