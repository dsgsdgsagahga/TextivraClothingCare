import SwiftUI
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        BrowserRotation.allowed
    }
}

@MainActor
enum BrowserRotation {
    static var allowed: UIInterfaceOrientationMask = .portrait

    static func setVisible(_ visible: Bool) {
        allowed = visible ? .allButUpsideDown : .portrait
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows {
                var controller = window.rootViewController
                while let current = controller {
                    current.setNeedsUpdateOfSupportedInterfaceOrientations()
                    controller = current.presentedViewController
                }
            }
            if !visible {
                scene.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait))
            }
        }
    }
}

@main
struct TextivraApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store = ClosetStore()
    @State private var navigation = Navigation()
    @StateObject private var startup = StartupViewModel.live()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                switch startup.route {
                case .loading:
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                        .task { await startup.start() }
                case .game:
                    ContentView()
                case .content(let address):
                    BrowserScreen(mode: .automatic(address), exit: startup.openGame)
                }
            }
                .environment(store)
                .environment(navigation)
                .environment(\.locale, Locale(identifier: "en_US"))
                .environment(\.layoutDirection, .leftToRight)
                .preferredColorScheme(.light)
                .tint(.forest)
                .statusBarHidden(true)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .background { ContentSession.shared.saveForBackground() }
                }
        }
    }
}
