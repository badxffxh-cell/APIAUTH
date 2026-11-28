import SwiftUI
import UIKit

@main
struct PainelTelaApp: App {
    @State private var monitor = DisplayMonitor()
    @State private var profiles = ProfileStore()
    @AppStorage("keepAwake") private var keepAwake = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(monitor)
                .environment(profiles)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
                .onOpenURL { url in
                    profiles.handleCallback(url)
                    monitor.refresh()
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { monitor.refresh() }
                    UIApplication.shared.isIdleTimerDisabled = keepAwake && phase == .active
                }
                .onChange(of: keepAwake) { _, value in
                    UIApplication.shared.isIdleTimerDisabled = value
                }
        }
    }
}
