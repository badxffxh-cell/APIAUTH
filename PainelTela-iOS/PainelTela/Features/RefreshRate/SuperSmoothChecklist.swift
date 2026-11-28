import SwiftUI

/// Checklist ao vivo de tudo que decide se o iPhone roda liso a 120 Hz.
/// Cada item é lido do sistema ou medido; nada é suposto.
struct SuperSmoothChecklist: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(RefreshRateLock.self) private var hzLock

    enum CheckState {
        case ok, fail, unknown

        var icon: String {
            switch self {
            case .ok: "checkmark.circle.fill"
            case .fail: "xmark.circle.fill"
            case .unknown: "questionmark.circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .ok: Theme.accent
            case .fail: Theme.danger
            case .unknown: Theme.warning
            }
        }
    }

    private var proMotionState: CheckState { monitor.isProMotion ? .ok : .fail }
    private var lowPowerState: CheckState { monitor.lowPowerMode ? .fail : .ok }
    private var reduceMotionState: CheckState { monitor.reduceMotion ? .fail : .ok }
    private var crossFadeState: CheckState { monitor.crossFade ? .fail : .ok }
    private var lockState: CheckState { hzLock.isRunning ? .ok : .fail }

    private var thermalState: CheckState {
        switch monitor.thermalState {
        case .nominal, .fair: .ok
        default: .fail
        }
    }

    /// "Limitar Taxa de Quadros" não é exposto pelo iOS: é detectado medindo os Hz com o Hz extremo ligado.
    private var limitFrameRateState: CheckState {
        guard monitor.isProMotion, hzLock.isRunning, hzLock.measuredHz > 0 else { return .unknown }
        if hzLock.measuredHz >= 100 { return .ok }
        return monitor.lowPowerMode ? .unknown : .fail
    }

    private var allStates: [CheckState] {
        [proMotionState, lowPowerState, limitFrameRateState, reduceMotionState, crossFadeState, thermalState, lockState]
    }

    var body: some View {
        let okCount = allStates.filter { $0 == .ok }.count
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(okCount) de \(allStates.count) prontos")
                    .font(.headline.monospacedDigit())
                Spacer()
                StatusPill(text: okCount == allStates.count ? "SUPER SMOOTH" : "AJUSTAR",
                           color: okCount == allStates.count ? Theme.accent : Theme.warning)
            }
            check("Tela ProMotion (\(monitor.maxFPS) Hz)", proMotionState,
                  hint: "Este modelo tem tela fixa de \(monitor.maxFPS) Hz.")
            check("Modo Pouca Energia desligado", lowPowerState,
                  hint: "Ligado, trava a tela em 60 Hz. Ajustes › Bateria.")
            check("Limitar Taxa de Quadros desligado", limitFrameRateState,
                  hint: limitFrameRateState == .fail
                      ? "Medido \(Int(hzLock.measuredHz.rounded())) Hz: provavelmente ligado. Ajustes › Acessibilidade › Movimento."
                      : "Ligue o Hz extremo para o app medir e confirmar.")
            check("Reduzir Movimento desligado (animações completas)", reduceMotionState,
                  hint: "Ligado, o iOS troca as animações por esmaecimentos curtos.")
            check("Preferir Transições Cruzadas desligado", crossFadeState,
                  hint: "Ajustes › Acessibilidade › Movimento.")
            check("Temperatura normal", thermalState,
                  hint: "Quente, o iOS reduz Hz e brilho para esfriar.")
            check("Hz extremo ativo neste app", lockState,
                  hint: "Ligue acima para manter o app no máximo.")
        }
    }

    private func check(_ title: String, _ state: CheckState, hint: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: state.icon).foregroundStyle(state.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline)
                if state != .ok {
                    Text(hint).font(.caption).foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }
}
