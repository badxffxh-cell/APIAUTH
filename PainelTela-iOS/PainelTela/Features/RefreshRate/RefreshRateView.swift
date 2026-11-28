import SwiftUI

struct RefreshRateView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @AppStorage("targetFPS") private var targetFPS = 0
    @AppStorage("motionSpeed") private var speed = 900.0
    @State private var stats = FrameStats()

    private var options: [Int] {
        [0, 120, 80, 60, 48, 30, 24].filter { $0 == 0 || $0 <= monitor.maxFPS }
    }

    private var effectiveTarget: Int {
        targetFPS == 0 ? monitor.maxFPS : min(targetFPS, monitor.maxFPS)
    }

    /// Pediu mais que 60 Hz numa tela ProMotion, mas o sistema está entregando ~60.
    private var looksCapped: Bool {
        monitor.isProMotion && effectiveTarget > 60 && stats.fps > 0 && stats.fps < 70
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PanelCard("Painel da tela", systemImage: "display") {
                    InfoRow(label: "Taxa máxima", value: "\(monitor.maxFPS) Hz", tint: Theme.accent)
                    InfoRow(label: "Tecnologia", value: monitor.refreshTechnology)
                    InfoRow(label: "Modo Pouca Energia",
                            value: monitor.lowPowerMode ? "Ativo — limita a 60 Hz" : "Desativado",
                            tint: monitor.lowPowerMode ? Theme.warning : .white)
                    InfoRow(label: "Temperatura", value: monitor.thermalName, tint: monitor.thermalTint)
                }

                PanelCard("Taxa de quadros (neste app)", systemImage: "speedometer") {
                    Picker("Taxa alvo", selection: $targetFPS) {
                        ForEach(options, id: \.self) { fps in
                            Text(fps == 0 ? "Máx" : "\(fps)").tag(fps)
                        }
                    }
                    .pickerStyle(.segmented)

                    MotionTestView(targetFPS: targetFPS, speed: speed) { stats = $0 }
                        .frame(height: 110)

                    HStack {
                        BigMetric(title: "Medido", value: "\(Int(stats.fps.rounded())) Hz",
                                  tint: looksCapped ? Theme.warning : Theme.accent)
                        BigMetric(title: "Tempo de quadro", value: "\(DisplayMonitor.decimal(stats.frameTimeMs)) ms")
                        BigMetric(title: "Alvo", value: "\(effectiveTarget) Hz")
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Velocidade do teste: \(Int(speed)) pt/s")
                            .font(.caption).foregroundStyle(Theme.textSecondary)
                        Slider(value: $speed, in: 300...2400, step: 100)
                    }

                    Text("Os blocos-fantasma marcam a posição nos quadros anteriores. Mais Hz = fantasmas mais juntos = movimento mais nítido.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                if looksCapped {
                    NoteView(
                        text: "Você pediu \(effectiveTarget) Hz, mas a tela está entregando cerca de 60 Hz. Causas comuns: Modo Pouca Energia ligado, “Limitar Taxa de Quadros” ativo em Acessibilidade › Movimento, ou o aparelho está quente.",
                        systemImage: "exclamationmark.triangle.fill",
                        tint: Theme.warning
                    )
                }

                PanelCard("Ajustes do sistema que afetam os Hz", systemImage: "gearshape.2.fill") {
                    ForEach(SettingsCatalog.settings(in: "Taxa de atualização").filter { $0.control != .app }) { setting in
                        SettingsPathRow(name: setting.name, path: setting.path, level: setting.control)
                    }
                    OpenSettingsButton()
                }

                NoteView(text: "O iOS não permite que um app fixe a taxa de atualização do sistema inteiro. O ProMotion decide sozinho entre 1 e 120 Hz conforme o conteúdo. Aqui você controla e mede os Hz dentro do app, e pode liberar o máximo no sistema desligando o Modo Pouca Energia e o Limitar Taxa de Quadros.")
            }
            .padding()
        }
        .navigationTitle("Taxa de atualização")
        .appBackground()
        .onAppear { monitor.refresh() }
    }
}
