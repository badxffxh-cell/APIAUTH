import SwiftUI
import Observation

/// Um passo que o atalho do modo deve executar no app Atalhos.
struct ShortcutStep: Hashable {
    let action: String
    let value: String
}

/// Modo de tela, no estilo dos perfis de um painel de controle de GPU.
struct DisplayProfile: Identifiable, Hashable {
    let id: String
    let name: String
    let icon: String
    let tint: Color
    let summary: String
    /// Taxa alvo do teste de Hz no app (0 = máximo da tela).
    let targetFPS: Int
    /// Brilho aplicado diretamente (nil = não mexe).
    let brightness: Double?
    /// Ações reais que o atalho do sistema executa.
    let steps: [ShortcutStep]
    /// Liga/desliga o Hz extremo do app (nil = não mexe).
    var lockMaxHz: Bool? = nil
    /// Liga/desliga o fundo preto absoluto do app (nil = não mexe).
    var oledBlack: Bool? = nil

    var defaultShortcutName: String { "Painel \(name)" }

    static let reference = DisplayProfile(
        id: "reference", name: "Cor Real", icon: "eye.fill", tint: Theme.info,
        summary: "As cores como a Apple calibrou a tela: sem True Tone, Night Shift, filtros ou contraste alterado.",
        targetFPS: 0, brightness: nil,
        steps: [
            ShortcutStep(action: "Definir True Tone", value: "Desativado"),
            ShortcutStep(action: "Definir Night Shift", value: "Desativado"),
            ShortcutStep(action: "Definir Filtros de Cor", value: "Desativado"),
            ShortcutStep(action: "Definir Reduzir Ponto Branco", value: "Desativado"),
            ShortcutStep(action: "Definir Inversão Inteligente", value: "Desativado"),
            ShortcutStep(action: "Definir Aumentar Contraste", value: "Desativado"),
        ])

    static let smooth = DisplayProfile(
        id: "smooth", name: "Super Smooth", icon: "bolt.fill", tint: Theme.accent,
        summary: "Hz no máximo e animações completas: libera os 120 Hz do ProMotion e trava o app no máximo.",
        targetFPS: 0, brightness: nil,
        steps: [
            ShortcutStep(action: "Definir Modo Pouca Energia", value: "Desativado (libera 120 Hz)"),
            ShortcutStep(action: "Definir Reduzir Movimento", value: "Desativado (animações completas e fluidas)"),
        ],
        lockMaxHz: true)

    static let oled = DisplayProfile(
        id: "oled", name: "OLED", icon: "moon.fill", tint: Theme.purple,
        summary: "Tema escuro no sistema e preto absoluto no app: pixels apagados, contraste infinito, menos bateria.",
        targetFPS: 0, brightness: nil,
        steps: [
            ShortcutStep(action: "Definir Aparência", value: "Escuro"),
            ShortcutStep(action: "Definir Papel de Parede (opcional)", value: "Imagem preta salva pelo Painel"),
        ],
        oledBlack: true)

    static let battery = DisplayProfile(
        id: "battery", name: "Bateria", icon: "leaf.fill", tint: Theme.warning,
        summary: "Economia: 60 Hz, tema escuro e brilho baixo.",
        targetFPS: 60, brightness: 0.35,
        steps: [
            ShortcutStep(action: "Definir Modo Pouca Energia", value: "Ativado (limita a 60 Hz)"),
            ShortcutStep(action: "Definir Aparência", value: "Escuro"),
            ShortcutStep(action: "Definir Brilho", value: "35%"),
        ],
        lockMaxHz: false, oledBlack: true)

    static let night = DisplayProfile(
        id: "night", name: "Noturno", icon: "moon.stars.fill", tint: Theme.danger,
        summary: "Leitura à noite: tela quente, abaixo do brilho mínimo e tema escuro.",
        targetFPS: 60, brightness: 0.15,
        steps: [
            ShortcutStep(action: "Definir Night Shift", value: "Ativado"),
            ShortcutStep(action: "Definir Reduzir Ponto Branco", value: "Ativado"),
            ShortcutStep(action: "Definir Aparência", value: "Escuro"),
        ],
        lockMaxHz: false, oledBlack: true)

    static let all: [DisplayProfile] = [reference, smooth, oled, battery, night]
}

@MainActor
@Observable
final class ProfileStore {
    private(set) var activeID: String?
    private(set) var shortcutNames: [String: String]
    private(set) var shortcutToggles: [String: Bool]
    var banner: String?

    private let defaults = UserDefaults.standard

    init() {
        activeID = defaults.string(forKey: "activeProfile")
        shortcutNames = (defaults.dictionary(forKey: "profileShortcutNames") as? [String: String]) ?? [:]
        shortcutToggles = (defaults.dictionary(forKey: "profileRunsShortcut") as? [String: Bool]) ?? [:]
    }

    var activeProfile: DisplayProfile? {
        DisplayProfile.all.first { $0.id == activeID }
    }

    func shortcutName(for profile: DisplayProfile) -> String {
        shortcutNames[profile.id] ?? profile.defaultShortcutName
    }

    func setShortcutName(_ name: String, for profile: DisplayProfile) {
        shortcutNames[profile.id] = name
        defaults.set(shortcutNames, forKey: "profileShortcutNames")
    }

    func runsShortcut(for profile: DisplayProfile) -> Bool {
        shortcutToggles[profile.id] ?? true
    }

    func setRunsShortcut(_ value: Bool, for profile: DisplayProfile) {
        shortcutToggles[profile.id] = value
        defaults.set(shortcutToggles, forKey: "profileRunsShortcut")
    }

    /// Aplica o que o app muda direto e dispara o atalho que muda o sistema.
    func apply(_ profile: DisplayProfile, monitor: DisplayMonitor, forceShortcut: Bool = false) {
        defaults.set(profile.targetFPS, forKey: "targetFPS")
        if let brightness = profile.brightness {
            monitor.setBrightness(brightness)
        }
        if let lock = profile.lockMaxHz {
            defaults.set(lock, forKey: "lockMaxHz")
        }
        if let oled = profile.oledBlack {
            defaults.set(oled, forKey: "oledBlack")
        }
        activeID = profile.id
        defaults.set(profile.id, forKey: "activeProfile")

        let name = shortcutName(for: profile).trimmingCharacters(in: .whitespacesAndNewlines)
        if forceShortcut || runsShortcut(for: profile), !name.isEmpty {
            banner = "Modo \(profile.name): abrindo o atalho “\(name)”…"
            SystemLinks.runShortcut(named: name)
        } else {
            banner = "Modo \(profile.name) aplicado no app."
        }
    }

    /// Retorno do app Atalhos (x-callback-url).
    func handleCallback(_ url: URL) {
        guard url.scheme == SystemLinks.callbackScheme, url.host == "shortcut" else { return }
        switch url.path {
        case "/success": banner = "Atalho executado: ajustes do iPhone aplicados."
        case "/cancel": banner = "Atalho cancelado."
        default: banner = "O atalho não foi encontrado ou falhou. Toque em Configurar no modo e confira o nome."
        }
    }
}
