import SwiftUI

struct ContentView: View {
    @Bindable var controller: BulbController
    @State private var shaderSearch = ""
    @State private var selectedCategory: ShaderCategory = .all
    @State private var newProfileName = ""
    @State private var editingProfile: BulbProfile?
    @State private var editingName = ""

    var body: some View {
        ZStack {
            SoftAuroraView(
                primaryColor: controller.shaderPrimaryColor,
                secondaryColor: controller.shaderSecondaryColor,
                brightness: Float(controller.brightness / 100.0),
                isPoweredOn: controller.isPoweredOn,
                shader: controller.selectedShader
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                headerCard
                modeSegmentedBar
                mainControlCard
                footerBar
            }
            .padding(20)
        }
        .frame(minWidth: 440, maxWidth: 490, minHeight: 705, maxHeight: 760)
        .sheet(isPresented: $controller.showLANSettings) {
            lanSettingsSheet
        }
        .sheet(isPresented: $controller.showShaderGallery) {
            shaderGallerySheet
        }
        .sheet(isPresented: $controller.showSaveProfile) {
            saveProfileSheet
        }
        .sheet(isPresented: $controller.showProfileManager) {
            profileManagerSheet
        }
    }

    private var headerCard: some View {
        BinauralGlassPanel(cornerRadius: 22, padding: 16, accentGlow: controller.swiftAccentColor) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(controller.isPoweredOn ? controller.swiftAccentColor.opacity(0.28) : Color.white.opacity(0.06))
                        .frame(width: 48, height: 48)
                        .shadow(color: controller.isPoweredOn ? controller.swiftAccentColor.opacity(0.65) : .clear, radius: 14)
                    Image(systemName: controller.isPoweredOn ? "lightbulb.fill" : "lightbulb.slash")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(controller.isPoweredOn ? .white : .white.opacity(0.45))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(controller.deviceName)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    BinauralPillBadge(
                        text: controller.statusMessage,
                        dotColor: controller.isConnectedLAN ? .green : .orange
                    )
                }

                Spacer()

