import UIKit
import QuartzCore
import Observation

/// "Hz extremo": mantém um `CADisplayLink` pedindo a taxa máxima da tela enquanto o app está aberto,
/// e mede quantos Hz a tela está realmente entregando (contagem de vsyncs, nada estimado).
@MainActor
@Observable
final class RefreshRateLock {
    private(set) var isRunning = false
    private(set) var measuredHz: Double = 0

    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var proxy: DisplayLinkProxy?
    @ObservationIgnored private var windowStart: CFTimeInterval = 0
    @ObservationIgnored private var frames = 0

    var frameTimeMs: Double { measuredHz > 0 ? 1000 / measuredHz : 0 }

    func setEnabled(_ enabled: Bool) {
        if enabled { start() } else { stop() }
    }

    private func start() {
        guard link == nil else { return }
        let proxy = DisplayLinkProxy { [weak self] link in
            MainActor.assumeIsolated { self?.tick(link) }
        }
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.tick(_:)))
        let maxFPS = Float(DisplayMonitor.screen.maximumFramesPerSecond)
        link.preferredFrameRateRange = CAFrameRateRange(minimum: min(80, maxFPS), maximum: maxFPS, preferred: maxFPS)
        link.add(to: .main, forMode: .common)
        self.proxy = proxy
        self.link = link
        windowStart = 0
        frames = 0
        isRunning = true
    }

    private func stop() {
        link?.invalidate()
        link = nil
        proxy = nil
        isRunning = false
        measuredHz = 0
    }

    private func tick(_ link: CADisplayLink) {
        guard windowStart > 0 else {
            windowStart = link.timestamp
            frames = 0
            return
        }
        frames += 1
        let elapsed = link.timestamp - windowStart
        if elapsed >= 0.5 {
            measuredHz = Double(frames) / elapsed
            frames = 0
            windowStart = link.timestamp
        }
    }
}

/// Alvo Objective-C do display link (evita ciclo de retenção com o objeto observável).
private final class DisplayLinkProxy: NSObject {
    private let handler: (CADisplayLink) -> Void

    init(handler: @escaping (CADisplayLink) -> Void) {
        self.handler = handler
        super.init()
    }

    @objc func tick(_ link: CADisplayLink) {
        handler(link)
    }
}
