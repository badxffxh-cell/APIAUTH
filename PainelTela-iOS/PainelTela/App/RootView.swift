import SwiftUI

/// Páginas do painel, organizadas como a árvore "Selecione uma tarefa" de um painel de controle de GPU.
enum PanelPage: String, Hashable, CaseIterable, Identifiable {
    case color, refresh, oled, animation, modes, report

    var id: Self { self }

    var title: String {
        switch self {
        case .color: "Ajustar cores da tela"
        case .refresh: "Taxa de atualização (Hz)"
        case .oled: "OLED"
        case .animation: "Animações Super Smooth"
        case .modes: "Modos"
        case .report: "Confirmação de configuração"
        }
    }

    var subtitle: String {
        switch self {
        case .color: "Brilho real, modo Cor Real e imagem de referência"
        case .refresh: "Hz extremo, contador real de Hz e checklist"
        case .oled: "Tema escuro, preto absoluto e papel de parede #000"
        case .animation: "Animações completas a 120 Hz"
        case .modes: "Cor Real, Super Smooth, OLED, Bateria, Noturno"
        case .report: "Tudo o que o iPhone permite (e não permite) ajustar"
        }
    }

    var icon: String {
        switch self {
        case .color: "paintpalette.fill"
        case .refresh: "speedometer"
        case .oled: "moon.fill"
        case .animation: "wand.and.rays"
        case .modes: "slider.horizontal.3"
        case .report: "checklist"
        }
    }
}

struct RootView: View {
    @Environment(ProfileStore.self) private var store
    @Environment(RefreshRateLock.self) private var hzLock
    @AppStorage("hzOverlay") private var hzOverlay = false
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
                    row(.color)
                    row(.refresh)
                    row(.oled)
                }
                Section("Movimento") {
                    row(.animation)
                }
                Section("Modos") {
                    row(.modes)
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
        .overlay(alignment: .topTrailing) {
            if hzOverlay && hzLock.isRunning {
                HzBadge(hz: hzLock.measuredHz)
                    .padding(.trailing, 14)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottom) {
            if let banner = store.banner {
                Text(banner)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Theme.panel, in: Capsule())
                    .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.5)))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onTapGesture { store.banner = nil }
            }
        }
        .animation(.smooth, value: store.banner)
        .task(id: store.banner) {
            guard store.banner != nil else { return }
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            store.banner = nil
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
        case .color: DisplayColorView()
        case .refresh: RefreshRateView()
        case .oled: OLEDView()
        case .animation: AnimationLabView()
        case .modes: ProfilesView()
        case .report: ReportView()
        }
    }
}

/// Contador de Hz por cima de tudo, como um overlay de FPS.
struct HzBadge: View {
    let hz: Double

    var body: some View {
        Text("\(Int(hz.rounded())) Hz")
            .font(.caption.weight(.bold).monospacedDigit())
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.black.opacity(0.85), in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.6)))
    }
}

/// Resumo rápido do display no topo da barra lateral.
struct DashboardHeader: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(RefreshRateLock.self) private var hzLock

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
                } else if hzLock.isRunning {
                    StatusPill(text: "HZ EXTREMO", color: Theme.accent)
                }
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                MetricTile(title: hzLock.isRunning ? "Hz agora" : "Hz máx.",
                           value: hzLock.isRunning ? "\(Int(hzLock.measuredHz.rounded()))" : "\(monitor.maxFPS)",
                           icon: "speedometer")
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
