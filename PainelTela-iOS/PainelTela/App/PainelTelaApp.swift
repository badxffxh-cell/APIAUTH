import SwiftUI
import UIKit

@main
struct PainelTelaApp: App {
    @State private var monitor = DisplayMonitor()
    @State private var profiles = ProfileStore()
    @State private var hzLock = RefreshRateLock()
    @AppStorage("keepAwake") private var keepAwake = false
    @AppStorage("lockMaxHz") private var lockMaxHz = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(monitor)
                .environment(profiles)
                .environment(hzLock)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
                .onOpenURL { url in
                    profiles.handleCallback(url)
                    monitor.refresh()
                }
                .onChange(of: scenePhase, initial: true) { _, phase in
                    let active = phase == .active
                    if active { monitor.refresh() }
                    UIApplication.shared.isIdleTimerDisabled = keepAwake && active
                    hzLock.setEnabled(lockMaxHz && active)
                }
                .onChange(of: keepAwake) { _, value in
                    UIApplication.shared.isIdleTimerDisabled = value && scenePhase == .active
                }
                .onChange(of: lockMaxHz) { _, value in
                    hzLock.setEnabled(value && scenePhase == .active)
                }
        }
    }
}
