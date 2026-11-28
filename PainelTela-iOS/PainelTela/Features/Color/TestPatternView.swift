import SwiftUI

enum TestPattern: String, CaseIterable, Identifiable {
    case black, white, red, green, blue, gray50, uniformity, gradient, blackLevels, whiteLevels, grid, cycle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .black: "Preto puro"
        case .white: "Branco"
        case .red: "Vermelho"
        case .green: "Verde"
        case .blue: "Azul"
        case .gray50: "Cinza 50%"
        case .uniformity: "Cinza 5% (uniformidade)"
        case .gradient: "Gradientes (banding)"
        case .blackLevels: "Níveis de preto"
        case .whiteLevels: "Níveis de branco"
        case .grid: "Grade de nitidez"
        case .cycle: "Ciclo automático"
        }
    }

    var detail: String {
        switch self {
        case .black: "Em OLED os pixels ficam apagados: a tela deve sumir no escuro."
        case .white: "Procure manchas, tons amarelados ou pixels mortos."
        case .red, .green, .blue: "Pixels presos aparecem como pontos de outra cor."
        case .gray50: "Revela marcas de burn-in (barra de status, teclado)."
        case .uniformity: "Cinza bem escuro: mostra mura e faixas típicas de OLED."
        case .gradient: "Degradês devem ser lisos, sem degraus visíveis."
        case .blackLevels: "Quantos quadrados perto do preto você enxerga? (black crush)"
        case .whiteLevels: "Quantos quadrados perto do branco você enxerga? (clipping)"
        case .grid: "Linhas de 1 pixel físico para checar nitidez."
        case .cycle: "Troca de cor a cada 1 s, para inspeção sem tocar."
        }
    }

    var icon: String {
        switch self {
        case .black: "circle.fill"
        case .white: "circle"
        case .red, .green, .blue: "drop.fill"
        case .gray50, .uniformity: "circle.lefthalf.filled"
        case .gradient: "square.stack.3d.down.forward"
        case .blackLevels: "moon.fill"
        case .whiteLevels: "sun.max.fill"
        case .grid: "grid"
        case .cycle: "arrow.triangle.2.circlepath"
        }
    }

    var swatch: Color {
        switch self {
        case .black: .black
        case .white: .white
        case .red: .red
        case .green: .green
        case .blue: .blue
        case .gray50: Color(white: 0.5)
        case .uniformity: Color(white: 0.05)
        default: Color(white: 0.25)
        }
    }

    var next: TestPattern {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 0
        return all[(index + 1) % all.count]
    }
}

/// Exibe um padrão de teste em tela cheia. Toque = próximo; toque longo ou botão = fechar.
struct TestPatternScreen: View {
    @Environment(\.dismiss) private var dismiss
    @State var pattern: TestPattern
    @State private var showHint = true
    @State private var hintTask: Task<Void, Never>?

    var body: some View {
        PatternCanvas(pattern: pattern)
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture {
                pattern = pattern.next
                flashHint()
            }
            .onLongPressGesture { dismiss() }
            .overlay(alignment: .bottom) {
                if showHint {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pattern.title).font(.subheadline.weight(.semibold))
                            Text("Toque: próximo · Toque longo: sair").font(.caption2).opacity(0.7)
                        }
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill").font(.title2)
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(14)
                    .background(.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                    .transition(.opacity)
                }
            }
            .statusBarHidden(true)
            .persistentSystemOverlays(.hidden)
            .onAppear { flashHint() }
            .onDisappear { hintTask?.cancel() }
    }

    private func flashHint() {
        withAnimation(.easeOut(duration: 0.15)) { showHint = true }
        hintTask?.cancel()
        hintTask = Task {
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.4)) { showHint = false }
        }
    }
}

struct PatternCanvas: View {
    let pattern: TestPattern
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        switch pattern {
        case .black, .white, .red, .green, .blue, .gray50, .uniformity:
            pattern.swatch
        case .gradient:
            VStack(spacing: 0) {
                LinearGradient(colors: [.black, .white], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [.black, .red], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [.black, .green], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [.black, .blue], startPoint: .leading, endPoint: .trailing)
            }
        case .blackLevels:
            LevelsView(background: .black, levels: [1, 2, 3, 4, 5, 6, 8, 10, 13, 16], textColor: .gray)
        case .whiteLevels:
            LevelsView(background: .white, levels: [254, 253, 252, 250, 248, 245, 242, 238, 234, 230], textColor: .gray)
        case .grid:
            Canvas { context, size in
                let line = 1 / displayScale
                var path = Path()
                var x: CGFloat = 0
                while x <= size.width {
                    path.addRect(CGRect(x: x, y: 0, width: line, height: size.height))
                    x += 20
                }
                var y: CGFloat = 0
                while y <= size.height {
                    path.addRect(CGRect(x: 0, y: y, width: size.width, height: line))
                    y += 20
                }
                context.fill(path, with: .color(.white.opacity(0.85)))
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                var cross = Path()
                cross.addRect(CGRect(x: center.x - 0.5, y: 0, width: 1, height: size.height))
                cross.addRect(CGRect(x: 0, y: center.y - 0.5, width: size.width, height: 1))
                context.fill(cross, with: .color(.red))
            }
            .background(Color.black)
        case .cycle:
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                let colors: [Color] = [.red, .green, .blue, .white, .black, Color(white: 0.5)]
                let index = Int(timeline.date.timeIntervalSinceReferenceDate) % colors.count
                colors[index]
            }
        }
    }
}

/// Quadrados com valores 8-bit próximos do preto ou do branco.
private struct LevelsView: View {
    let background: Color
    let levels: [Int]
    let textColor: Color

    var body: some View {
        ZStack {
            background
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                ForEach(levels, id: \.self) { level in
                    VStack(spacing: 6) {
                        Color(.sRGB, white: Double(level) / 255, opacity: 1)
                            .aspectRatio(1, contentMode: .fit)
                        Text("\(level)").font(.caption2.monospacedDigit()).foregroundStyle(textColor)
                    }
                }
            }
            .padding(24)
        }
    }
}
