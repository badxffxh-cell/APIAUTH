import UIKit

/// Atalhos para apps do sistema usando apenas URLs públicas (seguras para a App Store).
@MainActor
enum SystemLinks {
    static let callbackScheme = "paineltela"

    /// Abre o app Ajustes. O iOS só permite abrir a página do próprio app;
    /// as telas internas (Tela e Brilho, Acessibilidade…) precisam ser acessadas manualmente.
    static func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    static func openShortcutsApp() {
        guard let url = URL(string: "shortcuts://") else { return }
        UIApplication.shared.open(url)
    }

    /// Executa um atalho do app Atalhos pelo nome e volta para este app ao terminar.
    static func runShortcut(named name: String) {
        var components = URLComponents()
        components.scheme = "shortcuts"
        components.host = "x-callback-url"
        components.path = "/run-shortcut"
        components.queryItems = [
            URLQueryItem(name: "name", value: name),
            URLQueryItem(name: "x-success", value: "\(callbackScheme)://shortcut/success"),
            URLQueryItem(name: "x-cancel", value: "\(callbackScheme)://shortcut/cancel"),
            URLQueryItem(name: "x-error", value: "\(callbackScheme)://shortcut/error"),
        ]
        guard let url = components.url else { return }
        UIApplication.shared.open(url)
    }
}
