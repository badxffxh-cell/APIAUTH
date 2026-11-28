import SwiftUI

enum Theme {
    static let accent = Color(red: 0.47, green: 0.83, blue: 0.22)
    static let accentDim = accent.opacity(0.18)
    static let warning = Color(red: 1.0, green: 0.72, blue: 0.20)
    static let info = Color(red: 0.36, green: 0.68, blue: 1.0)
    static let danger = Color(red: 1.0, green: 0.40, blue: 0.36)
    static let purple = Color(red: 0.72, green: 0.52, blue: 1.0)
    static let panel = Color(white: 0.09)
    static let panelStroke = Color.white.opacity(0.08)
    static let textSecondary = Color.white.opacity(0.6)
}

/// Fundo do app: preto absoluto (pixels OLED desligados) ou cinza muito escuro.
private struct AppBackground: ViewModifier {
    @AppStorage("oledBlack") private var oledBlack = true

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background((oledBlack ? Color.black : Color(white: 0.06)).ignoresSafeArea())
    }
}

extension View {
    func appBackground() -> some View { modifier(AppBackground()) }
}
