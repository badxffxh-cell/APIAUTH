import SwiftUI

/// Páginas do painel, organizadas como a árvore "Selecione uma tarefa" de um painel de controle de GPU.
enum PanelPage: String, Hashable, CaseIterable, Identifiable {
    case refresh, color, brightness, animation, profiles, report

    var id: Self { self }

    var title: String {
        switch self {
        case .refresh: "Taxa de atualização (Hz)"
        case .color: "Cor e OLED"
        case .brightness: "Brilho"
        case .animation: "Animações"
        case .profiles: "Perfis"
        case .report: "Confirmação de configuração"
        }
    }

    var subtitle: String {
        switch self {
        case .refresh: "ProMotion, medição de FPS e teste de fluidez"
        case .color: "Gama de cores, HDR, padrões de teste OLED"
        case .brightness: "Brilho da tela e manter tela acesa"
        case .animation: "Reduzir Movimento e laboratório de animação"
        case .profiles: "Desempenho, Bateria, Cinema, Noturno"
        case .report: "Tudo o que o iPhone permite (e não permite) ajustar"
        }
    }

    var icon: String {
        switch self {
        case .refresh: "speedometer"
        case .color: "paintpalette.fill"
        case .brightness: "sun.max.fill"
        case .animation: "wand.and.rays"
        case .profiles: "slider.horizontal.3"
        case .report: "checklist"
        }
    }
}

struct RootView: View {
    @State private var selection: PanelPage?

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section {
                    DashboardHeader()
                        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                        .listRowBackground(Color.clear)
                }
                Section("Tela") {
                    row(.refresh)
                    row(.color)
                    row(.brightness)
                }
                Section("Movimento") {
                    row(.animation)
                }
                Section("Perfis") {
                    row(.profiles)
                }
                Section("Sistema") {
                    row(.report)
                }
            }
            .navigationTitle("Painel de Tela")
            .appBackground()
        } detail: {
            if let selection {
                destination(for: selection)
            } else {
                ContentUnavailableView(
                    "Selecione uma tarefa",
                    systemImage: "display",
                    description: Text("Escolha uma categoria na lista para ajustar a tela.")
                )
                .appBackground()
            }
        }
    }

    private func row(_ page: PanelPage) -> some View {
        NavigationLink(value: page) {
            HStack(spacing: 12) {
                Image(systemName: page.icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 32, height: 32)
                    .background(Theme.accentDim, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(page.title).font(.body.weight(.medium))
                    Text(page.subtitle).font(.caption).foregroundStyle(Theme.textSecondary)
                }
            }
            .padding(.vertical, 2)
        }
        .listRowBackground(Theme.panel)
    }

    @ViewBuilder
    private func destination(for page: PanelPage) -> some View {
        switch page {
        case .refresh: RefreshRateView()
        case .color: ColorOLEDView()
        case .brightness: BrightnessView()
        case .animation: AnimationLabView()
        case .profiles: ProfilesView()
        case .report: ReportView()
        }
    }
}

/// Resumo rápido do display no topo da barra lateral.
struct DashboardHeader: View {
    @Environment(DisplayMonitor.self) private var monitor

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(monitor.device.marketingName).font(.title3.weight(.bold))
                    Text(monitor.device.systemVersion).font(.caption).foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                if monitor.lowPowerMode {
                    StatusPill(text: "POUCA ENERGIA", color: Theme.warning)
                }
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                MetricTile(title: "Hz máx.", value: "\(monitor.maxFPS)", icon: "speedometer")
                MetricTile(title: "Painel", value: monitor.device.panel.shortName, icon: "rectangle.inset.filled")
                MetricTile(title: "Cores", value: monitor.gamutShortName, icon: "paintpalette")
                MetricTile(title: "HDR", value: monitor.supportsHDR ? "\(DisplayMonitor.decimal(monitor.potentialEDR))×" : "Não", icon: "sun.max")
            }
        }
        .padding(16)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.accent.opacity(0.35)))
    }
}
