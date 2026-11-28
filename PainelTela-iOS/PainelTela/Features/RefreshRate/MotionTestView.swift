import SwiftUI
import UIKit
import QuartzCore

struct FrameStats: Equatable {
    var fps: Double = 0
    var frameTimeMs: Double = 0
}

/// Teste de fluidez: um bloco atravessa a tela movido por um `CADisplayLink` na taxa escolhida.
/// Os "fantasmas" mostram as posições dos quadros anteriores — quanto mais Hz, mais juntos ficam.
struct MotionTestView: UIViewRepresentable {
    /// 0 = máximo que a tela suporta.
    var targetFPS: Int
    /// Velocidade em pontos por segundo.
    var speed: Double
    var onMeasure: (FrameStats) -> Void

    func makeUIView(context: Context) -> MotionTestUIView {
        let view = MotionTestUIView()
        view.onMeasure = onMeasure
        view.speed = CGFloat(speed)
        view.targetFPS = targetFPS
        return view
    }

    func updateUIView(_ view: MotionTestUIView, context: Context) {
        view.onMeasure = onMeasure
        view.speed = CGFloat(speed)
        view.targetFPS = targetFPS
    }

    static func dismantleUIView(_ view: MotionTestUIView, coordinator: ()) {
        view.stop()
    }
}

final class MotionTestUIView: UIView {
    var targetFPS = 0 {
        didSet { if oldValue != targetFPS { applyFrameRate() } }
    }
    var speed: CGFloat = 900
    var onMeasure: ((FrameStats) -> Void)?

    private var link: CADisplayLink?
    private let block = CALayer()
    private var ghosts: [CALayer] = []
    private var history: [CGFloat] = []
    private let grid = CAShapeLayer()
    private let blockSize = CGSize(width: 40, height: 40)

    private var position: CGFloat = 0
    private var lastTimestamp: CFTimeInterval = 0
    private var windowStart: CFTimeInterval = 0
    private var framesInWindow = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        clipsToBounds = true
        layer.cornerRadius = 12

        grid.strokeColor = UIColor(white: 1, alpha: 0.08).cgColor
        grid.lineWidth = 1
        layer.addSublayer(grid)

        let accent = UIColor(red: 0.47, green: 0.83, blue: 0.22, alpha: 1)
        for index in 0..<5 {
            let ghost = CALayer()
            ghost.backgroundColor = accent.withAlphaComponent(0.45 - CGFloat(index) * 0.08).cgColor
            ghost.cornerRadius = 8
            ghost.isHidden = true
            layer.addSublayer(ghost)
            ghosts.append(ghost)
        }
        block.backgroundColor = accent.cgColor
        block.cornerRadius = 8
        layer.addSublayer(block)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) não é suportado")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        grid.frame = bounds
        let path = UIBezierPath()
        var x: CGFloat = 0
        while x <= bounds.width {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: bounds.height))
            x += 24
        }
        grid.path = path.cgPath
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { start() } else { stop() }
    }

    func start() {
        guard link == nil else { return }
        let displayLink = CADisplayLink(target: self, selector: #selector(step(_:)))
        link = displayLink
        applyFrameRate()
        displayLink.add(to: .main, forMode: .common)
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    private func applyFrameRate() {
        guard let link else { return }
        let maxFPS = Float(window?.windowScene?.screen.maximumFramesPerSecond ?? 60)
        if targetFPS <= 0 {
            link.preferredFrameRateRange = CAFrameRateRange(minimum: maxFPS * 0.66, maximum: maxFPS, preferred: maxFPS)
        } else {
            let fps = min(Float(targetFPS), maxFPS)
            link.preferredFrameRateRange = CAFrameRateRange(minimum: fps, maximum: fps, preferred: fps)
        }
        lastTimestamp = 0
        framesInWindow = 0
        history.removeAll()
    }

    @objc private func step(_ link: CADisplayLink) {
        let now = link.timestamp
        guard lastTimestamp > 0 else {
            lastTimestamp = now
            windowStart = now
            return
        }
        let delta = min(now - lastTimestamp, 0.1)
        lastTimestamp = now

        let travel = bounds.width + blockSize.width
        guard travel > blockSize.width else { return }
        position += speed * CGFloat(delta)
        if position > travel { position = position.truncatingRemainder(dividingBy: travel) }

        history.insert(position, at: 0)
        if history.count > ghosts.count + 1 { history.removeLast() }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let y = (bounds.height - blockSize.height) / 2
        block.frame = CGRect(origin: CGPoint(x: position - blockSize.width, y: y), size: blockSize)
        for (index, ghost) in ghosts.enumerated() {
            let historyIndex = index + 1
            if historyIndex < history.count, history[historyIndex] <= position {
                ghost.isHidden = false
                ghost.frame = CGRect(origin: CGPoint(x: history[historyIndex] - blockSize.width, y: y), size: blockSize)
            } else {
                ghost.isHidden = true
            }
        }
        CATransaction.commit()

        framesInWindow += 1
        let elapsed = now - windowStart
        if elapsed >= 0.5 {
            let fps = Double(framesInWindow) / elapsed
            onMeasure?(FrameStats(fps: fps, frameTimeMs: 1000 / fps))
            framesInWindow = 0
            windowStart = now
        }
    }
}
