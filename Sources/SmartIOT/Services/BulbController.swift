import Foundation
import SwiftUI

enum BulbMode: String, CaseIterable, Identifiable {
    case white = "Branco"
    case colour = "Cor"
    case scenes = "Cenas"

    var id: String { rawValue }
}

enum ShaderCategory: String, CaseIterable, Identifiable {
    case all = "Todos"
    case aurora = "Aurora & Orgânico"
    case light = "Luz & Prisma"
    case geometric = "Geométrico"
    case tech = "Tech & Partículas"

    var id: String { rawValue }
}

struct BinauralShader: Identifiable, Hashable {
    let id: String
    let title: String
    let category: ShaderCategory
    let module: String

    var functionName: String { "shader_\(id)" }

    static let all: [BinauralShader] = [
        // Aurora & Orgânico (10)
        BinauralShader(id: "softaurora", title: "Soft Aurora", category: .aurora, module: "AuroraAndOrganic"),
        BinauralShader(id: "aurora", title: "Aurora", category: .aurora, module: "AuroraAndOrganic"),
        BinauralShader(id: "plasmawave", title: "Plasma Wave", category: .aurora, module: "AuroraAndOrganic"),
        BinauralShader(id: "plasma", title: "Plasma", category: .aurora, module: "AuroraAndOrganic"),
        BinauralShader(id: "darkveil", title: "Dark Veil", category: .aurora, module: "AuroraAndOrganic"),
        BinauralShader(id: "liquidether", title: "Liquid Ether", category: .aurora, module: "AuroraAndOrganic"),
        BinauralShader(id: "ferrofluid", title: "Ferrofluid", category: .aurora, module: "AuroraAndOrganic"),
        BinauralShader(id: "silk", title: "Silk", category: .aurora, module: "AuroraAndOrganic"),
        BinauralShader(id: "moltenmetal", title: "Molten Metal", category: .aurora, module: "AuroraAndOrganic"),
        BinauralShader(id: "orb", title: "Orb", category: .aurora, module: "AuroraAndOrganic"),

        // Luz & Prisma (10)
        BinauralShader(id: "siderays", title: "Side Rays", category: .light, module: "LightAndPrism"),
        BinauralShader(id: "prism", title: "Prism", category: .light, module: "LightAndPrism"),
        BinauralShader(id: "prismaticburst", title: "Prismatic Burst", category: .light, module: "LightAndPrism"),
        BinauralShader(id: "beams", title: "Beams", category: .light, module: "LightAndPrism"),
        BinauralShader(id: "lightning", title: "Lightning", category: .light, module: "LightAndPrism"),
        BinauralShader(id: "evileye", title: "Evil Eye", category: .light, module: "LightAndPrism"),
        BinauralShader(id: "magicrings", title: "Magic Rings", category: .light, module: "LightAndPrism"),
        BinauralShader(id: "lighttunnel", title: "Light Tunnel", category: .light, module: "LightAndPrism"),
        BinauralShader(id: "liquidchrome", title: "Liquid Chrome", category: .light, module: "LightAndPrism"),
        BinauralShader(id: "balatro", title: "Balatro", category: .light, module: "LightAndPrism"),

        // Geométrico & Ondas (9)
        BinauralShader(id: "strands", title: "Strands", category: .geometric, module: "GeometricAndWaves"),
        BinauralShader(id: "webthreads", title: "Web Threads", category: .geometric, module: "GeometricAndWaves"),
        BinauralShader(id: "topography", title: "Topography", category: .geometric, module: "GeometricAndWaves"),
        BinauralShader(id: "floatinglines", title: "Floating Lines", category: .geometric, module: "GeometricAndWaves"),
        BinauralShader(id: "linewaves", title: "Line Waves", category: .geometric, module: "GeometricAndWaves"),
        BinauralShader(id: "ripplegrid", title: "Ripple Grid", category: .geometric, module: "GeometricAndWaves"),
        BinauralShader(id: "radar", title: "Radar", category: .geometric, module: "GeometricAndWaves"),
        BinauralShader(id: "gridscan", title: "Grid Scan", category: .geometric, module: "GeometricAndWaves"),
        BinauralShader(id: "acidsquares", title: "Acid Squares", category: .geometric, module: "GeometricAndWaves"),

        // Tech & Partículas (8)
        BinauralShader(id: "particles", title: "Particles", category: .tech, module: "TechAndParticles"),
        BinauralShader(id: "ghostfibers", title: "Ghost Fibers", category: .tech, module: "TechAndParticles"),
        BinauralShader(id: "dither", title: "Dither", category: .tech, module: "TechAndParticles"),
        BinauralShader(id: "faultyterminal", title: "Faulty Terminal", category: .tech, module: "TechAndParticles"),
        BinauralShader(id: "morphslider", title: "Morph Slider", category: .tech, module: "TechAndParticles"),
        BinauralShader(id: "antigravity", title: "Antigravity", category: .tech, module: "TechAndParticles"),
        BinauralShader(id: "letterglitch", title: "Letter Glitch", category: .tech, module: "TechAndParticles"),
        BinauralShader(id: "pixelblast", title: "Pixel Blast", category: .tech, module: "TechAndParticles"),
    ]
}

