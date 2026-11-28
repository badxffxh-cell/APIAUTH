import SwiftUI

/// Quem consegue alterar um ajuste do iPhone.
enum ControlLevel: CaseIterable {
    /// O app altera diretamente, por API pública.
    case app
    /// O app não altera, mas um atalho do app Atalhos consegue (o app dispara o atalho).
    case shortcut
    /// Só o usuário, manualmente, em Ajustes.
    case manual
    /// Não existe no iOS.
    case unavailable

    var label: String {
        switch self {
        case .app: "Este app"
        case .shortcut: "Via Atalhos"
        case .manual: "Só em Ajustes"
        case .unavailable: "Não existe"
        }
    }

    var color: Color {
        switch self {
        case .app: Theme.accent
        case .shortcut: Theme.info
        case .manual: Theme.warning
        case .unavailable: .gray
        }
    }

    var explanation: String {
        switch self {
        case .app: "O Painel de Tela altera direto, sem sair do app."
        case .shortcut: "O Painel dispara um atalho seu do app Atalhos, que faz a mudança."
        case .manual: "A Apple não libera para apps nem para Atalhos: só em Ajustes."
        case .unavailable: "O iOS não tem esse ajuste."
        }
    }
}

enum ReadLevel {
    case yes, partial, no

    var label: String {
        switch self {
        case .yes: "Sim"
        case .partial: "Parcial"
        case .no: "Não"
        }
    }
}

struct SystemSetting: Identifiable {
    let category: String
    let name: String
    let path: String
    let read: ReadLevel
    let control: ControlLevel
    var shortcutAction: String?
    var note: String?

    var id: String { category + name }
}

/// Mapa dos ajustes de tela/animação do iPhone e do que é possível fazer com cada um.
enum SettingsCatalog {
    static let categories = ["Taxa de atualização", "Brilho", "Cor e OLED", "Tela", "Animações"]

