import SwiftUI

struct ContentView: View {
    @Bindable var controller: BulbController
    @State private var nav = SmartKeyboardNav()
    @FocusState private var focusedField: String?
    @State private var shaderSearch = ""
    @State private var selectedCategory: ShaderCategory = .all
    @State private var newProfileName = ""
    @State private var editingProfile: BulbProfile?
    @State private var editingName = ""

    private var currentSheetKey: String? {
        if controller.showShaderGallery { return "shaders" }
        if controller.showSaveProfile { return "save" }
        if controller.showProfileManager { return "profiles" }
        if controller.showLANSettings { return "lan" }
        return nil
    }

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
                if nav.isActive {
                    Text(nav.footerHintText(for: controller))
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                        .transition(.opacity)
                }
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
        .onAppear {
            nav.contextProvider = { buildNavContext() }
            nav.startMonitoring()
        }
        .onDisappear {
            nav.stopMonitoring()
        }
        .onChange(of: currentSheetKey) { _, sheet in
            DispatchQueue.main.async {
                nav.handleSheetChange(sheet: sheet, ctx: buildNavContext())
            }
        }
        .onChange(of: focusedField) { _, field in
            if let field {
                nav.focusedId = field
            }
        }
    }

    private func buildNavContext() -> SmartNavContext {
        SmartNavContext(
            controller: controller,
            selectedCategory: selectedCategory,
            shaderSearch: shaderSearch,
            filteredShaders: filteredShaders,
            editingProfileID: editingProfile?.id,
            setShaderSearch: { shaderSearch = $0 },
            setShaderCategory: { selectedCategory = $0 },
            focusField: { focusedField = $0 },
            openSaveProfile: {
                newProfileName = controller.suggestedProfileName()
                controller.showSaveProfile = true
            },
            confirmSaveProfile: {
                controller.saveCurrentAsProfile(customName: newProfileName)
                focusedField = nil
                controller.showSaveProfile = false
            },
            startEditProfile: { prof in
                editingProfile = prof
                editingName = prof.name
            },
            cancelEditProfile: {
                editingProfile = nil
                focusedField = nil
            },
            saveEditProfileName: { id in
                controller.renameProfile(id: id, newName: editingName)
                editingProfile = nil
                focusedField = nil
            },
            updateEditProfileCurrent: { id in
                controller.updateProfileWithCurrentState(id: id)
                editingProfile = nil
                focusedField = nil
            },
            deleteProfile: { id in
                if editingProfile?.id == id {
                    editingProfile = nil
                }
                controller.deleteProfile(id: id)
            },
            scrollTo: { _ in }
        )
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
                        .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.headerPower), accentColor: controller.swiftAccentColor, isCircle: true)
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
                        .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.mode(item)), accentColor: controller.swiftAccentColor, cornerRadius: 14)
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
                    .keyboardFocusRing(
                        isFocused: nav.isFocused(SmartNavID.colourWheel),
                        isEditing: nav.isEditingWheel,
                        accentColor: controller.swiftAccentColor,
                        isCircle: true
                    )
                    .overlay(alignment: .bottom) {
                        if nav.isEditingWheel {
                            Text("±1° • Enter fixar • Esc cancelar")
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color.black.opacity(0.65)))
                                .overlay(Capsule().strokeBorder(controller.swiftAccentColor.opacity(0.75), lineWidth: 1))
                                .offset(y: 10)
                        }
                    }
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
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.colourSaturation), accentColor: controller.swiftAccentColor, cornerRadius: 10)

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
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.colourBrightness), accentColor: controller.swiftAccentColor, cornerRadius: 10)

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
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.colourAutoHue), accentColor: controller.swiftAccentColor, cornerRadius: 16)

                case .white:
                    WhiteTemperatureArc(
                        kelvinPct: $controller.kelvinPct,
                        onDrag: { controller.scheduleDebouncedCommit() },
                        onCommit: { controller.commitCurrentState() }
                    )
                    .frame(width: 210, height: 210)
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.whiteKelvin), accentColor: controller.swiftAccentColor, isCircle: true)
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
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.whiteBrightness), accentColor: controller.swiftAccentColor, cornerRadius: 10)

                case .scenes:
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(Array(controller.presets.enumerated()), id: \.element.id) { idx, preset in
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
                                .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.scene(idx)), accentColor: controller.swiftAccentColor, cornerRadius: 16)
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
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.footerShaders), accentColor: controller.swiftAccentColor, cornerRadius: 20)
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
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.footerSave), accentColor: controller.swiftAccentColor, cornerRadius: 20)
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
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.footerProfiles), accentColor: controller.swiftAccentColor, cornerRadius: 20)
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
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.footerLAN), accentColor: controller.swiftAccentColor, cornerRadius: 20)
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
                        .focused($focusedField, equals: SmartNavID.saveName)
                        .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.saveName), accentColor: controller.swiftAccentColor, cornerRadius: 8)

                    HStack {
                        Button("Cancelar") {
                            controller.showSaveProfile = false
                        }
                        .buttonStyle(.bordered)
                        .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.saveCancel), accentColor: controller.swiftAccentColor, cornerRadius: 8)

                        Spacer()

                        Button("Salvar Perfil") {
                            controller.saveCurrentAsProfile(customName: newProfileName)
                            controller.showSaveProfile = false
                        }
                        .buttonStyle(.borderedProminent)
                        .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.saveConfirm), accentColor: controller.swiftAccentColor, cornerRadius: 8)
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
                            .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.profilesClear), accentColor: controller.swiftAccentColor, cornerRadius: 8)
                        }
                        Button("Fechar") {
                            editingProfile = nil
                            controller.showProfileManager = false
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.profilesClose), accentColor: controller.swiftAccentColor, cornerRadius: 8)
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
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(spacing: 10) {
                                ForEach(controller.savedProfiles) { profile in
                                    profileRow(profile)
                                        .id(SmartNavID.profilePlay(profile.id))
                                }
                            }
                        }
                        .onAppear {
                            nav.profileScrollTo = { id in
                                let rowKey: String
                                let parts = id.split(separator: ".")
                                if parts.count == 3 {
                                    rowKey = "profile.play.\(parts[2])"
                                } else {
                                    rowKey = id
                                }
                                withAnimation(.easeOut(duration: 0.12)) {
                                    proxy.scrollTo(rowKey, anchor: .center)
                                }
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
                            .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.profilePlay(profile.id)), accentColor: swatch, isCircle: true)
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
                            .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.profileEdit(profile.id)), accentColor: swatch, isCircle: true)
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
                            .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.profileDelete(profile.id)), accentColor: .red, isCircle: true)
                    }
                    .buttonStyle(.plain)
                    .help("Apagar perfil")
                }

                if editingProfile?.id == profile.id {
                    HStack(spacing: 8) {
                        TextField("Novo nome", text: $editingName)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 12))
                            .focused($focusedField, equals: SmartNavID.profileEditField(profile.id))
                            .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.profileEditField(profile.id)), accentColor: swatch, cornerRadius: 8)

                        Button("Salvar Nome") {
                            controller.renameProfile(id: profile.id, newName: editingName)
                            editingProfile = nil
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.profileSaveName(profile.id)), accentColor: swatch, cornerRadius: 8)

                        Button("Usar Cor Atual") {
                            controller.updateProfileWithCurrentState(id: profile.id)
                            editingProfile = nil
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.profileUseCurrent(profile.id)), accentColor: swatch, cornerRadius: 8)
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
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.shaderClose), accentColor: controller.swiftAccentColor, cornerRadius: 8)
                }

                TextField("Buscar shader...", text: $shaderSearch)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: SmartNavID.shaderSearch)
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.shaderSearch), accentColor: controller.swiftAccentColor, cornerRadius: 8)

                ScrollViewReader { catProxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(ShaderCategory.allCases) { cat in
                                let active = selectedCategory == cat
                                let catId = SmartNavID.shaderCategory(cat)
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
                                        .keyboardFocusRing(isFocused: nav.isFocused(catId), accentColor: controller.swiftAccentColor, cornerRadius: 20)
                                }
                                .buttonStyle(.plain)
                                .id(catId)
                            }
                        }
                    }
                    .onChange(of: selectedCategory) { _, cat in
                        withAnimation(.easeOut(duration: 0.12)) {
                            catProxy.scrollTo(SmartNavID.shaderCategory(cat), anchor: .center)
                        }
                    }
                }

                ScrollViewReader { gridProxy in
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(filteredShaders) { shader in
                                let isSelected = controller.selectedShader.id == shader.id
                                let itemId = SmartNavID.shaderItem(shader.id)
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
                                    .keyboardFocusRing(isFocused: nav.isFocused(itemId), accentColor: controller.swiftAccentColor, cornerRadius: 12)
                                }
                                .buttonStyle(.plain)
                                .id(itemId)
                            }
                        }
                        .padding(2)
                    }
                    .onAppear {
                        nav.shaderScrollTo = { id in
                            withAnimation(.easeOut(duration: 0.12)) {
                                gridProxy.scrollTo(id, anchor: .center)
                            }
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
                    labeledField("Device ID (Virtual ID)", text: $controller.deviceID, focusId: SmartNavID.lanDeviceID)
                    labeledField("IP Local na LAN", text: $controller.localIP, focusId: SmartNavID.lanIP)
                    labeledField("Tuya Local Key", text: $controller.localKey, focusId: SmartNavID.lanLocalKey)
                    labeledField("Versão Protocolo (3.3 / 3.4 / 3.5)", text: $controller.protocolVersion, focusId: SmartNavID.lanVersion)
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
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.lanScan), accentColor: controller.swiftAccentColor, cornerRadius: 8)

                    Spacer()

                    Button("Fechar") {
                        controller.showLANSettings = false
                    }
                    .buttonStyle(.bordered)
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.lanClose), accentColor: controller.swiftAccentColor, cornerRadius: 8)

                    Button("Salvar & Conectar") {
                        controller.saveLANConfig()
                        controller.showLANSettings = false
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardFocusRing(isFocused: nav.isFocused(SmartNavID.lanSave), accentColor: controller.swiftAccentColor, cornerRadius: 8)
                }
                .padding(.top, 6)
            }
            .padding(22)
        }
        .frame(width: 400)
    }

    private func labeledField(_ label: String, text: Binding<String>, focusId: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.65))
            TextField("", text: text)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12, design: .monospaced))
                .focused($focusedField, equals: focusId)
                .keyboardFocusRing(isFocused: nav.isFocused(focusId), accentColor: controller.swiftAccentColor, cornerRadius: 8)
        }
    }
}
