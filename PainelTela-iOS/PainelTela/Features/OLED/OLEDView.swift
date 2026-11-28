import SwiftUI
import UIKit

/// Opções OLED reais: tema escuro do sistema, preto absoluto no app,
/// papel de parede #000000 na resolução nativa e testes de tela.
struct OLEDView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(ProfileStore.self) private var store
    @AppStorage("oledBlack") private var oledBlack = true
    @State private var wallpaper: Image?
    @State private var activePattern: TestPattern?
    @State private var setupProfile: DisplayProfile?

    private let oledTests: [TestPattern] = [.black, .blackLevels, .uniformity, .gray50, .white, .red, .green, .blue, .cycle]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PanelCard("Sua tela", systemImage: "rectangle.inset.filled") {
                    InfoRow(label: "Tipo (pelo modelo)", value: monitor.device.panel.name,
                            tint: monitor.device.panel == .oled ? Theme.accent : Theme.warning)
                    InfoRow(label: "Aparência do sistema", value: monitor.isDarkMode ? "Escura" : "Clara",
                            tint: monitor.isDarkMode ? Theme.accent : Theme.warning)
                    StatusRow(label: "Inverter cores", isOn: monitor.invertColors)
                    if monitor.device.panel == .lcd {
                        NoteView(text: "Sua tela é LCD: o preto não apaga os pixels, porque a luz de fundo continua acesa. As opções funcionam, mas não economizam bateria como em OLED.",
                                 systemImage: "exclamationmark.triangle.fill", tint: Theme.warning)
                    }
                }

                PanelCard("Modo OLED", systemImage: "moon.fill") {
                    Button {
                        store.apply(.oled, monitor: monitor, forceShortcut: true)
                    } label: {
                        Label("Ativar modo OLED no iPhone", systemImage: "moon.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Text("Liga a Aparência Escura no sistema pelo atalho “\(store.shortcutName(for: .oled))” e o preto absoluto aqui no app.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                    Button("Configurar o atalho OLED") { setupProfile = .oled }
                        .font(.footnote.weight(.semibold))

                    Divider().overlay(Theme.panelStroke)

                    Toggle(isOn: $oledBlack) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Preto absoluto neste app")
                            Text("Fundo #000000: pixels desligados.")
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }

                PanelCard("Papel de parede preto puro", systemImage: "photo.fill") {
                    HStack(spacing: 14) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.black)
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.white.opacity(0.25)))
                            .frame(width: 54, height: 110)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("#000000 · \(monitor.resolutionText)").font(.subheadline.weight(.medium))
                            Text("Em OLED, pixel preto fica apagado: zero consumo e contraste infinito na Tela de Bloqueio, na Tela de Início e na Tela Sempre Ativa.")
                                .font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                    if let wallpaper {
                        ShareLink(item: wallpaper, preview: SharePreview("Papel de parede OLED", image: wallpaper)) {
                            Label("Salvar papel de parede preto", systemImage: "square.and.arrow.down")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                    Text("Toque em “Salvar Imagem” e depois defina em Ajustes › Papel de Parede.")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }

                PanelCard("Mais opções OLED do iPhone", systemImage: "gearshape.2.fill") {
                    ForEach(SettingsCatalog.settings(in: "OLED").filter { $0.control != .app }) { setting in
                        VStack(alignment: .leading, spacing: 4) {
                            SettingsPathRow(name: setting.name, path: setting.path, level: setting.control)
                            if let note = setting.note {
                                Text(note).font(.caption2).foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                    OpenSettingsButton()
                }

                PanelCard("Testes de tela OLED", systemImage: "square.grid.3x3.fill") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(oledTests) { pattern in
                            Button {
                                activePattern = pattern
                            } label: {
                                HStack(spacing: 10) {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(pattern.swatch)
                                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.white.opacity(0.25)))
                                        .frame(width: 28, height: 28)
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
                    Text("Preto puro: a tela deve sumir no escuro. Cinza 5% e 50% com brilho alto mostram burn-in e manchas.")
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                }
            }
            .padding()
        }
        .navigationTitle("OLED")
        .appBackground()
        .onAppear {
            monitor.refresh()
            if wallpaper == nil { wallpaper = Self.makeBlackWallpaper(size: monitor.nativeResolution) }
        }
        .fullScreenCover(item: $activePattern) { pattern in
            TestPatternScreen(pattern: pattern)
        }
        .sheet(item: $setupProfile) { profile in
            ProfileDetailView(profile: profile)
        }
    }

    /// Gera um PNG preto puro na resolução nativa (retrato) da tela.
    private static func makeBlackWallpaper(size: CGSize) -> Image {
        let pixels = size == .zero ? CGSize(width: 1290, height: 2796) : size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: pixels, format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: pixels))
        }
        return Image(uiImage: image)
    }
}