    static let all: [SystemSetting] = [
        // Taxa de atualização
        SystemSetting(category: "Taxa de atualização", name: "ProMotion — Limitar Taxa de Quadros",
                      path: "Ajustes › Acessibilidade › Movimento › Limitar Taxa de Quadros",
                      read: .partial, control: .manual,
                      note: "Ligado, trava a tela em 60 Hz. O app detecta pelo FPS medido."),
        SystemSetting(category: "Taxa de atualização", name: "Modo Pouca Energia",
                      path: "Ajustes › Bateria › Modo Pouca Energia",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Modo Pouca Energia",
                      note: "Ligado, limita o ProMotion a 60 Hz."),
        SystemSetting(category: "Taxa de atualização", name: "Taxa de quadros dentro do app",
                      path: "Painel de Tela › Taxa de atualização",
                      read: .yes, control: .app,
                      note: "10 a 120 Hz, apenas no conteúdo deste app."),

        // Brilho
        SystemSetting(category: "Brilho", name: "Brilho da tela",
                      path: "Ajustes › Tela e Brilho › Brilho",
                      read: .yes, control: .app, shortcutAction: "Definir Brilho"),
        SystemSetting(category: "Brilho", name: "Brilho Automático",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Brilho Automático",
                      read: .no, control: .manual),
        SystemSetting(category: "Brilho", name: "Reduzir Ponto Branco",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Reduzir Ponto Branco",
                      read: .no, control: .shortcut, shortcutAction: "Definir Reduzir Ponto Branco",
                      note: "Escurece além do mínimo. Bom para leitura noturna em OLED."),
        SystemSetting(category: "Brilho", name: "Manter tela acesa",
                      path: "Painel de Tela › Brilho",
                      read: .yes, control: .app,
                      note: "Só enquanto o app está aberto. O Bloqueio Automático do sistema é manual."),

        // Cor e OLED
        SystemSetting(category: "Cor e OLED", name: "Aparência Clara / Escura",
                      path: "Ajustes › Tela e Brilho › Aparência",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Aparência",
                      note: "O modo escuro economiza bateria em OLED (pixel preto = apagado)."),
        SystemSetting(category: "Cor e OLED", name: "True Tone",
                      path: "Ajustes › Tela e Brilho › True Tone",
                      read: .no, control: .shortcut, shortcutAction: "Definir True Tone"),
        SystemSetting(category: "Cor e OLED", name: "Night Shift",
                      path: "Ajustes › Tela e Brilho › Night Shift",
                      read: .no, control: .shortcut, shortcutAction: "Definir Night Shift"),
        SystemSetting(category: "Cor e OLED", name: "Filtros de Cor (Matiz, tons de cinza…)",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Filtros de Cor",
                      read: .partial, control: .shortcut, shortcutAction: "Definir Filtros de Cor",
                      note: "O mais perto de uma 'vibrância' de sistema: Matiz muda a tonalidade da tela toda."),
        SystemSetting(category: "Cor e OLED", name: "Inversão Inteligente / Clássica",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Inversão Inteligente"),
        SystemSetting(category: "Cor e OLED", name: "Aumentar Contraste",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Aumentar Contraste",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Aumentar Contraste"),
        SystemSetting(category: "Cor e OLED", name: "Calibração / perfil de cor (ICC)",
                      path: "—",
                      read: .no, control: .unavailable,
                      note: "O iOS não tem calibração manual nem vibrância de cor global."),
        SystemSetting(category: "Cor e OLED", name: "HDR / EDR",
                      path: "Automático",
                      read: .yes, control: .unavailable,
                      note: "O iOS gerencia sozinho. O app lê o headroom EDR."),

        // Tela
        SystemSetting(category: "Tela", name: "Tela Sempre Ativa",
                      path: "Ajustes › Tela e Brilho › Tela Sempre Ativa",
                      read: .no, control: .manual,
                      note: "Só em modelos compatíveis (iPhone 14 Pro e posteriores com ProMotion)."),
        SystemSetting(category: "Tela", name: "Zoom da Tela (Padrão / Texto Maior)",
                      path: "Ajustes › Tela e Brilho › Zoom da Tela",
                      read: .partial, control: .manual,
                      note: "É o equivalente a 'resolução/escala' no iPhone."),
        SystemSetting(category: "Tela", name: "Tamanho do Texto",
                      path: "Ajustes › Tela e Brilho › Tamanho do Texto",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Tamanho do Texto"),
        SystemSetting(category: "Tela", name: "Bloqueio Automático",
                      path: "Ajustes › Tela e Brilho › Bloqueio Automático",
                      read: .no, control: .manual),
        SystemSetting(category: "Tela", name: "Reduzir Transparência",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Reduzir Transparência",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Reduzir Transparência"),

        // Animações
        SystemSetting(category: "Animações", name: "Reduzir Movimento",
                      path: "Ajustes › Acessibilidade › Movimento › Reduzir Movimento",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Reduzir Movimento",
                      note: "Troca zoom/paralaxe por esmaecimentos: sensação de sistema mais rápido."),
        SystemSetting(category: "Animações", name: "Preferir Transições Cruzadas",
                      path: "Ajustes › Acessibilidade › Movimento › Preferir Transições Cruzadas",
                      read: .yes, control: .manual),
        SystemSetting(category: "Animações", name: "Reproduzir Automaticamente Pré-visualizações",
                      path: "Ajustes › Acessibilidade › Movimento",
                      read: .yes, control: .manual),
        SystemSetting(category: "Animações", name: "Velocidade/escala das animações do sistema",
                      path: "—",
                      read: .no, control: .unavailable,
                      note: "Diferente do Android, o iOS não tem escala de animação. Use Reduzir Movimento."),
        SystemSetting(category: "Animações", name: "Velocidade das animações deste app",
                      path: "Painel de Tela › Animações",
                      read: .yes, control: .app),
    ]

    static func settings(in category: String) -> [SystemSetting] {
        all.filter { $0.category == category }
    }
}
