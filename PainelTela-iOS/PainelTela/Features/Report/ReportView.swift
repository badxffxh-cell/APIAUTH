import SwiftUI

/// "Confirmação das opções de configuração": o que o iPhone tem, o estado atual
/// e quem pode alterar cada ajuste (o app, um atalho ou só o usuário em Ajustes).
struct ReportView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(ProfileStore.self) private var store
    @Environment(RefreshRateLock.self) private var hzLock
    @AppStorage("oledBlack") private var oledBlack = true

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PanelCard("Aparelho", systemImage: "iphone") {
                    InfoRow(label: "Modelo", value: monitor.device.marketingName)
                    InfoRow(label: "Identificador", value: monitor.device.identifier)
                    InfoRow(label: "Sistema", value: monitor.device.systemVersion)
                    InfoRow(label: "Modo ativo", value: store.activeProfile?.name ?? "Nenhum")
                }

                PanelCard("Tela — estado atual", systemImage: "display") {
                    ForEach(currentState) { item in
                        InfoRow(label: item.label, value: item.value)
                    }
                }

                PanelCard("Legenda", systemImage: "info.circle") {
                    ForEach(ControlLevel.allCases, id: \.self) { level in
                        HStack(alignment: .top, spacing: 10) {
                            StatusPill(text: level.label.uppercased(), color: level.color)
                                .frame(width: 110, alignment: .leading)
                            Text(level.explanation).font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }

                ForEach(SettingsCatalog.categories, id: \.self) { category in
                    PanelCard(category, systemImage: "checklist") {
                        ForEach(SettingsCatalog.settings(in: category)) { setting in
                            SettingRow(setting: setting)
                            if setting.id != SettingsCatalog.settings(in: category).last?.id {
                                Divider().overlay(Theme.panelStroke)
                            }
                        }
                    }
                }

                ShareLink(item: reportText, subject: Text("Configuração da tela do iPhone")) {
                    Label("Exportar confirmação", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .navigationTitle("Confirmação")
        .appBackground()
        .onAppear { monitor.refresh() }
        .toolbar {
            ShareLink(item: reportText) { Image(systemName: "square.and.arrow.up") }
        }
    }

    /// Pares (rótulo, valor) — usados na tela e no texto exportado.
    private var currentState: [StateItem] {
        let pairs: [(String, String)] = [
            ("Taxa máxima", "\(monitor.maxFPS) Hz — \(monitor.refreshTechnology)"),
            ("Hz extremo no app", hzLock.isRunning ? "Ativo — \(Int(hzLock.measuredHz.rounded())) Hz medidos" : "Desligado"),
            ("Painel (estimado)", monitor.device.panel.name),
            ("Resolução nativa", monitor.resolutionText),
            ("Área útil", monitor.pointsText),
            ("Gama de cores", monitor.gamutName),
            ("HDR (EDR máx.)", monitor.supportsHDR ? "\(DisplayMonitor.decimal(monitor.potentialEDR))×" : "Não"),
            ("Brilho", "\(Int((monitor.brightness * 100).rounded()))%"),
            ("Aparência", monitor.isDarkMode ? "Escura" : "Clara"),
            ("Preto absoluto no app", oledBlack ? "Ligado" : "Desligado"),
            ("Tamanho do texto", monitor.contentSizeName),
            ("Modo Pouca Energia", monitor.lowPowerMode ? "Ligado" : "Desligado"),
            ("Temperatura", monitor.thermalName),
            ("Reduzir Movimento", monitor.reduceMotion ? "Ligado" : "Desligado"),
            ("Transições Cruzadas", monitor.crossFade ? "Ligado" : "Desligado"),
            ("Reduzir Transparência", monitor.reduceTransparency ? "Ligado" : "Desligado"),
            ("Aumentar Contraste", monitor.increaseContrast ? "Ligado" : "Desligado"),
            ("Inverter Cores", monitor.invertColors ? "Ligado" : "Desligado"),
            ("Texto em Negrito", monitor.boldText ? "Ligado" : "Desligado"),
        ]
        return pairs.map(StateItem.init)
    }

    private var reportText: String {
        var lines: [String] = []
        let date = Date.now.formatted(date: .abbreviated, time: .shortened)
        lines.append("PAINEL DE TELA — CONFIRMAÇÃO DE CONFIGURAÇÃO")
        lines.append("Gerado em \(date)")
        lines.append("")
        lines.append("APARELHO")
        lines.append("• Modelo: \(monitor.device.marketingName) (\(monitor.device.identifier))")
        lines.append("• Sistema: \(monitor.device.systemVersion)")
        lines.append("• Modo ativo: \(store.activeProfile?.name ?? "Nenhum")")
        lines.append("")
        lines.append("ESTADO ATUAL DA TELA")
        for item in currentState {
            lines.append("• \(item.label): \(item.value)")
        }
        for category in SettingsCatalog.categories {
            lines.append("")
            lines.append(category.uppercased())
            for setting in SettingsCatalog.settings(in: category) {
                var line = "• \(setting.name) — \(setting.control.label) · app lê: \(setting.read.label)"
                if setting.path != "—" { line += "\n    \(setting.path)" }
                if let action = setting.shortcutAction { line += "\n    Ação do Atalhos: \(action)" }
                if let note = setting.note { line += "\n    \(note)" }
                lines.append(line)
            }
        }
        return lines.joined(separator: "\n")
    }
}

private struct StateItem: Identifiable {
    let label: String
    let value: String
    var id: String { label }

    init(_ pair: (String, String)) {
        label = pair.0
        value = pair.1
    }
}

private struct SettingRow: View {
    let setting: SystemSetting

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(setting.name).font(.subheadline.weight(.medium))
                Spacer(minLength: 8)
                StatusPill(text: setting.control.label.uppercased(), color: setting.control.color)
            }
            if setting.path != "—" {
                Text(setting.path).font(.caption).foregroundStyle(Theme.textSecondary)
            }
            HStack(spacing: 6) {
                Text("App lê o estado: \(setting.read.label)")
                if let action = setting.shortcutAction {
                    Text("·")
                    Text("Atalhos: \(action)")
                }
            }
            .font(.caption2)
            .foregroundStyle(Theme.textSecondary)
            if let note = setting.note {
                Text(note).font(.caption2).foregroundStyle(.white.opacity(0.75))
            }
        }
        .padding(.vertical, 2)
    }
}
