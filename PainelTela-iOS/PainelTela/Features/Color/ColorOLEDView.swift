import SwiftUI

struct ColorOLEDView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @AppStorage("oledBlack") private var oledBlack = true
    @AppStorage("previewVibrance") private var vibrance = 1.0
    @AppStorage("previewContrast") private var contrast = 1.0
    @State private var activePattern: TestPattern?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PanelCard("Painel de exibição", systemImage: "rectangle.inset.filled") {
                    InfoRow(label: "Tipo (estimado pelo modelo)", value: monitor.device.panel.name,
                            tint: monitor.device.panel == .oled ? Theme.accent : .white)
                    InfoRow(label: "Gama de cores", value: monitor.gamutName)
                    InfoRow(label: "HDR (headroom EDR máx.)",
                            value: monitor.supportsHDR ? "\(DisplayMonitor.decimal(monitor.potentialEDR))× acima do SDR" : "Sem HDR")
                    InfoRow(label: "Headroom EDR agora", value: "\(DisplayMonitor.decimal(monitor.currentEDR))×")
                    InfoRow(label: "Aparência do sistema", value: monitor.isDarkMode ? "Escura" : "Clara")
                    StatusRow(label: "Inverter cores", isOn: monitor.invertColors)
                    StatusRow(label: "Filtro tons de cinza", isOn: monitor.grayscale)
                    StatusRow(label: "Aumentar contraste", isOn: monitor.increaseContrast)
                }

                PanelCard("Modo OLED (neste app)", systemImage: "circle.lefthalf.filled") {
                    Toggle(isOn: $oledBlack) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Preto absoluto")
                            Text("Fundo #000000: em OLED os pixels ficam desligados, gastando menos bateria.")
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }

                PanelCard("Vibrância digital (pré-visualização)", systemImage: "camera.filters") {
                    VibrancePreview()
                        .saturation(vibrance)
                        .contrast(contrast)
                        .frame(height: 130)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    LabeledSlider(title: "Vibrância", value: $vibrance, range: 0...2, display: "\(Int(vibrance * 100))%")
                    LabeledSlider(title: "Contraste", value: $contrast, range: 0.5...1.5, display: "\(Int(contrast * 100))%")
                    Button("Restaurar padrão") {
                        vibrance = 1
                        contrast = 1
                    }
                    .font(.footnote)

                    NoteView(text: "O iOS não deixa apps mudarem a saturação do sistema. Esta prévia mostra o efeito. Para algo parecido no iPhone inteiro: Acessibilidade › Tela e Tamanho do Texto › Filtros de Cor › Matiz.",
                             systemImage: "exclamationmark.circle.fill", tint: Theme.warning)
                }

                PanelCard("Gama P3 x sRGB", systemImage: "paintpalette.fill") {
                    GamutComparison()
                    Text(monitor.gamut == .P3
                         ? "Sua tela é P3: o lado P3 deve parecer mais saturado."
                         : "Em telas sRGB os dois lados parecem iguais.")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }

                PanelCard("Padrões de teste em tela cheia", systemImage: "square.grid.3x3.fill") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(TestPattern.allCases) { pattern in
                            Button {
                                activePattern = pattern
                            } label: {
                                HStack(spacing: 10) {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(pattern.swatch)
                                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.white.opacity(0.25)))
                                        .overlay(Image(systemName: pattern.icon).font(.caption2).foregroundStyle(.white.opacity(0.8)))
                                        .frame(width: 30, height: 30)
                                    Text(pattern.title)
                                        .font(.caption.weight(.medium))
                                        .multilineTextAlignment(.leading)
                                        .foregroundStyle(.white)
                                    Spacer(minLength: 0)
                                }
                                .padding(10)
                                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text("Dica: aumente o brilho ao máximo para checar burn-in e uniformidade.")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }

                PanelCard("Ajustes de cor do sistema", systemImage: "gearshape.2.fill") {
                    ForEach(SettingsCatalog.settings(in: "Cor e OLED")) { setting in
                        SettingsPathRow(name: setting.name, path: setting.path, level: setting.control)
                    }
                    OpenSettingsButton()
                }
            }
            .padding()
        }
        .navigationTitle("Cor e OLED")
        .appBackground()
        .onAppear { monitor.refresh() }
        .fullScreenCover(item: $activePattern) { pattern in
            TestPatternScreen(pattern: pattern)
        }
    }
}

private struct LabeledSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let display: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title).font(.subheadline)
                Spacer()
                Text(display).font(.subheadline.monospacedDigit()).foregroundStyle(Theme.accent)
            }
            Slider(value: $value, in: range)
        }
    }
}

/// Cena colorida usada para pré-visualizar vibrância e contraste.
private struct VibrancePreview: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .pink],
                           startPoint: .leading, endPoint: .trailing)
            LinearGradient(colors: [.clear, .black.opacity(0.85)], startPoint: .top, endPoint: .bottom)
            HStack(spacing: 14) {
                Circle().fill(Color(red: 0.95, green: 0.75, blue: 0.62)).frame(width: 44)
                Circle().fill(Color(red: 0.2, green: 0.7, blue: 0.3)).frame(width: 44)
                Circle().fill(Color(red: 0.15, green: 0.4, blue: 0.95)).frame(width: 44)
                Circle().fill(Color(red: 0.98, green: 0.2, blue: 0.25)).frame(width: 44)
            }
            .offset(y: 30)
        }
    }
}

/// Lado a lado: cores primárias no limite do sRGB e no limite do Display P3.
private struct GamutComparison: View {
    private struct Row: Identifiable {
        let name: String
        let srgb: Color
        let p3: Color
        var id: String { name }
    }

    private let rows: [Row] = [
        Row(name: "Vermelho", srgb: Color(.sRGB, red: 1, green: 0, blue: 0), p3: Color(.displayP3, red: 1, green: 0, blue: 0)),
        Row(name: "Verde", srgb: Color(.sRGB, red: 0, green: 1, blue: 0), p3: Color(.displayP3, red: 0, green: 1, blue: 0)),
        Row(name: "Laranja", srgb: Color(.sRGB, red: 1, green: 0.5, blue: 0), p3: Color(.displayP3, red: 1, green: 0.5, blue: 0)),
    ]

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("sRGB").frame(maxWidth: .infinity)
                Text("Display P3").frame(maxWidth: .infinity)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.textSecondary)
            ForEach(rows) { row in
                HStack(spacing: 8) {
                    row.srgb.frame(height: 36).clipShape(RoundedRectangle(cornerRadius: 8))
                    row.p3.frame(height: 36).clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .accessibilityLabel(row.name)
            }
        }
    }
}
