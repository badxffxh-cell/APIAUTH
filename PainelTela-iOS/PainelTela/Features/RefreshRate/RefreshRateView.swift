import SwiftUI

struct RefreshRateView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(RefreshRateLock.self) private var hzLock
    @Environment(ProfileStore.self) private var store
    @AppStorage("lockMaxHz") private var lockMaxHz = false
    @AppStorage("hzOverlay") private var hzOverlay = false
    @AppStorage("targetFPS") private var targetFPS = 0
    @AppStorage("motionSpeed") private var speed = 900.0
    @State private var stats = FrameStats()

    private var options: [Int] {
        [0, 120, 80, 60, 48, 30, 24].filter { $0 == 0 || $0 <= monitor.maxFPS }
    }

    private var effectiveTarget: Int {
        targetFPS == 0 ? monitor.maxFPS : min(targetFPS, monitor.maxFPS)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PanelCard("Hz extremo", systemImage: "bolt.horizontal.fill") {
                    Toggle(isOn: $lockMaxHz) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Travar no máximo (\(monitor.maxFPS) Hz)").font(.body.weight(.semibold))
                            Text("Mantém a tela no máximo enquanto o Painel está aberto: rolagem e animações sempre a \(monitor.maxFPS) Hz. Gasta mais bateria.")
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }

                    if hzLock.isRunning {
                        HStack {
                            BigMetric(title: "Tela agora (medido)", value: "\(Int(hzLock.measuredHz.rounded())) Hz",
                                      tint: hzLock.measuredHz >= Double(monitor.maxFPS) * 0.9 ? Theme.accent : Theme.warning)
                            BigMetric(title: "Tempo de quadro", value: "\(DisplayMonitor.decimal(hzLock.frameTimeMs)) ms")
                            BigMetric(title: "Máximo da tela", value: "\(monitor.maxFPS) Hz")
                        }
                    }

                    Toggle("Contador de Hz na tela (overlay)", isOn: $hzOverlay)
                        .font(.subheadline)
                        .disabled(!lockMaxHz)

                    Text("Os Hz são contados direto dos quadros que a tela entrega, sem estimativa. No sistema todo o ProMotion continua adaptativo: o iOS não deixa apps travarem 120 Hz fora deles.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                PanelCard("Checklist Super Smooth", systemImage: "checkmark.seal.fill") {
                    SuperSmoothChecklist()
                    Button {
                        store.apply(.smooth, monitor: monitor, forceShortcut: true)
                    } label: {
                        Label("Ativar modo Super Smooth", systemImage: "bolt.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    Text("Liga o Hz extremo e roda o atalho “\(store.shortcutName(for: .smooth))”, que desliga o Modo Pouca Energia e o Reduzir Movimento. “Limitar Taxa de Quadros” só dá para desligar em Ajustes.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                    OpenSettingsButton()
                }

                PanelCard("Teste de fluidez", systemImage: "speedometer") {
                    Picker("Taxa alvo", selection: $targetFPS) {
                        ForEach(options, id: \.self) { fps in
                            Text(fps == 0 ? "Máx" : "\(fps)").tag(fps)
                        }
                    }
                    .pickerStyle(.segmented)

                    MotionTestView(targetFPS: targetFPS, speed: speed) { stats = $0 }
                        .frame(height: 110)

                    HStack {
                        BigMetric(title: "Medido", value: "\(Int(stats.fps.rounded())) Hz", tint: Theme.accent)
                        BigMetric(title: "Tempo de quadro", value: "\(DisplayMonitor.decimal(stats.frameTimeMs)) ms")
                        BigMetric(title: "Alvo", value: "\(effectiveTarget) Hz")
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Velocidade: \(Int(speed)) pt/s")
                            .font(.caption).foregroundStyle(Theme.textSecondary)
                        Slider(value: $speed, in: 300...2400, step: 100)
                    }

                    Text("Compare 120, 60 e 30: os blocos-fantasma marcam a posição nos quadros anteriores. Mais Hz = fantasmas mais juntos = movimento mais nítido.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                PanelCard("Sua tela", systemImage: "display") {
                    InfoRow(label: "Tecnologia", value: monitor.refreshTechnology)
                    InfoRow(label: "Modo Pouca Energia",
                            value: monitor.lowPowerMode ? "Ativo — limita a 60 Hz" : "Desativado",
                            tint: monitor.lowPowerMode ? Theme.warning : .white)
                    InfoRow(label: "Temperatura", value: monitor.thermalName, tint: monitor.thermalTint)
                }
            }
            .padding()
        }
        .navigationTitle("Taxa de atualização")
        .appBackground()
        .onAppear { monitor.refresh() }
    }
}
