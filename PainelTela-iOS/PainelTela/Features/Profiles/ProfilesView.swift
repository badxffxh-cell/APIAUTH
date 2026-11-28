import SwiftUI

struct ProfilesView: View {
    @Environment(DisplayMonitor.self) private var monitor
    @Environment(ProfileStore.self) private var store
    @State private var editing: DisplayProfile?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let banner = store.banner {
                    NoteView(text: banner, systemImage: "checkmark.circle.fill", tint: Theme.accent)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                ForEach(DisplayProfile.all) { profile in
                    ProfileCard(profile: profile, isActive: store.activeID == profile.id) {
                        withAnimation(.snappy) { store.apply(profile, monitor: monitor) }
                    } onDetails: {
                        editing = profile
                    }
                }

                NoteView(text: "Cada perfil aplica na hora o que o app consegue (brilho e Hz no app). Para mudar ajustes do sistema — Modo Pouca Energia, Aparência, True Tone, Night Shift, Reduzir Movimento — crie o atalho do perfil no app Atalhos e ative “Executar atalho”. Toque em “Configurar” para ver o passo a passo.")
            }
            .padding()
        }
        .navigationTitle("Perfis")
        .appBackground()
        .sheet(item: $editing) { profile in
            ProfileDetailView(profile: profile)
        }
        .task(id: store.banner) {
            guard store.banner != nil else { return }
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            withAnimation { store.banner = nil }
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
                StatusPill(text: profile.targetFPS == 0 ? "HZ MÁX" : "\(profile.targetFPS) HZ", color: .white)
                if let brightness = profile.brightness {
                    StatusPill(text: "BRILHO \(Int(brightness * 100))%", color: .white)
                }
                StatusPill(text: "\(profile.steps.count) AJUSTES DO SISTEMA", color: Theme.info)
            }
            HStack(spacing: 10) {
                Button(action: onApply) {
                    Label("Aplicar", systemImage: "checkmark").frame(maxWidth: .infinity)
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
                Section("Aplicado direto pelo app") {
                    InfoRow(label: "Taxa de quadros no app", value: profile.targetFPS == 0 ? "Máxima da tela" : "\(profile.targetFPS) Hz")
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
                    Text("Ações do atalho (app Atalhos)")
                } footer: {
                    Text("Os nomes podem variar um pouco conforme a versão do iOS. Busque pela palavra principal (ex.: “Night Shift”).")
                }
                .listRowBackground(Theme.panel)

                Section {
                    TextField("Nome do atalho", text: $shortcutName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                    Toggle("Executar atalho ao aplicar", isOn: $runsShortcut)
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
                    Label("Volte aqui, ative “Executar atalho” e toque em Aplicar.", systemImage: "4.circle.fill")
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
                        Label("Aplicar perfil \(profile.name)", systemImage: "checkmark.circle.fill")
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