struct AuroraPreset: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String
    let mode: BulbMode
    let hue: Double
    let saturation: Double
    let brightness: Double
    let kelvinPct: Double
    let primary: SIMD3<Float>
    let secondary: SIMD3<Float>
}

struct BulbConfig: Codable {
    var device_id: String
    var mac: String
    var ip: String
    var local_key: String
    var version: Double
    var name: String
}

struct BulbProfile: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var modeRaw: String
    var hue: Double
    var saturation: Double
    var brightness: Double
    var kelvinPct: Double
}

@MainActor
@Observable
final class BulbController {
    var deviceName = "Lamp"
    var deviceID = "eb319ab41dba9fc4a39b00"
    var macAddress = "bc:35:1e:a2:83:8e"
    var localIP = ""
    var localKey = ""
    var protocolVersion = "3.4"

    static let autoHueIntervalSeconds = 70

    var isPoweredOn = true
    var mode: BulbMode = .colour
    var selectedShader: BinauralShader = BinauralShader.all[0]
    var showShaderGallery = false
    var brightness: Double = 85        // 1...100
    var kelvinPct: Double = 50         // 0 (2700K) ... 100 (6500K)
    var hue: Double = 265              // 0...360
    var saturation: Double = 0.85      // 0...1

    var isAutoHueActive = false
    var autoHueSecondsRemaining = BulbController.autoHueIntervalSeconds

    var isScanning = false
    var isConnectedLAN = false
    var statusMessage = "Pronto (Preview Local)"
    var showLANSettings = false
    var showSaveProfile = false
    var showProfileManager = false
    var savedProfiles: [BulbProfile] = []

    private struct PendingBridgeCommand {
        let args: [String]
        let generation: Int
        let isAutoHueTick: Bool
    }

    private var debounceTask: Task<Void, Never>?
    private var bridgeWorkerTask: Task<Void, Never>?
    private var shaderRotationTask: Task<Void, Never>?
    private var autoHueTask: Task<Void, Never>?
    private var autoHueNextTickDate: Date?
    private var autoHueActivity: NSObjectProtocol?
    private var modeGeneration = 0
    private var pendingBridgeCommand: PendingBridgeCommand?
    private let processRegistry = ProcessRegistry()
    private static let lastShaderDefaultsKey = "SmartIOT.lastShaderID"

    private final class ProcessRegistry: @unchecked Sendable {
        private let lock = NSLock()
        private var processes: [ObjectIdentifier: Process] = [:]

        func insert(_ proc: Process) {
            lock.lock()
            processes[ObjectIdentifier(proc)] = proc
            lock.unlock()
        }

        func remove(_ proc: Process) {
            lock.lock()
            processes.removeValue(forKey: ObjectIdentifier(proc))
            lock.unlock()
        }