                Button {
                    controller.togglePower()
                } label: {
                    Image(systemName: "power")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(controller.isPoweredOn ? .white : .white.opacity(0.55))
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(controller.isPoweredOn ? controller.swiftAccentColor.opacity(0.55) : Color.white.opacity(0.08))
                        )
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.24), lineWidth: 1))
                        .shadow(color: controller.isPoweredOn ? controller.swiftAccentColor.opacity(0.5) : .clear, radius: 10)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var modeSegmentedBar: some View {
        HStack(spacing: 8) {
            ForEach(BulbMode.allCases) { item in
                let selected = controller.mode == item
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        controller.selectMode(item)
                    }
                } label: {
                    Text(item.rawValue)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(selected ? .white : .white.opacity(0.62))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(selected ? Color.white.opacity(0.16) : Color.white.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.white.opacity(selected ? 0.28 : 0.08), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var mainControlCard: some View {
        BinauralGlassPanel(cornerRadius: 24, padding: 18, accentGlow: controller.swiftAccentColor) {
            VStack(spacing: 16) {
                switch controller.mode {
                case .colour:
                    HSVColorWheel(
                        hue: $controller.hue,
                        saturation: $controller.saturation,
                        onDrag: { controller.scheduleDebouncedCommit() },
                        onCommit: {
                            controller.resetAutoHueCountdown()
                            controller.commitCurrentState()
                        }
                    )
                    .frame(width: 204, height: 204)
                    .padding(.top, 2)

                    BinauralSlider(
                        title: "SATURAÇÃO",
                        valueText: "\(Int(round(controller.saturation * 100)))%",
                        value: Binding(
                            get: { controller.saturation * 100.0 },
                            set: { controller.saturation = max(0, min(1, $0 / 100.0)) }
                        ),
                        range: 0...100,
                        gradient: LinearGradient(
                            colors: [
                                .white.opacity(0.85),
                                Color(hue: controller.hue / 360.0, saturation: 1.0, brightness: 1.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        onEditingChanged: { editing in
                            if !editing { controller.commitCurrentState() }
                            else { controller.scheduleDebouncedCommit() }
                        }
                    )

                    BinauralSlider(
                        title: "BRILHO",
                        valueText: "\(Int(controller.brightness))%",
                        value: $controller.brightness,
                        range: 1...100,
                        gradient: LinearGradient(
                            colors: [.white.opacity(0.15), controller.swiftAccentColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        onEditingChanged: { editing in
                            if !editing { controller.commitCurrentState() }
                            else { controller.scheduleDebouncedCommit() }
                        }
                    )

                    AutoHueToggleButton(
                        isActive: controller.isAutoHueActive,
                        currentHue: controller.normalizedHueInt,
                        nextHue: controller.nextAutoHueInt,
                        secondsRemaining: controller.autoHueSecondsRemaining,
                        intervalSeconds: BulbController.autoHueIntervalSeconds,
                        progress: controller.autoHueProgress,
                        accentColor: controller.swiftAccentColor,
                        action: {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                                controller.toggleAutoHue()
                            }
                        }
                    )

                case .white:
                    WhiteTemperatureArc(
                        kelvinPct: $controller.kelvinPct,
                        onDrag: { controller.scheduleDebouncedCommit() },
                        onCommit: { controller.commitCurrentState() }
                    )
                    .frame(width: 210, height: 210)
                    .padding(.top, 2)

                    BinauralSlider(
                        title: "INTENSIDADE",
                        valueText: "\(Int(controller.brightness))%",
                        value: $controller.brightness,
                        range: 1...100,
                        gradient: LinearGradient(
                            colors: [.white.opacity(0.15), .white.opacity(0.92)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        onEditingChanged: { editing in
                            if !editing { controller.commitCurrentState() }
                            else { controller.scheduleDebouncedCommit() }
                        }
                    )

                case .scenes:
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(controller.presets) { preset in
                            Button {
                                controller.applyPreset(preset)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Circle()
                                            .fill(
                                                LinearGradient(
                                                    colors: [
                                                        Color(red: Double(preset.primary.x), green: Double(preset.primary.y), blue: Double(preset.primary.z)),
                                                        Color(red: Double(preset.secondary.x), green: Double(preset.secondary.y), blue: Double(preset.secondary.z)),
                                                    ],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .frame(width: 14, height: 14)
                                        Spacer()
                                    }
                                    Text(preset.name)
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text(preset.subtitle)
                                        .font(.system(size: 10.5, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.62))
                                        .lineLimit(1)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.white.opacity(0.08))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.15), lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var footerBar: some View {
        HStack(spacing: 8) {
            Button {
                controller.showShaderGallery = true
            } label: {
                Label("\(controller.selectedShader.title) · 37", systemImage: "sparkles")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.20), lineWidth: 1))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                newProfileName = controller.suggestedProfileName()
                controller.showSaveProfile = true
            } label: {
                Label("Salvar", systemImage: "plus.circle.fill")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.95))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(controller.swiftAccentColor.opacity(0.32))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.26), lineWidth: 1))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                controller.showProfileManager = true
            } label: {
                Label("Perfis (\(controller.savedProfiles.count))", systemImage: "slider.horizontal.3")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.20), lineWidth: 1))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                controller.showLANSettings = true
            } label: {
                Label("LAN", systemImage: "wifi")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private var saveProfileSheet: some View {
        ZStack {
            SoftAuroraView(
                primaryColor: controller.shaderPrimaryColor,
                secondaryColor: controller.shaderSecondaryColor,
                brightness: Float(controller.brightness / 100.0),
                isPoweredOn: true,
                shader: controller.selectedShader
            )
            .ignoresSafeArea()

            BinauralGlassPanel(cornerRadius: 24, padding: 20, accentGlow: controller.swiftAccentColor) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(controller.swiftAccentColor)
                            .frame(width: 18, height: 18)
                            .overlay(Circle().stroke(.white.opacity(0.6), lineWidth: 1))
                            .shadow(color: controller.swiftAccentColor.opacity(0.7), radius: 8)
                        Text("Salvar Perfil")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }

                    Text("Digite um nome para acessar este estado direto no widget:")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))

                    TextField("Nome do perfil", text: $newProfileName)
                        .textFieldStyle(.roundedBorder)

                    HStack {
                        Button("Cancelar") {
                            controller.showSaveProfile = false
                        }
                        .buttonStyle(.bordered)

                        Spacer()

                        Button("Salvar Perfil") {
                            controller.saveCurrentAsProfile(customName: newProfileName)
                            controller.showSaveProfile = false
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
            .padding(20)
        }
        .frame(width: 390, height: 220)
    }

    private var profileManagerSheet: some View {
        ZStack {
            SoftAuroraView(
                primaryColor: controller.shaderPrimaryColor,
                secondaryColor: controller.shaderSecondaryColor,
                brightness: Float(controller.brightness / 100.0),
                isPoweredOn: true,
                shader: controller.selectedShader
            )
            .ignoresSafeArea()

            VStack(spacing: 14) {
                BinauralGlassPanel(cornerRadius: 20, padding: 14, accentGlow: controller.swiftAccentColor) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Profile Manager")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("\(controller.savedProfiles.count) perfil(is) no widget")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.68))
                        }
                        Spacer()
                        if !controller.savedProfiles.isEmpty {
                            Button("Limpar tudo") {
                                controller.clearProfiles()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        Button("Fechar") {
                            editingProfile = nil
                            controller.showProfileManager = false
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                }

                if controller.savedProfiles.isEmpty {
                    BinauralGlassPanel(cornerRadius: 22, padding: 28, accentGlow: .clear) {
                        VStack(spacing: 10) {
                            Image(systemName: "tray")
                                .font(.system(size: 28))
                                .foregroundStyle(.white.opacity(0.45))
                            Text("Nenhum perfil salvo ainda")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.85))
                            Text("Ajuste a cor ou branco e clique em Salvar.")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(controller.savedProfiles) { profile in
                                profileRow(profile)
                            }
                        }
                    }
                }
            }
            .padding(18)
        }
        .frame(width: 470, height: 480)
    }

    @ViewBuilder
    private func profileRow(_ profile: BulbProfile) -> some View {
        let swatch = profile.modeRaw == BulbMode.white.rawValue
            ? Color.white
            : Color(hue: profile.hue / 360.0, saturation: profile.saturation, brightness: 1.0)

        BinauralGlassPanel(cornerRadius: 18, padding: 12, accentGlow: swatch) {
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    Circle()
                        .fill(swatch)
                        .frame(width: 18, height: 18)
                        .overlay(Circle().stroke(.white.opacity(0.55), lineWidth: 1))
                        .shadow(color: swatch.opacity(0.6), radius: 6)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(profile.name)
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text(profileSubtitle(profile))
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.65))
                    }

                    Spacer()

                    Button {
                        controller.applyProfile(profile)
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Aplicar perfil")

                    Button {
                        if editingProfile?.id == profile.id {
                            editingProfile = nil
                        } else {
                            editingProfile = profile
                            editingName = profile.name
                        }
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Editar perfil")

                    Button {
                        if editingProfile?.id == profile.id {
                            editingProfile = nil
                        }
                        controller.deleteProfile(id: profile.id)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.red.opacity(0.9))
                            .frame(width: 28, height: 28)
                            .background(Color.red.opacity(0.18))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Apagar perfil")
                }

                if editingProfile?.id == profile.id {
                    HStack(spacing: 8) {
                        TextField("Novo nome", text: $editingName)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 12))

                        Button("Salvar Nome") {
                            controller.renameProfile(id: profile.id, newName: editingName)
                            editingProfile = nil
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)

                        Button("Usar Cor Atual") {
                            controller.updateProfileWithCurrentState(id: profile.id)
                            editingProfile = nil
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
        }
    }

    private func profileSubtitle(_ p: BulbProfile) -> String {
        if p.modeRaw == BulbMode.white.rawValue {
            let k = Int(2700 + (p.kelvinPct / 100.0) * 3800)
            return "Branco · \(k)K · \(Int(round(p.brightness)))%"
        }
        return "Hue \(Int(round(p.hue)))° · Sat \(Int(round(p.saturation * 100)))% · \(Int(round(p.brightness)))%"
    }

    private var filteredShaders: [BinauralShader] {
        BinauralShader.all.filter { item in
            let catOK = selectedCategory == .all || item.category == selectedCategory
            let textOK = shaderSearch.isEmpty || item.title.localizedCaseInsensitiveContains(shaderSearch)
            return catOK && textOK
        }
    }

    private var shaderGallerySheet: some View {
        ZStack {
            SoftAuroraView(
                primaryColor: controller.shaderPrimaryColor,
                secondaryColor: controller.shaderSecondaryColor,
                brightness: Float(controller.brightness / 100.0),
                isPoweredOn: true,
                shader: controller.selectedShader
            )
            .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Binaural Pro Shaders (37)")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Ativo: \(controller.selectedShader.title)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    Spacer()
                    Button("Fechar") {
                        controller.showShaderGallery = false
                    }
                    .buttonStyle(.bordered)
                }

                TextField("Buscar shader...", text: $shaderSearch)
                    .textFieldStyle(.roundedBorder)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ShaderCategory.allCases) { cat in
                            let active = selectedCategory == cat
                            Button {
                                selectedCategory = cat
                            } label: {
                                Text(cat.rawValue)
                                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                    .foregroundStyle(active ? .white : .white.opacity(0.7))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(active ? controller.swiftAccentColor.opacity(0.45) : Color.white.opacity(0.10))
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(active ? 0.35 : 0.14), lineWidth: 1))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(filteredShaders) { shader in
                            let isSelected = controller.selectedShader.id == shader.id
                            Button {
                                controller.selectShader(shader)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(shader.title)
                                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Text(shader.category.rawValue)
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.65))
                                        .lineLimit(1)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(isSelected ? controller.swiftAccentColor.opacity(0.35) : Color.black.opacity(0.32))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(Color.white.opacity(isSelected ? 0.55 : 0.14), lineWidth: isSelected ? 1.5 : 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
        .frame(width: 520, height: 540)
    }

    private var lanSettingsSheet: some View {
        ZStack {
            Color(red: 0.06, green: 0.04, blue: 0.09).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                Text("Conexão Local (LAN ROCHA)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Group {
                    labeledField("Device ID (Virtual ID)", text: $controller.deviceID)
                    labeledField("IP Local na LAN", text: $controller.localIP)
                    labeledField("Tuya Local Key", text: $controller.localKey)
                    labeledField("Versão Protocolo (3.3 / 3.4 / 3.5)", text: $controller.protocolVersion)
                }

                HStack {
                    Button {
                        controller.scanLAN()
                    } label: {
                        if controller.isScanning {
                            ProgressView().controlSize(.small)
                        } else {
                            Label("Escanear LAN", systemImage: "dot.radiowaves.left.and.right")
                        }
                    }
                    .buttonStyle(.bordered)

                    Spacer()

                    Button("Fechar") {
                        controller.showLANSettings = false
                    }
                    .buttonStyle(.bordered)

                    Button("Salvar & Conectar") {
                        controller.saveLANConfig()
                        controller.showLANSettings = false
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.top, 6)
            }
            .padding(22)
        }
        .frame(width: 400)
    }

    private func labeledField(_ label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.65))
            TextField("", text: text)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12, design: .monospaced))
        }
    }
}
