import SwiftUI

/// "Ajustar cores da tela", no layout do painel de controle de GPU:
/// 1. Selecione a tela · 2. Modo de precisão de cor · 3. Aplicar melhorias de cor + imagem de referência.
/// Só tem controles que mudam a tela de verdade. O que o iOS não permite aparece como "Não existe".
struct DisplayColorView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(ProfileStore.self) private var store
    @AppStorage("keepAwake") private var keepAwake = false
    @State private var referenceImage = 1
    @State private var fullScreen: TestPattern?
    @State private var setupProfile: DisplayProfile?

    private var brightnessBinding: Binding<Double> {
        Binding(get: { monitor.brightness }, set: { monitor.setBrightness($0) })
    }

    private var referencePattern: TestPattern {
        switch referenceImage {
        case 2: .grayscaleSteps
        case 3: .gradient
        default: .colorBars
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Ajuste o brilho e as cores reais da tela do iPhone. Tudo aqui muda a tela de verdade; o que o iOS não permite aparece como “Não existe”.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)

                PanelCard("1. Selecione a tela", systemImage: "display") {
                    DisplayTile()
                }

                PanelCard("2. Modo de precisão de cor", systemImage: "scope") {
                    InfoRow(label: "Espaço de cor da tela", value: monitor.gamutName, tint: Theme.accent)
                    InfoRow(label: "HDR (headroom EDR)",
                            value: monitor.supportsHDR ? "Até \(DisplayMonitor.decimal(monitor.potentialEDR))× acima do SDR" : "Sem HDR")
                    StatusRow(label: "Aumentar Contraste", isOn: monitor.increaseContrast)
                    StatusRow(label: "Inverter cores", isOn: monitor.invertColors)
                    StatusRow(label: "Filtro tons de cinza", isOn: monitor.grayscale)

                    Button {
                        store.apply(.reference, monitor: monitor, forceShortcut: true)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: store.activeID == DisplayProfile.reference.id ? "checkmark.square.fill" : "square")
                                .font(.title3)
                            Text("Substituir pelo modo de referência (Cor Real)")
                                .font(.subheadline.weight(.semibold))
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(Theme.accent)
                        .padding(12)
                        .background(Theme.accentDim, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Text("A tela do iPhone sai de fábrica calibrada em Display P3 com branco D65. Cor real é desligar tudo o que altera essa calibração: True Tone, Night Shift, Filtros de Cor, Reduzir Ponto Branco, Inversão e Aumentar Contraste. O botão roda o atalho “\(store.shortcutName(for: .reference))”.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)

                    Button("Configurar o atalho Cor Real") { setupProfile = .reference }
                        .font(.footnote.weight(.semibold))
                }

                PanelCard("3. Aplicar melhorias de cor", systemImage: "slider.horizontal.3") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label("Brilho", systemImage: "sun.max.fill").font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(Int((monitor.brightness * 100).rounded()))%")
                                .font(.subheadline.monospacedDigit().weight(.semibold))
                                .foregroundStyle(Theme.accent)
                            StatusPill(text: "REAL", color: Theme.accent)
                        }
                        HStack(spacing: 10) {
                            Image(systemName: "sun.min").foregroundStyle(Theme.textSecondary)
                            Slider(value: brightnessBinding, in: 0...1)
                            Image(systemName: "sun.max").foregroundStyle(Theme.textSecondary)
                        }
                        HStack(spacing: 6) {
                            ForEach([0.0, 0.25, 0.5, 0.75, 1.0], id: \.self) { level in
                                Button("\(Int(level * 100))%") { monitor.setBrightness(level) }
                                    .buttonStyle(.bordered)
                                    .font(.caption2.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        Toggle("Manter tela acesa neste app", isOn: $keepAwake)
                            .font(.subheadline)
                    }

                    Divider().overlay(Theme.panelStroke)

                    ColorControlRow(icon: "thermometer.sun.fill", name: "Temperatura",
                                    system: "True Tone e Night Shift", level: .shortcut, state: nil)
                    ColorControlRow(icon: "paintpalette.fill", name: "Matiz",
                                    system: "Filtros de Cor › Matiz (deslizante real em Ajustes)", level: .manual,
                                    state: monitor.grayscale ? "Filtro ativo" : nil)
                    ColorControlRow(icon: "circle.lefthalf.filled", name: "Contraste",
                                    system: "Aumentar Contraste", level: .shortcut,
                                    state: monitor.increaseContrast ? "Ligado" : "Desligado")
                    ColorControlRow(icon: "sun.min.fill", name: "Nível de branco",
                                    system: "Reduzir Ponto Branco (escurece além do mínimo)", level: .shortcut, state: nil)
                    ColorControlRow(icon: "camera.filters", name: "Vibrância digital",
                                    system: "O iOS não tem esse ajuste", level: .unavailable, state: nil)
                    ColorControlRow(icon: "waveform.path", name: "Gama",
                                    system: "O iOS não tem esse ajuste", level: .unavailable, state: nil)

                    NoteView(text: "Acesso rápido real: em Ajustes › Acessibilidade › Atalho de Acessibilidade, marque Filtros de Cor e Reduzir Ponto Branco. Três cliques no botão lateral ligam e desligam na hora, em qualquer app.")
                    OpenSettingsButton()
                }

                PanelCard("Imagem de referência", systemImage: "photo.on.rectangle") {
                    Picker("Imagem de referência", selection: $referenceImage) {
                        Text("1 · Barras").tag(1)
                        Text("2 · Cinza").tag(2)
                        Text("3 · Degradê").tag(3)
                    }
                    .pickerStyle(.segmented)

                    Button {
                        fullScreen = referencePattern
                    } label: {
                        PatternCanvas(pattern: referencePattern)
                            .aspectRatio(16 / 9, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.caption.weight(.bold))
                                    .padding(6)
                                    .background(.black.opacity(0.6), in: Circle())
                                    .padding(8)
                            }
                    }
                    .buttonStyle(.plain)

                    Text(referencePattern.detail)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .padding()
        }
        .navigationTitle("Ajustar cores da tela")
        .appBackground()
        .onAppear { monitor.refresh() }
        .fullScreenCover(item: $fullScreen) { pattern in
            TestPatternScreen(pattern: pattern)
        }
        .sheet(item: $setupProfile) { profile in
            ProfileDetailView(profile: profile)
        }
    }
}

/// Cartão da tela selecionada, como o ícone de monitor do painel de GPU.
struct DisplayTile: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(RefreshRateLock.self) private var hzLock

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "iphone")
                .font(.system(size: 34))
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 3) {
                Text("Tela integrada").font(.headline)
                Text("\(monitor.device.marketingName) · \(monitor.device.panel.shortName) · \(monitor.maxFPS) Hz · \(monitor.gamutShortName)")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                if hzLock.isRunning {
                    Text("Agora: \(Int(hzLock.measuredHz.rounded())) Hz")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.accent)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent)
        }
        .padding(12)
        .background(Theme.accentDim, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.accent.opacity(0.5)))
    }
}

/// Linha de um controle de cor: nome no estilo do painel de GPU → ajuste real do iOS correspondente.
private struct ColorControlRow: View {
    let icon: String
    let name: String
    let system: String
    let level: ControlLevel
    let state: String?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(level == .unavailable ? Color.gray : Theme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(name).font(.subheadline.weight(.medium))
                    if let state {
                        Text("· \(state)").font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                }
                Text(system).font(.caption).foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 8)
            StatusPill(text: level.label.uppercased(), color: level.color)
        }
        .opacity(level == .unavailable ? 0.7 : 1)
    }
}
