import SwiftUI

struct ContentView: View {
    @Bindable var controller: BulbController
    @State private var shaderSearch = ""
    @State private var selectedCategory: ShaderCategory = .all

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
        .frame(minWidth: 430, maxWidth: 480, minHeight: 655, maxHeight: 710)
        .sheet(isPresented: $controller.showLANSettings) {
            lanSettingsSheet
        }
        .sheet(isPresented: $controller.showShaderGallery) {
            shaderGallerySheet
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
                        controller.mode = item
                    }
                    controller.commitCurrentState()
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
        BinauralGlassPanel(cornerRadius: 24, padding: 20, accentGlow: controller.swiftAccentColor) {
            VStack(spacing: 20) {
                switch controller.mode {
                case .colour:
                    HSVColorWheel(hue: $controller.hue, saturation: $controller.saturation) {
                        controller.commitCurrentState()
                        controller.saveCurrentAsProfile()
                    }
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

                case .white:
                    Spacer(minLength: 8)
                    BinauralSlider(
                        title: "TEMPERATURA (KELVIN)",
                        valueText: "\(Int(2700 + (controller.kelvinPct / 100.0) * 3800))K",
                        value: $controller.kelvinPct,
                        range: 0...100,
                        gradient: LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.62, blue: 0.25),
                                .white,
                                Color(red: 0.65, green: 0.85, blue: 1.0)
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
                    Spacer(minLength: 8)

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
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.20), lineWidth: 1))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                controller.showLANSettings = true
            } label: {
                Label("Configurar LAN", systemImage: "wifi")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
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
                                controller.selectedShader = shader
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