        func terminateAll() {
            lock.lock()
            let all = Array(processes.values)
            processes.removeAll()
            lock.unlock()
            for proc in all where proc.isRunning {
                proc.terminate()
            }
        }
    }
    private var profilesURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("SmartIOT/profiles.json")
    }

    let presets: [AuroraPreset] = [
        AuroraPreset(
            name: "Aurora",
            subtitle: "Binaural Cyan & Violet",
            mode: .colour,
            hue: 265, saturation: 0.85, brightness: 88, kelvinPct: 50,
            primary: SIMD3(0.48, 0.25, 0.98),
            secondary: SIMD3(0.10, 0.88, 0.82)
        ),
        AuroraPreset(
            name: "Foco 6500K",
            subtitle: "Branco Frio Produtivo",
            mode: .white,
            hue: 200, saturation: 0.18, brightness: 100, kelvinPct: 100,
            primary: SIMD3(0.65, 0.85, 1.00),
            secondary: SIMD3(0.32, 0.62, 0.96)
        ),
        AuroraPreset(
            name: "Relax 2700K",
            subtitle: "Âmbar Quente Noturno",
            mode: .white,
            hue: 32, saturation: 0.72, brightness: 45, kelvinPct: 0,
            primary: SIMD3(1.00, 0.56, 0.18),
            secondary: SIMD3(0.85, 0.26, 0.14)
        ),
        AuroraPreset(
            name: "Cyber Magenta",
            subtitle: "Neon Deep Rose",
            mode: .colour,
            hue: 322, saturation: 0.92, brightness: 82, kelvinPct: 50,
            primary: SIMD3(0.98, 0.18, 0.62),
            secondary: SIMD3(0.38, 0.20, 0.95)
        ),
        AuroraPreset(
            name: "Esmeralda",
            subtitle: "Bio-Luminescente",
            mode: .colour,
            hue: 156, saturation: 0.88, brightness: 76, kelvinPct: 50,
            primary: SIMD3(0.10, 0.92, 0.56),
            secondary: SIMD3(0.08, 0.58, 0.82)
        ),
        AuroraPreset(
            name: "Sunset",
            subtitle: "Pôr do Sol Dourado",
            mode: .colour,
            hue: 18, saturation: 0.90, brightness: 72, kelvinPct: 15,
            primary: SIMD3(1.00, 0.36, 0.15),
            secondary: SIMD3(0.92, 0.15, 0.45)
        ),
    ]

    init() {
        selectedShader = Self.pickInitialShader()
        UserDefaults.standard.set(selectedShader.id, forKey: Self.lastShaderDefaultsKey)
        loadProfiles()
        startShaderRotation()
        Task {
            await loadConfigAndSync()
        }
    }

    private static func pickInitialShader() -> BinauralShader {
        let lastID = UserDefaults.standard.string(forKey: lastShaderDefaultsKey)
        let candidates = BinauralShader.all.filter { $0.id != lastID }
        return (candidates.isEmpty ? BinauralShader.all : candidates).randomElement() ?? BinauralShader.all[0]
    }

    func selectShader(_ shader: BinauralShader) {
        selectedShader = shader
        UserDefaults.standard.set(shader.id, forKey: Self.lastShaderDefaultsKey)
        startShaderRotation()
    }

    func rotateShaderNow() {
        let candidates = BinauralShader.all.filter { $0.id != selectedShader.id }
        guard let next = (candidates.isEmpty ? BinauralShader.all : candidates).randomElement() else { return }
        selectedShader = next
        UserDefaults.standard.set(next.id, forKey: Self.lastShaderDefaultsKey)
    }

    private func startShaderRotation() {
        shaderRotationTask?.cancel()
        shaderRotationTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(20))
                guard !Task.isCancelled, let self else { break }
                self.rotateShaderNow()
            }
        }
    }

    var shaderPrimaryColor: SIMD3<Float> {
        if mode == .white {
            let t = Float(kelvinPct / 100.0)
            let warm = SIMD3<Float>(1.0, 0.58, 0.22)
            let cool = SIMD3<Float>(0.68, 0.88, 1.0)
            return warm + (cool - warm) * t
        }
        return hsvToSIMD(h: hue, s: saturation, v: 1.0)
    }

    var shaderSecondaryColor: SIMD3<Float> {
        if mode == .white {
            let t = Float(kelvinPct / 100.0)
            let warm = SIMD3<Float>(0.85, 0.28, 0.16)
            let cool = SIMD3<Float>(0.25, 0.58, 0.98)
            return warm + (cool - warm) * t
        }
        let shiftedHue = (hue + 58).truncatingRemainder(dividingBy: 360)
        return hsvToSIMD(h: shiftedHue, s: max(0.55, saturation), v: 0.92)
    }

    var swiftAccentColor: Color {
        let c = shaderPrimaryColor
        return Color(red: Double(c.x), green: Double(c.y), blue: Double(c.z))
    }

    var normalizedHueInt: Int {
        ((Int(round(hue)) % 360) + 360) % 360
    }

    var nextAutoHueInt: Int {
        (normalizedHueInt + 1) % 360
    }

    var autoHueProgress: Double {
        guard isAutoHueActive else { return 0 }
        let total = Double(Self.autoHueIntervalSeconds)
        let elapsed = total - Double(autoHueSecondsRemaining)
        return min(max(elapsed / total, 0), 1)
    }

    private func autoHueStatusText(hue: Int) -> String {
        "Auto Hue · \(hue)° (+1°/\(Self.autoHueIntervalSeconds)s)"
    }

    private func whiteStatusText() -> String {
        let k = Int(round(2700 + (kelvinPct / 100.0) * 3800))
        return "Branco · \(k)K · \(Int(round(brightness)))%"
    }

    private func dropPendingAutoHueTick() {
        if pendingBridgeCommand?.isAutoHueTick == true {
            pendingBridgeCommand = nil
        }
    }

    func togglePower() {
        isPoweredOn.toggle()
        modeGeneration += 1
        if !isPoweredOn {
            if isAutoHueActive {
                stopAutoHue(updateStatus: false)
            }
            pendingBridgeCommand = nil
        }
        let state = isPoweredOn ? "on" : "off"
        statusMessage = isPoweredOn ? "Ligada" : "Desligada"
        runBridgeAsync(["power", state])
    }

    func selectMode(_ newMode: BulbMode) {
        let previousMode = mode
        mode = newMode
        modeGeneration += 1
        if newMode != .colour && isAutoHueActive {
            stopAutoHue(updateStatus: false)
        }
        dropPendingAutoHueTick()
        switch newMode {
        case .scenes:
            if previousMode == .white {
                statusMessage = whiteStatusText()
            } else if isConnectedLAN && !localIP.isEmpty {
                statusMessage = "LAN Local · \(localIP)"
            }
        case .white:
            isPoweredOn = true
            statusMessage = whiteStatusText()
            commitCurrentState()
        case .colour:
            statusMessage = (isConnectedLAN && !localIP.isEmpty)
                ? "LAN Local · \(localIP)"
                : "Cor · \(normalizedHueInt)°"
            commitCurrentState()
        }
    }

    func toggleAutoHue() {
        if isAutoHueActive {
            stopAutoHue(updateStatus: true)
        } else {
            startAutoHue()
        }
    }

    func startAutoHue() {
        let wasOff = !isPoweredOn
        mode = .colour
        modeGeneration += 1
        let generation = modeGeneration
        hue = Double(normalizedHueInt)
        isPoweredOn = true
        isAutoHueActive = true
        autoHueSecondsRemaining = Self.autoHueIntervalSeconds
        autoHueNextTickDate = Date().addingTimeInterval(TimeInterval(Self.autoHueIntervalSeconds))
        beginAutoHueActivityAssertion()
        if localIP.isEmpty || localKey.isEmpty {
            statusMessage = "Auto Hue aguardando LAN..."
        } else {
            statusMessage = autoHueStatusText(hue: normalizedHueInt)
            commitCurrentState(ensurePowerOn: wasOff)
        }

        autoHueTask?.cancel()
        autoHueTask = Task { [weak self] in
            let interval = TimeInterval(Self.autoHueIntervalSeconds)
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { break }
                guard self.isAutoHueActive,
                      self.mode == .colour,
                      self.isPoweredOn,
                      self.modeGeneration == generation
                else {
                    if self.isAutoHueActive && self.modeGeneration == generation {
                        self.stopAutoHue(updateStatus: true)
                    }
                    break
                }

                let now = Date()
                guard let targetDate = self.autoHueNextTickDate else {
                    self.autoHueNextTickDate = now.addingTimeInterval(interval)
                    self.autoHueSecondsRemaining = Self.autoHueIntervalSeconds
                    continue
                }

                if now >= targetDate {
                    let nextHue = (self.normalizedHueInt + 1) % 360
                    let drifted = now.timeIntervalSince(targetDate)
                    self.autoHueNextTickDate = drifted > interval
                        ? now.addingTimeInterval(interval)
                        : targetDate.addingTimeInterval(interval)
                    self.autoHueSecondsRemaining = Self.autoHueIntervalSeconds
                    self.commitAutoHueTick(targetHue: nextHue, generation: generation)
                } else {
                    let remaining = max(1, Int(ceil(targetDate.timeIntervalSince(now))))
                    self.autoHueSecondsRemaining = min(Self.autoHueIntervalSeconds, remaining)
                }
            }
        }
    }

    func stopAutoHue(updateStatus: Bool = true) {
        autoHueTask?.cancel()
        autoHueTask = nil
        autoHueNextTickDate = nil
        isAutoHueActive = false
        autoHueSecondsRemaining = Self.autoHueIntervalSeconds
        dropPendingAutoHueTick()
        endAutoHueActivityAssertion()
        if updateStatus {
            if mode == .white {
                statusMessage = whiteStatusText()
            } else if isConnectedLAN && !localIP.isEmpty {
                statusMessage = "LAN Local · \(localIP)"
            } else {
                statusMessage = "Auto Hue pausado · \(normalizedHueInt)°"
            }
        }
    }

    private func beginAutoHueActivityAssertion() {
        guard autoHueActivity == nil else { return }
        autoHueActivity = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiatedAllowingIdleSystemSleep],
            reason: "Smart IOT Auto Hue (+1°/70s)"
        )
        ProcessInfo.processInfo.disableAutomaticTermination("Smart IOT Auto Hue active")
    }

    private func endAutoHueActivityAssertion() {
        guard let activity = autoHueActivity else { return }
        ProcessInfo.processInfo.endActivity(activity)
        autoHueActivity = nil
        ProcessInfo.processInfo.enableAutomaticTermination("Smart IOT Auto Hue active")
    }

    func resetAutoHueCountdown() {
        guard isAutoHueActive else { return }
        autoHueNextTickDate = Date().addingTimeInterval(TimeInterval(Self.autoHueIntervalSeconds))
        autoHueSecondsRemaining = Self.autoHueIntervalSeconds
        statusMessage = autoHueStatusText(hue: normalizedHueInt)
    }

    func applyPreset(_ preset: AuroraPreset) {
        if preset.mode != .colour && isAutoHueActive {
            stopAutoHue(updateStatus: false)
        }
        if preset.mode != mode {
            modeGeneration += 1
        }
        let wasOff = !isPoweredOn
        mode = preset.mode
        hue = preset.hue
        saturation = preset.saturation
        brightness = preset.brightness
        kelvinPct = preset.kelvinPct
        isPoweredOn = true
        if isAutoHueActive {
            resetAutoHueCountdown()
        } else {
            statusMessage = "Cena: \(preset.name)"
        }
        commitCurrentState(ensurePowerOn: wasOff)
    }

    func suggestedProfileName() -> String {
        if mode == .white {
            let k = Int(2700 + (kelvinPct / 100.0) * 3800)
            return "Branco \(k)K · \(Int(round(brightness)))%"
        }
        return "\(colorLabel(for: hue, saturation: saturation)) \(Int(round(hue)))° · \(Int(round(brightness)))%"
    }

    func saveCurrentAsProfile(customName: String? = nil) {
        let trimmed = (customName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.isEmpty ? suggestedProfileName() : trimmed

        let profile = BulbProfile(
            id: UUID(),
            name: name,
            modeRaw: mode.rawValue,
            hue: hue,
            saturation: saturation,
            brightness: brightness,
            kelvinPct: kelvinPct
        )
        savedProfiles.insert(profile, at: 0)
        persistProfiles()
    }

    func renameProfile(id: UUID, newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let idx = savedProfiles.firstIndex(where: { $0.id == id })
        else { return }
        savedProfiles[idx].name = trimmed
        persistProfiles()
    }

    func updateProfileWithCurrentState(id: UUID) {
        guard let idx = savedProfiles.firstIndex(where: { $0.id == id }) else { return }
        savedProfiles[idx].modeRaw = mode.rawValue
        savedProfiles[idx].hue = hue
        savedProfiles[idx].saturation = saturation
        savedProfiles[idx].brightness = brightness
        savedProfiles[idx].kelvinPct = kelvinPct
        persistProfiles()
    }

    func deleteProfile(id: UUID) {
        savedProfiles.removeAll { $0.id == id }
        persistProfiles()
    }

    func applyProfile(_ profile: BulbProfile) {
        let targetMode = BulbMode(rawValue: profile.modeRaw) ?? .colour
        if targetMode != .colour && isAutoHueActive {
            stopAutoHue(updateStatus: false)
        }
        if targetMode != mode {
            modeGeneration += 1
        }
        let wasOff = !isPoweredOn
        mode = targetMode
        hue = profile.hue
        saturation = profile.saturation
        brightness = profile.brightness
        kelvinPct = profile.kelvinPct
        isPoweredOn = true
        if isAutoHueActive {
            resetAutoHueCountdown()
        } else {
            statusMessage = "Perfil: \(profile.name)"
        }
        commitCurrentState(ensurePowerOn: wasOff)
    }

    func clearProfiles() {
        savedProfiles.removeAll()
        persistProfiles()
    }

    private func loadProfiles() {
        guard let data = try? Data(contentsOf: profilesURL),
              let decoded = try? JSONDecoder().decode([BulbProfile].self, from: data)
        else { return }
        savedProfiles = decoded
    }

    private func persistProfiles() {
        let dir = profilesURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(savedProfiles) {
            try? data.write(to: profilesURL, options: .atomic)
        }
    }

    private func colorLabel(for hue: Double, saturation: Double) -> String {
        if saturation < 0.12 { return "Branco" }
        switch hue {
        case 0..<20, 340...360: return "Vermelho"
        case 20..<48: return "Laranja"
        case 48..<75: return "Amarelo"
        case 75..<155: return "Verde"
        case 155..<195: return "Ciano"
        case 195..<255: return "Azul"
        case 255..<295: return "Roxo"
        default: return "Magenta"
        }
    }

    func scheduleDebouncedCommit() {
        debounceTask?.cancel()
        debounceTask = nil
        commitCurrentState()
    }

    func commitCurrentState(ensurePowerOn: Bool = false) {
        guard isConnectedLAN || (!localIP.isEmpty && !localKey.isEmpty) else {
            return
        }
        switch mode {
        case .white:
            if statusMessage.hasPrefix("Auto Hue") || statusMessage.hasPrefix("Branco") {
                statusMessage = whiteStatusText()
            }
            runBridgeAsync(["white", "\(Int(round(brightness)))", "\(Int(round(kelvinPct)))"])
        case .colour:
            var args = [
                "hsv",
                "\(normalizedHueInt)",
                "\(Int(round(saturation * 100)))",
                "\(Int(round(brightness)))"
            ]
            if ensurePowerOn {
                args.append("on")
            }
            runBridgeAsync(args)
        case .scenes:
            break
        }
    }

    private func commitAutoHueTick(targetHue: Int, generation: Int) {
        guard isAutoHueActive,
              mode == .colour,
              isPoweredOn,
              modeGeneration == generation,
              (isConnectedLAN || (!localIP.isEmpty && !localKey.isEmpty))
        else { return }
        let args = [
            "hsv",
            "\(targetHue)",
            "\(Int(round(saturation * 100)))",
            "\(Int(round(brightness)))",
            "--if-colour"
        ]
        runBridgeAsync(args, isAutoHueTick: true, generation: generation)
    }

    func scanLAN() {
        isScanning = true
        statusMessage = "Escaneando rede ROCHA..."
        Task {
            let result = await runBridge(args: ["scan"])
            isScanning = false
            if let data = result,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let cfg = json["config"] as? [String: Any] {
                    localIP = (cfg["ip"] as? String) ?? localIP
                    if let ver = cfg["version"] { protocolVersion = "\(ver)" }
                }
                let found = (json["found"] as? Bool) ?? false
                if found {
                    statusMessage = "IP encontrado: \(localIP)"
                    if !localKey.isEmpty {
                        await refreshStatus()
                    }
                } else {
                    statusMessage = "Lâmpada não respondeu ao scan UDP"
                }
            } else {
                statusMessage = "Falha ao executar scan"
            }
        }
    }

    func saveLANConfig() {
        let payload: [String: Any] = [
            "device_id": deviceID.trimmingCharacters(in: .whitespacesAndNewlines),
            "ip": localIP.trimmingCharacters(in: .whitespacesAndNewlines),
            "local_key": localKey.trimmingCharacters(in: .whitespacesAndNewlines),
            "version": Double(protocolVersion) ?? 3.4,
        ]
        guard let jsonData = try? JSONSerialization.data(withJSONObject: payload),
              let jsonStr = String(data: jsonData, encoding: .utf8)
        else { return }

        Task {
            _ = await runBridge(args: ["config_set", jsonStr])
            await refreshStatus()
        }
    }

    func loadConfigAndSync() async {
        if let data = await runBridge(args: ["config_get"]),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let cfg = json["config"] as? [String: Any] {
            deviceID = (cfg["device_id"] as? String) ?? deviceID
            macAddress = (cfg["mac"] as? String) ?? macAddress
            localIP = (cfg["ip"] as? String) ?? ""
            localKey = (cfg["local_key"] as? String) ?? ""
            if let ver = cfg["version"] { protocolVersion = "\(ver)" }
        }
        if !localIP.isEmpty && !localKey.isEmpty {
            await refreshStatus()
            if isAutoHueActive && mode == .colour && isPoweredOn {
                statusMessage = autoHueStatusText(hue: normalizedHueInt)
                commitCurrentState(ensurePowerOn: false)
            }
        } else {
            statusMessage = "Preview Visual · Configure IP/Key em LAN"
        }
    }

    private func applyStateSnapshot(from json: [String: Any]) {
        isPoweredOn = (json["power"] as? Bool) ?? isPoweredOn
        if let m = json["mode"] as? String {
            mode = (m == "white") ? .white : .colour
        }
        if let b = json["brightness"] as? Int {
            brightness = max(1, min(100, Double(b) / 10.0))
        }
        if let t = json["colour_temp"] as? Int {
            kelvinPct = max(0, min(100, Double(t) / 10.0))
        }
        if let hex = json["colour_data"] as? String, hex.count == 12,
           let hVal = Int(hex.prefix(4), radix: 16),
           let sVal = Int(hex.dropFirst(4).prefix(4), radix: 16),
           let vVal = Int(hex.suffix(4), radix: 16) {
            hue = Double(hVal % 360)
            saturation = max(0, min(1, Double(sVal) / 1000.0))
            if mode == .colour {
                brightness = max(1, min(100, Double(vVal) / 10.0))
            }
        }
    }

    func refreshStatus() async {
        guard !localIP.isEmpty, !localKey.isEmpty else {
            isConnectedLAN = false
            return
        }
        let genBefore = modeGeneration
        if let data = await runBridge(args: ["status"]),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           (json["ok"] as? Bool) == true {
            isConnectedLAN = true
            guard genBefore == modeGeneration else { return }
            applyStateSnapshot(from: json)
            if isAutoHueActive && (!isPoweredOn || mode != .colour) {
                stopAutoHue(updateStatus: false)
                statusMessage = !isPoweredOn
                    ? "Auto Hue pausado · Desligada"
                    : "Auto Hue pausado · \(whiteStatusText())"
            } else if mode == .white {
                statusMessage = whiteStatusText()
            } else {
                statusMessage = "LAN Local · \(localIP)"
            }
        } else {
            isConnectedLAN = false
            statusMessage = "Offline / Verifique IP e Local Key"
        }
    }

    private func runBridgeAsync(_ args: [String], isAutoHueTick: Bool = false, generation: Int? = nil) {
        let cmdGen = generation ?? modeGeneration
        if isAutoHueTick {
            guard isAutoHueActive, mode == .colour, isPoweredOn, cmdGen == modeGeneration else { return }
            if let existing = pendingBridgeCommand, !existing.isAutoHueTick {
                return
            }
            pendingBridgeCommand = PendingBridgeCommand(args: args, generation: cmdGen, isAutoHueTick: true)
        } else if let existing = pendingBridgeCommand,
                  !existing.isAutoHueTick,
                  existing.args.first == "hsv",
                  existing.args.count >= 5,
                  existing.args[4] == "on",
                  args.first == "hsv",
                  args.count == 4 {
            pendingBridgeCommand = PendingBridgeCommand(args: args + ["on"], generation: cmdGen, isAutoHueTick: false)
        } else {
            pendingBridgeCommand = PendingBridgeCommand(args: args, generation: cmdGen, isAutoHueTick: false)
        }
        guard bridgeWorkerTask == nil else { return }

        bridgeWorkerTask = Task { [weak self] in
            defer { self?.bridgeWorkerTask = nil }
            while let self, !Task.isCancelled, let nextCmd = self.pendingBridgeCommand {
                self.pendingBridgeCommand = nil
                if nextCmd.isAutoHueTick {
                    guard self.isAutoHueActive,
                          self.mode == .colour,
                          self.isPoweredOn,
                          nextCmd.generation == self.modeGeneration
                    else { continue }
                }
                let data = await self.runBridge(args: nextCmd.args)
                if let data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if (json["skipped"] as? Bool) == true {
                        self.isConnectedLAN = true
                        guard nextCmd.generation == self.modeGeneration else { continue }
                        self.modeGeneration += 1
                        self.stopAutoHue(updateStatus: false)
                        self.applyStateSnapshot(from: json)
                        let reason = (json["reason"] as? String) ?? ""
                        if reason == "powered_off" {
                            self.statusMessage = "Auto Hue pausado · Desligada"
                        } else if self.mode == .white {
                            self.statusMessage = "Auto Hue pausado · \(self.whiteStatusText())"
                        } else {
                            self.statusMessage = "Auto Hue pausado · Modo externo"
                        }
                    } else if (json["ok"] as? Bool) == true {
                        self.isConnectedLAN = true
                        guard nextCmd.generation == self.modeGeneration else { continue }
                        if nextCmd.isAutoHueTick {
                            if self.isAutoHueActive && self.mode == .colour && self.isPoweredOn {
                                if let appliedHue = json["hue"] as? Int {
                                    self.hue = Double(appliedHue)
                                }
                                self.statusMessage = self.autoHueStatusText(hue: self.normalizedHueInt)
                            }
                        } else if self.isAutoHueActive && self.mode == .colour && nextCmd.args.first == "hsv" {
                            self.statusMessage = self.autoHueStatusText(hue: self.normalizedHueInt)
                        }
                    } else if let err = json["error"] as? String, nextCmd.generation == self.modeGeneration {
                        self.statusMessage = err
                    }
                }
            }
        }
    }

    func terminateAllBackgroundWork() {
        debounceTask?.cancel()
        debounceTask = nil
        bridgeWorkerTask?.cancel()
        bridgeWorkerTask = nil
        shaderRotationTask?.cancel()
        shaderRotationTask = nil
        autoHueTask?.cancel()
        autoHueTask = nil
        autoHueNextTickDate = nil
        isAutoHueActive = false
        endAutoHueActivityAssertion()
        pendingBridgeCommand = nil
        processRegistry.terminateAll()
    }

    private func runBridge(args: [String]) async -> Data? {
        let paths = resolveBackendPaths()
        guard FileManager.default.fileExists(atPath: paths.python),
              FileManager.default.fileExists(atPath: paths.script)
        else { return nil }

        let registry = self.processRegistry
        let timeoutSeconds: TimeInterval = (args.first == "scan") ? 15.0 : 8.0
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: paths.python)
                proc.arguments = [paths.script] + args
                let pipe = Pipe()
                proc.standardOutput = pipe
                proc.standardError = pipe
                registry.insert(proc)
                let timeoutItem = DispatchWorkItem {
                    if proc.isRunning {
                        proc.terminate()
                    }
                }
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeoutSeconds, execute: timeoutItem)
                defer {
                    timeoutItem.cancel()
                    registry.remove(proc)
                }
                do {
                    try proc.run()
                    proc.waitUntilExit()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    continuation.resume(returning: data)
                } catch {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    private func resolveBackendPaths() -> (python: String, script: String) {
        let devRoot = "/Users/mcp/.gemini/antigravity/scratch/smart-iot/Backend"
        if let resURL = Bundle.main.resourceURL {
            let bundledPy = resURL.appendingPathComponent("Backend/.venv/bin/python3").path
            let bundledScript = resURL.appendingPathComponent("Backend/bulb_bridge.py").path
            if FileManager.default.fileExists(atPath: bundledPy) {
                return (bundledPy, bundledScript)
            }
        }
        return ("\(devRoot)/.venv/bin/python3", "\(devRoot)/bulb_bridge.py")
    }

    private func hsvToSIMD(h: Double, s: Double, v: Double) -> SIMD3<Float> {
        let rgb = hsvToRGB255(h: h, s: s, v: v)
        return SIMD3(Float(rgb.r) / 255.0, Float(rgb.g) / 255.0, Float(rgb.b) / 255.0)
    }

    private func hsvToRGB255(h: Double, s: Double, v: Double) -> (r: Int, g: Int, b: Int) {
        let c = v * s
        let x = c * (1 - abs((h / 60.0).truncatingRemainder(dividingBy: 2) - 1))
        let m = v - c
        let (r1, g1, b1): (Double, Double, Double) = switch h {
        case 0..<60: (c, x, 0)
        case 60..<120: (x, c, 0)
        case 120..<180: (0, c, x)
        case 180..<240: (0, x, c)
        case 240..<300: (x, 0, c)
        default: (c, 0, x)
        }
        return (
            Int(round((r1 + m) * 255)),
            Int(round((g1 + m) * 255)),
            Int(round((b1 + m) * 255))
        )
    }
}
