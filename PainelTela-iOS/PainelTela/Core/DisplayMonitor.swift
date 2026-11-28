import SwiftUI
import UIKit
import Observation

/// Lê, em tempo real, tudo o que as APIs públicas do iOS expõem sobre a tela,
/// energia e preferências de movimento. Atualiza sozinho quando o sistema avisa mudanças.
@MainActor
@Observable
final class DisplayMonitor {
    // Tela
    private(set) var maxFPS = 60
    private(set) var brightness = 0.5
    private(set) var nativeResolution = CGSize.zero
    private(set) var pointSize = CGSize.zero
    private(set) var scale: CGFloat = 1
    private(set) var nativeScale: CGFloat = 1
    private(set) var gamut = UIDisplayGamut.unspecified
    private(set) var potentialEDR = 1.0
    private(set) var currentEDR = 1.0
    private(set) var isDarkMode = false
    private(set) var contentSize = UIContentSizeCategory.large

    // Energia
    private(set) var lowPowerMode = false
    private(set) var thermalState = ProcessInfo.ThermalState.nominal

    // Acessibilidade / movimento
    private(set) var reduceMotion = false
    private(set) var crossFade = false
    private(set) var reduceTransparency = false
    private(set) var increaseContrast = false
    private(set) var invertColors = false
    private(set) var grayscale = false
    private(set) var boldText = false
    private(set) var videoAutoplay = true

    let device: DeviceInfo

    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init() {
        device = DeviceInfo.current
        refresh()
        let names: [Notification.Name] = [
            UIScreen.brightnessDidChangeNotification,
            UIScreen.modeDidChangeNotification,
            .NSProcessInfoPowerStateDidChange,
            ProcessInfo.thermalStateDidChangeNotification,
            UIAccessibility.reduceMotionStatusDidChangeNotification,
            UIAccessibility.prefersCrossFadeTransitionsStatusDidChange,
            UIAccessibility.reduceTransparencyStatusDidChangeNotification,
            UIAccessibility.darkerSystemColorsStatusDidChangeNotification,
            UIAccessibility.invertColorsStatusDidChangeNotification,
            UIAccessibility.grayscaleStatusDidChangeNotification,
            UIAccessibility.boldTextStatusDidChangeNotification,
            UIAccessibility.videoAutoplayStatusDidChangeNotification,
            UIContentSizeCategory.didChangeNotification,
            UIApplication.didBecomeActiveNotification,
        ]
        for name in names {
            let token = NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
            observers.append(token)
        }
    }

    /// Tela da cena ativa (substitui o antigo `UIScreen.main`).
    static var screen: UIScreen {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        return scene?.screen ?? UIScreen.main
    }

    func refresh() {
        let screen = Self.screen
        maxFPS = screen.maximumFramesPerSecond
        brightness = Double(screen.brightness)
        nativeResolution = screen.nativeBounds.size
        pointSize = screen.bounds.size
        scale = screen.scale
        nativeScale = screen.nativeScale
        potentialEDR = Double(screen.potentialEDRHeadroom)
        currentEDR = Double(screen.currentEDRHeadroom)

        let traits = screen.traitCollection
        gamut = traits.displayGamut
        isDarkMode = traits.userInterfaceStyle == .dark
        contentSize = traits.preferredContentSizeCategory

        let process = ProcessInfo.processInfo
        lowPowerMode = process.isLowPowerModeEnabled
        thermalState = process.thermalState

        reduceMotion = UIAccessibility.isReduceMotionEnabled
        crossFade = UIAccessibility.prefersCrossFadeTransitions
        reduceTransparency = UIAccessibility.isReduceTransparencyEnabled
        increaseContrast = UIAccessibility.isDarkerSystemColorsEnabled
        invertColors = UIAccessibility.isInvertColorsEnabled
        grayscale = UIAccessibility.isGrayscaleEnabled
        boldText = UIAccessibility.isBoldTextEnabled
        videoAutoplay = UIAccessibility.isVideoAutoplayEnabled
    }

    /// Altera o brilho real da tela (API pública `UIScreen.brightness`).
    func setBrightness(_ value: Double) {
        let clamped = min(max(value, 0), 1)
        Self.screen.brightness = CGFloat(clamped)
        brightness = clamped
    }

    // MARK: - Valores derivados

    var isProMotion: Bool { maxFPS > 60 }
    var supportsHDR: Bool { potentialEDR > 1.01 }

    var gamutName: String {
        switch gamut {
        case .P3: "Display P3 (gama ampla)"
        case .SRGB: "sRGB (padrão)"
        default: "Não informada"
        }
    }

    var gamutShortName: String {
        switch gamut {
        case .P3: "P3"
        case .SRGB: "sRGB"
        default: "—"
        }
    }

    var thermalName: String {
        switch thermalState {
        case .nominal: "Normal"
        case .fair: "Morno"
        case .serious: "Quente (pode limitar Hz/brilho)"
        case .critical: "Crítico"
        @unknown default: "—"
        }
    }

    var thermalTint: Color {
        switch thermalState {
        case .nominal: .white
        case .fair: Theme.warning
        default: Theme.danger
        }
    }

    var resolutionText: String {
        "\(Int(nativeResolution.width)) × \(Int(nativeResolution.height)) px"
    }

    var pointsText: String {
        "\(Int(pointSize.width)) × \(Int(pointSize.height)) pt @\(Int(scale))x"
    }

    var refreshTechnology: String {
        isProMotion ? "ProMotion adaptativo (até \(maxFPS) Hz)" : "Taxa fixa de \(maxFPS) Hz"
    }

    var contentSizeName: String {
        switch contentSize {
        case .extraSmall: "Extra pequeno"
        case .small: "Pequeno"
        case .medium: "Médio"
        case .large: "Padrão"
        case .extraLarge: "Grande"
        case .extraExtraLarge: "Maior"
        case .extraExtraExtraLarge: "Muito grande"
        default: contentSize.isAccessibilityCategory ? "Acessibilidade (extra grande)" : "—"
        }
    }

    static func decimal(_ value: Double, digits: Int = 1) -> String {
        value.formatted(.number.precision(.fractionLength(digits)))
    }
}
