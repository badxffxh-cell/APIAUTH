import SwiftUI

struct BrightnessView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @AppStorage("keepAwake") private var keepAwake = false

    private var brightnessBinding: Binding<Double> {
        Binding(get: { monitor.brightness }, set: { monitor.setBrightness($0) })
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PanelCard("Brilho da tela", systemImage: "sun.max.fill") {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(Int((monitor.brightness * 100).rounded()))%")
                            .font(.system(size: 48, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(Theme.accent)
                        Spacer()
                        Image(systemName: "sun.max.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.yellow.opacity(0.3 + monitor.brightness * 0.7))
                    }
                    HStack(spacing: 10) {
                        Image(systemName: "sun.min")
                        Slider(value: brightnessBinding, in: 0...1)
                        Image(systemName: "sun.max")
                    }
                    .foregroundStyle(Theme.textSecondary)

                    HStack(spacing: 8) {
                        ForEach([0.0, 0.25, 0.5, 0.75, 1.0], id: \.self) { level in
                            Button("\(Int(level * 100))%") { monitor.setBrightness(level) }
                                .buttonStyle(.bordered)
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    Text("Altera o brilho real do iPhone. O Brilho Automático pode reajustar depois.")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }

                PanelCard("Tela acesa", systemImage: "lock.open.fill") {
                    Toggle(isOn: $keepAwake) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Manter tela acesa")
                            Text("Impede o bloqueio automático enquanto o Painel estiver aberto.")
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }

                PanelCard("HDR", systemImage: "sparkles") {
                    InfoRow(label: "Suporte a HDR", value: monitor.supportsHDR ? "Sim" : "Não",
                            tint: monitor.supportsHDR ? Theme.accent : .white)
                    InfoRow(label: "Headroom EDR máximo", value: "\(DisplayMonitor.decimal(monitor.potentialEDR))×")
                    InfoRow(label: "Headroom EDR agora", value: "\(DisplayMonitor.decimal(monitor.currentEDR))×")
                    Text("O headroom diz quantas vezes um conteúdo HDR pode ficar mais claro que o branco normal. Ele diminui com brilho alto, calor ou Modo Pouca Energia.")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }

                PanelCard("Ajustes de brilho do sistema", systemImage: "gearshape.2.fill") {
                    ForEach(SettingsCatalog.settings(in: "Brilho").filter { $0.control != .app }) { setting in
                        SettingsPathRow(name: setting.name, path: setting.path, level: setting.control)
                    }
                    OpenSettingsButton()
                }

                if monitor.device.panel == .oled {
                    NoteView(text: "Em OLED, brilho muito baixo costuma usar PWM (cintilação). Se seus olhos cansam no escuro, deixe o brilho médio e ligue Reduzir Ponto Branco: a tela escurece sem descer tanto o brilho.")
                }
            }
            .padding()
        }
        .navigationTitle("Brilho")
        .appBackground()
        .onAppear { monitor.refresh() }
    }
}
