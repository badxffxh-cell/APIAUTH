import SwiftUI

struct ProfilesView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(ProfileStore.self) private var store
    @State private var editing: DisplayProfile?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(DisplayProfile.all) { profile in
                    ProfileCard(profile: profile, isActive: store.activeID == profile.id) {
                        withAnimation(.snappy) { store.apply(profile, monitor: monitor) }
                    } onDetails: {
                        editing = profile
                    }
                }

                NoteView(text: "Cada modo muda o iPhone de verdade: o app aplica na hora o que pode (brilho, Hz extremo, preto OLED) e roda um atalho seu do app Atalhos para o resto (True Tone, Night Shift, Aparência, Modo Pouca Energia, Reduzir Movimento…). Crie cada atalho uma vez: toque em “Configurar” para ver o passo a passo.")
            }
            .padding()
        }
        .navigationTitle("Modos")
        .appBackground()
        .sheet(item: $editing) { profile in
            ProfileDetailView(profile: profile)
        }
    }
}

private struct ProfileCard: View {
    let profile: DisplayProfile
    let isActive: Bool
    let onApply: () -> Void
    let onDetails: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: profile.icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(profile.tint)
                    .frame(width: 44, height: 44)
                    .background(profile.tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(profile.name).font(.headline)
                        if isActive { StatusPill(text: "ATIVO", color: Theme.accent) }
                    }
                    Text(profile.summary).font(.caption).foregroundStyle(Theme.textSecondary)
                }
            }
            HStack(spacing: 8) {
                if profile.lockMaxHz == true {
                    StatusPill(text: "HZ EXTREMO", color: Theme.accent)
                }
                if profile.oledBlack == true {
                    StatusPill(text: "PRETO OLED", color: .white)
                }
                if let brightness = profile.brightness {
                    StatusPill(text: "BRILHO \(Int(brightness * 100))%", color: .white)
                }
                StatusPill(text: "\(profile.steps.count) NO SISTEMA", color: Theme.info)
            }
            HStack(spacing: 10) {
                Button(action: onApply) {
                    Label("Ativar", systemImage: "checkmark").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button(action: onDetails) {
                    Label("Configurar", systemImage: "slider.horizontal.3").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(16)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isActive ? profile.tint.opacity(0.7) : Theme.panelStroke, lineWidth: isActive ? 1.5 : 1)
        )
    }
}

struct ProfileDetailView: View {
    let profile: DisplayProfile
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(ProfileStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var shortcutName = ""
    @State private var runsShortcut = false

    var body: some View {
        NavigationStack {
            Form {
                Section("O app muda direto") {
                    InfoRow(label: "Hz extremo no app", value: profile.lockMaxHz.map { $0 ? "Liga" : "Desliga" } ?? "Não altera")
                    InfoRow(label: "Preto absoluto no app", value: profile.oledBlack.map { $0 ? "Liga" : "Desliga" } ?? "Não altera")
                    InfoRow(label: "Brilho", value: profile.brightness.map { "\(Int($0 * 100))%" } ?? "Não altera")
                }
                .listRowBackground(Theme.panel)

                Section {
                    ForEach(profile.steps, id: \.self) { step in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.action).font(.subheadline.weight(.medium))
                            Text(step.value).font(.caption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                } header: {
                    Text("O atalho muda no iPhone (app Atalhos)")
                } footer: {
                    Text("Os nomes podem variar um pouco conforme a versão do iOS. Busque pela palavra principal (ex.: “Night Shift”).")
                }
                .listRowBackground(Theme.panel)

                Section {
                    TextField("Nome do atalho", text: $shortcutName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                    Toggle("Executar atalho ao ativar", isOn: $runsShortcut)
                } header: {
                    Text("Atalho do perfil")
                } footer: {
                    Text("O nome precisa ser idêntico ao do app Atalhos. Ao aplicar, o iPhone abre o Atalhos, executa e volta para cá.")
                }
                .listRowBackground(Theme.panel)

                Section("Como criar o atalho") {
                    Label("Abra o app Atalhos e toque em +.", systemImage: "1.circle.fill")
                    Label("Adicione as ações listadas acima, com os valores indicados.", systemImage: "2.circle.fill")
                    Label("Renomeie o atalho para “\(shortcutName)”.", systemImage: "3.circle.fill")
                    Label("Volte aqui e toque em Ativar.", systemImage: "4.circle.fill")
                    Button {
                        SystemLinks.openShortcutsApp()
                    } label: {
                        Label("Abrir o app Atalhos", systemImage: "square.stack.3d.up.fill")
                    }
                }
                .listRowBackground(Theme.panel)

                Section {
                    Button {
                        save()
                        store.apply(profile, monitor: monitor)
                        dismiss()
                    } label: {
                        Label("Ativar modo \(profile.name)", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(profile.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") {
                        save()
                        dismiss()
                    }
                }
            }
            .onAppear {
                shortcutName = store.shortcutName(for: profile)
                runsShortcut = store.runsShortcut(for: profile)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        store.setShortcutName(shortcutName, for: profile)
        store.setRunsShortcut(runsShortcut, for: profile)
    }
}
