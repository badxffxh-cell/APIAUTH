import SwiftUI

enum AnimationCurve: String, CaseIterable, Identifiable {
    case spring = "Mola"
    case smooth = "Suave"
    case snappy = "Rápida"
    case linear = "Linear"

    var id: String { rawValue }

    var baseDuration: Double {
        switch self {
        case .spring: 0.55
        case .smooth: 0.5
        case .snappy: 0.3
        case .linear: 0.5
        }
    }

    func animation(speed: Double) -> Animation {
        let base: Animation = switch self {
        case .spring: .spring(response: 0.55, dampingFraction: 0.68)
        case .smooth: .smooth(duration: 0.5)
        case .snappy: .snappy(duration: 0.3)
        case .linear: .linear(duration: 0.5)
        }
        return base.speed(speed)
    }
}

struct AnimationLabView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(ProfileStore.self) private var store
    @AppStorage("animSpeed") private var speed = 1.0
    @AppStorage("animCurve") private var curveRaw = AnimationCurve.smooth.rawValue
    @State private var flipped = false

    private var curve: AnimationCurve { AnimationCurve(rawValue: curveRaw) ?? .smooth }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PanelCard("Movimento do sistema", systemImage: "figure.walk.motion") {
                    StatusRow(label: "Reduzir Movimento", isOn: monitor.reduceMotion)
                    StatusRow(label: "Preferir Transições Cruzadas", isOn: monitor.crossFade)
                    StatusRow(label: "Reprodução automática de vídeo", isOn: monitor.videoAutoplay)
                    StatusRow(label: "Reduzir Transparência", isOn: monitor.reduceTransparency)
                    Text("Valores lidos ao vivo do iOS: mude em Ajustes e volte aqui.")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }

                PanelCard("Laboratório de animação (neste app)", systemImage: "wand.and.rays") {
                    Picker("Curva", selection: $curveRaw) {
                        ForEach(AnimationCurve.allCases) { Text($0.rawValue).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text("Velocidade")
                            Spacer()
                            Text("\(DisplayMonitor.decimal(speed, digits: 2))×")
                                .monospacedDigit()
                                .foregroundStyle(Theme.accent)
                        }
                        .font(.subheadline)
                        Slider(value: $speed, in: 0.25...3, step: 0.25)
                        Text("Duração efetiva: \(DisplayMonitor.decimal(curve.baseDuration / speed, digits: 2)) s")
                            .font(.caption).foregroundStyle(Theme.textSecondary)
                    }

                    ZStack(alignment: flipped ? .trailing : .leading) {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                            .frame(height: 96)
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Theme.accent.gradient)
                            .frame(width: 72, height: 72)
                            .rotationEffect(.degrees(flipped ? 180 : 0))
                            .scaleEffect(flipped ? 0.8 : 1)
                            .padding(12)
                    }

                    Button {
                        withAnimation(curve.animation(speed: speed)) { flipped.toggle() }
                    } label: {
                        Label("Reproduzir", systemImage: "play.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    if monitor.reduceMotion {
                        Text("Reduzir Movimento está ligado: o iOS troca a maioria das animações por esmaecimentos. O laboratório continua tocando para comparação.")
                            .font(.caption).foregroundStyle(Theme.warning)
                    }
                }

                PanelCard("Super Smooth no iPhone", systemImage: "checkmark.seal.fill") {
                    SuperSmoothChecklist()
                    Button {
                        store.apply(.smooth, monitor: monitor, forceShortcut: true)
                    } label: {
                        Label("Ativar modo Super Smooth", systemImage: "bolt.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }

                PanelCard("Ajustes de animação do iPhone", systemImage: "gearshape.2.fill") {
                    ForEach(SettingsCatalog.settings(in: "Animações").filter { $0.control != .app }) { setting in
                        VStack(alignment: .leading, spacing: 4) {
                            SettingsPathRow(name: setting.name, path: setting.path, level: setting.control)
                            if let note = setting.note {
                                Text(note).font(.caption2).foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                    OpenSettingsButton()
                }

                NoteView(text: "As animações do iPhone ficam mais lisas com 120 Hz liberado (sem Modo Pouca Energia e sem Limitar Taxa de Quadros) e com Reduzir Movimento desligado. O iOS não tem “escala de animação” como o Android, então a velocidade das animações do sistema não muda. As animações deste app rodam a até \(monitor.maxFPS) Hz.")
            }
            .padding()
        }
        .navigationTitle("Animações")
        .appBackground()
        .onAppear { monitor.refresh() }
    }
}
