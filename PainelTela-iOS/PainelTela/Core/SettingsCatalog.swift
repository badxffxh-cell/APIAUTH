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
    static let categories = ["Taxa de atualização", "Animações", "Cor", "OLED", "Brilho", "Tela"]

    static let all: [SystemSetting] = [
        // Taxa de atualização
        SystemSetting(category: "Taxa de atualização", name: "Hz extremo (travar no máximo) neste app",
                      path: "Painel de Tela › Taxa de atualização",
                      read: .yes, control: .app,
                      note: "Mantém a tela no máximo (ex.: 120 Hz) com o app aberto e mede os Hz reais."),
        SystemSetting(category: "Taxa de atualização", name: "Modo Pouca Energia",
                      path: "Ajustes › Bateria › Modo Pouca Energia",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Modo Pouca Energia",
                      note: "Ligado, trava o ProMotion em 60 Hz."),
        SystemSetting(category: "Taxa de atualização", name: "Limitar Taxa de Quadros",
                      path: "Ajustes › Acessibilidade › Movimento › Limitar Taxa de Quadros",
                      read: .partial, control: .manual,
                      note: "Ligado, trava a tela em 60 Hz. O app detecta pelos Hz medidos."),
        SystemSetting(category: "Taxa de atualização", name: "Taxa fixa de 120 Hz no sistema todo",
                      path: "—",
                      read: .no, control: .unavailable,
                      note: "O ProMotion é sempre adaptativo: sobe até 120 Hz ao rolar/animar e desce parado."),

        // Animações
        SystemSetting(category: "Animações", name: "Reduzir Movimento",
                      path: "Ajustes › Acessibilidade › Movimento › Reduzir Movimento",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Reduzir Movimento",
                      note: "Desligado = animações completas e fluidas (Super Smooth). Ligado = esmaecimentos curtos."),
        SystemSetting(category: "Animações", name: "Preferir Transições Cruzadas",
                      path: "Ajustes › Acessibilidade › Movimento › Preferir Transições Cruzadas",
                      read: .yes, control: .manual,
                      note: "Desligado para manter as transições de deslizar."),
        SystemSetting(category: "Animações", name: "Escala/velocidade das animações do sistema",
                      path: "—",
                      read: .no, control: .unavailable,
                      note: "Diferente do Android, o iOS não tem escala de animação."),
        SystemSetting(category: "Animações", name: "Animações deste app",
                      path: "Painel de Tela › Animações",
                      read: .yes, control: .app,
                      note: "Rodam a até 120 Hz em telas ProMotion."),

        // Cor
        SystemSetting(category: "Cor", name: "Modo de referência (Cor Real)",
                      path: "Painel de Tela › Ajustar cores › Modo de precisão",
                      read: .partial, control: .shortcut,
                      note: "Desliga tudo que altera a cor calibrada de fábrica (Display P3, branco D65)."),
        SystemSetting(category: "Cor", name: "True Tone",
                      path: "Ajustes › Tela e Brilho › True Tone",
                      read: .no, control: .shortcut, shortcutAction: "Definir True Tone",
                      note: "Ajusta o branco pela luz ambiente. Desligue para cor de referência."),
        SystemSetting(category: "Cor", name: "Night Shift",
                      path: "Ajustes › Tela e Brilho › Night Shift",
                      read: .no, control: .shortcut, shortcutAction: "Definir Night Shift",
                      note: "A intensidade (mais quente/mais frio) só em Ajustes."),
        SystemSetting(category: "Cor", name: "Filtros de Cor › Matiz",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Filtros de Cor",
                      read: .partial, control: .shortcut, shortcutAction: "Definir Filtros de Cor",
                      note: "Matiz e Intensidade são deslizantes reais do sistema, mas só em Ajustes. O atalho liga/desliga."),
        SystemSetting(category: "Cor", name: "Aumentar Contraste",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Aumentar Contraste",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Aumentar Contraste"),
        SystemSetting(category: "Cor", name: "Vibrância digital",
                      path: "—",
                      read: .no, control: .unavailable,
                      note: "Não existe no iOS. Nenhum app consegue saturar a tela inteira."),
        SystemSetting(category: "Cor", name: "Gama / calibração manual (ICC)",
                      path: "—",
                      read: .no, control: .unavailable,
                      note: "Não existe no iOS. A tela já vem calibrada de fábrica."),
        SystemSetting(category: "Cor", name: "HDR / EDR",
                      path: "Automático",
                      read: .yes, control: .unavailable,
                      note: "O iOS gerencia sozinho. O app lê o headroom EDR."),

        // OLED
        SystemSetting(category: "OLED", name: "Aparência Escura",
                      path: "Ajustes › Tela e Brilho › Aparência",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Aparência",
                      note: "Em OLED, pixel preto = pixel apagado: menos bateria e contraste infinito."),
        SystemSetting(category: "OLED", name: "Papel de parede preto puro",
                      path: "Ajustes › Papel de Parede",
                      read: .no, control: .shortcut, shortcutAction: "Definir Papel de Parede",
                      note: "O Painel gera a imagem #000000 na resolução da sua tela."),
        SystemSetting(category: "OLED", name: "Inversão Inteligente",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Inversão Inteligente",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Inversão Inteligente",
                      note: "Escurece apps que não têm modo escuro (fotos e vídeos ficam normais)."),
        SystemSetting(category: "OLED", name: "Tela Sempre Ativa",
                      path: "Ajustes › Tela e Brilho › Tela Sempre Ativa",
                      read: .no, control: .manual,
                      note: "iPhone 14 Pro e posteriores. Com papel de parede preto quase não gasta."),
        SystemSetting(category: "OLED", name: "Preto absoluto neste app",
                      path: "Painel de Tela › OLED",
                      read: .yes, control: .app),

        // Brilho
        SystemSetting(category: "Brilho", name: "Brilho da tela",
                      path: "Ajustes › Tela e Brilho › Brilho",
                      read: .yes, control: .app, shortcutAction: "Definir Brilho"),
        SystemSetting(category: "Brilho", name: "Reduzir Ponto Branco",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Reduzir Ponto Branco",
                      read: .no, control: .shortcut, shortcutAction: "Definir Reduzir Ponto Branco",
                      note: "Escurece além do mínimo. A porcentagem só em Ajustes."),
        SystemSetting(category: "Brilho", name: "Brilho Automático",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Brilho Automático",
                      read: .no, control: .manual),

        // Tela
        SystemSetting(category: "Tela", name: "Zoom da Tela (Padrão / Texto Maior)",
                      path: "Ajustes › Tela e Brilho › Zoom da Tela",
                      read: .partial, control: .manual,
                      note: "É o equivalente a 'resolução/escala' no iPhone."),
        SystemSetting(category: "Tela", name: "Tamanho do Texto",
                      path: "Ajustes › Tela e Brilho › Tamanho do Texto",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Tamanho do Texto"),
        SystemSetting(category: "Tela", name: "Reduzir Transparência",
                      path: "Ajustes › Acessibilidade › Tela e Tamanho do Texto › Reduzir Transparência",
                      read: .yes, control: .shortcut, shortcutAction: "Definir Reduzir Transparência"),
        SystemSetting(category: "Tela", name: "Bloqueio Automático",
                      path: "Ajustes › Tela e Brilho › Bloqueio Automático",
                      read: .no, control: .manual),
        SystemSetting(category: "Tela", name: "Manter tela acesa neste app",
                      path: "Painel de Tela › Ajustar cores",
                      read: .yes, control: .app),
    ]

    static func settings(in category: String) -> [SystemSetting] {
        all.filter { $0.category == category }
    }
}
