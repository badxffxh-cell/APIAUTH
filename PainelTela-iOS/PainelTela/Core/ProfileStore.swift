import SwiftUI
import Observation

/// Um passo que o atalho do perfil deve executar no app Atalhos.
struct ShortcutStep: Hashable {
    let action: String
    let value: String
}

/// Perfil de tela, no estilo dos perfis de um painel de GPU.
struct DisplayProfile: Identifiable, Hashable {
    let id: String
    let name: String
    let icon: String
    let tint: Color
    let summary: String
    /// Taxa alvo dentro do app (0 = máximo da tela).
    let targetFPS: Int
    /// Brilho aplicado diretamente (nil = não mexe).
    let brightness: Double?
    /// Ações recomendadas para o atalho do sistema.
    let steps: [ShortcutStep]

    var defaultShortcutName: String { "Painel \(name)" }

    static let all: [DisplayProfile] = [
        DisplayProfile(
            id: "performance", name: "Desempenho", icon: "bolt.fill", tint: Theme.accent,
            summary: "Máxima fluidez: ProMotion liberado, brilho alto e transições curtas.",
            targetFPS: 0, brightness: 0.9,
            steps: [
                ShortcutStep(action: "Definir Modo Pouca Energia", value: "Desativado (libera 120 Hz)"),
                ShortcutStep(action: "Definir Reduzir Movimento", value: "Ativado (transições curtas)"),
                ShortcutStep(action: "Definir Brilho", value: "90%"),
            ]),
        DisplayProfile(
            id: "balanced", name: "Equilibrado", icon: "dial.medium.fill", tint: Theme.info,
            summary: "Padrão da Apple: taxa adaptativa, True Tone e animações completas.",
            targetFPS: 0, brightness: nil,
            steps: [
                ShortcutStep(action: "Definir Modo Pouca Energia", value: "Desativado"),
                ShortcutStep(action: "Definir Reduzir Movimento", value: "Desativado"),
                ShortcutStep(action: "Definir True Tone", value: "Ativado"),
            ]),
        DisplayProfile(
            id: "battery", name: "Bateria", icon: "leaf.fill", tint: Theme.warning,
            summary: "Economia: 60 Hz, tema escuro (pixels OLED apagados) e brilho baixo.",
            targetFPS: 60, brightness: 0.35,
            steps: [
                ShortcutStep(action: "Definir Modo Pouca Energia", value: "Ativado (limita a 60 Hz)"),
                ShortcutStep(action: "Definir Aparência", value: "Escuro"),
                ShortcutStep(action: "Definir Brilho", value: "35%"),
                ShortcutStep(action: "Definir Reduzir Movimento", value: "Ativado"),
            ]),
        DisplayProfile(
            id: "cinema", name: "Cinema", icon: "film.fill", tint: Theme.purple,
            summary: "Filmes e HDR: cores sem correção de temperatura e brilho máximo.",
            targetFPS: 0, brightness: 1.0,
            steps: [
                ShortcutStep(action: "Definir True Tone", value: "Desativado (cores padrão D65)"),
                ShortcutStep(action: "Definir Night Shift", value: "Desativado"),
                ShortcutStep(action: "Definir Reduzir Ponto Branco", value: "Desativado"),
                ShortcutStep(action: "Definir Aparência", value: "Escuro"),
            ]),
        DisplayProfile(
            id: "night", name: "Noturno", icon: "moon.stars.fill", tint: Theme.danger,
            summary: "Leitura à noite: tela quente, abaixo do brilho mínimo e tema escuro.",
            targetFPS: 60, brightness: 0.15,
            steps: [
                ShortcutStep(action: "Definir Night Shift", value: "Ativado"),
                ShortcutStep(action: "Definir Reduzir Ponto Branco", value: "Ativado"),
                ShortcutStep(action: "Definir Aparência", value: "Escuro"),
                ShortcutStep(action: "Definir Brilho", value: "15%"),
            ]),
    ]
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
        shortcutToggles[profile.id] ?? false
    }

    func setRunsShortcut(_ value: Bool, for profile: DisplayProfile) {
        shortcutToggles[profile.id] = value
        defaults.set(shortcutToggles, forKey: "profileRunsShortcut")
    }

    /// Aplica o que o app consegue aplicar direto e, se ativado, dispara o atalho do sistema.
    func apply(_ profile: DisplayProfile, monitor: DisplayMonitor) {
        defaults.set(profile.targetFPS, forKey: "targetFPS")
        if let brightness = profile.brightness {
            monitor.setBrightness(brightness)
        }
        activeID = profile.id
        defaults.set(profile.id, forKey: "activeProfile")

        let name = shortcutName(for: profile).trimmingCharacters(in: .whitespacesAndNewlines)
        if runsShortcut(for: profile), !name.isEmpty {
            banner = "Perfil \(profile.name) aplicado. Abrindo o atalho “\(name)”…"
            SystemLinks.runShortcut(named: name)
        } else {
            banner = "Perfil \(profile.name) aplicado no app."
        }
    }

    /// Retorno do app Atalhos (x-callback-url).
    func handleCallback(_ url: URL) {
        guard url.scheme == SystemLinks.callbackScheme, url.host == "shortcut" else { return }
        switch url.path {
        case "/success": banner = "Atalho executado: ajustes do sistema aplicados."
        case "/cancel": banner = "Atalho cancelado."
        default: banner = "O atalho falhou. Confira se o nome está idêntico no app Atalhos."
        }
    }
}
