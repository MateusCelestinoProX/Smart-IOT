import AppKit
import SwiftUI

enum SmartNavID {
    // Main Window
    static let headerPower = "main.power"
    static func mode(_ mode: BulbMode) -> String { "mode.\(mode.rawValue)" }

    static let colourWheel = "colour.wheel"
    static let colourSaturation = "colour.saturation"
    static let colourBrightness = "colour.brightness"
    static let colourAutoHue = "colour.autoHue"

    static let whiteKelvin = "white.kelvin"
    static let whiteBrightness = "white.brightness"

    static func scene(_ index: Int) -> String { "scene.\(index)" }

    static let footerShaders = "footer.shaders"
    static let footerSave = "footer.save"
    static let footerProfiles = "footer.profiles"
    static let footerLAN = "footer.lan"

    // Shader Gallery Sheet
    static let shaderClose = "shader.close"
    static let shaderSearch = "shader.search"
    static func shaderCategory(_ cat: ShaderCategory) -> String { "shader.cat.\(cat.rawValue)" }
    static func shaderItem(_ id: String) -> String { "shader.item.\(id)" }

    // Save Profile Sheet
    static let saveName = "save.name"
    static let saveCancel = "save.cancel"
    static let saveConfirm = "save.confirm"

    // Profile Manager Sheet
    static let profilesClear = "profiles.clear"
    static let profilesClose = "profiles.close"
    static func profilePlay(_ id: UUID) -> String { "profile.play.\(id.uuidString)" }
    static func profileEdit(_ id: UUID) -> String { "profile.edit.\(id.uuidString)" }
    static func profileDelete(_ id: UUID) -> String { "profile.delete.\(id.uuidString)" }
    static func profileEditField(_ id: UUID) -> String { "profile.editField.\(id.uuidString)" }
    static func profileSaveName(_ id: UUID) -> String { "profile.saveName.\(id.uuidString)" }
    static func profileUseCurrent(_ id: UUID) -> String { "profile.useCurrent.\(id.uuidString)" }

    // LAN Settings Sheet
    static let lanDeviceID = "lan.deviceID"
    static let lanIP = "lan.ip"
    static let lanLocalKey = "lan.localKey"
    static let lanVersion = "lan.version"
    static let lanScan = "lan.scan"
    static let lanClose = "lan.close"
    static let lanSave = "lan.save"
}

enum SmartNavDirection {
    case up, down, left, right
}

struct SmartNavContext {
    let controller: BulbController
    let selectedCategory: ShaderCategory
    let shaderSearch: String
    let filteredShaders: [BinauralShader]
    let editingProfileID: UUID?

    let setShaderSearch: (String) -> Void
    let setShaderCategory: (ShaderCategory) -> Void
    let focusField: (String?) -> Void
    let openSaveProfile: () -> Void
    let confirmSaveProfile: () -> Void
    let startEditProfile: (BulbProfile) -> Void
    let cancelEditProfile: () -> Void
    let saveEditProfileName: (UUID) -> Void
    let updateEditProfileCurrent: (UUID) -> Void
    let deleteProfile: (UUID) -> Void
    let scrollTo: (String) -> Void
}

@MainActor
@Observable
final class SmartKeyboardNav {
    var focusedId: String?
    var isActive = false
    var isEditingWheel = false
    private var wheelOriginalHue: Double?
    var contextProvider: (() -> SmartNavContext)?
    var shaderScrollTo: ((String) -> Void)?
    var profileScrollTo: ((String) -> Void)?

    private var keyMonitor: Any?
    private var mouseMonitor: Any?
    private var lastSheet: String?

    func startMonitoring() {
        stopMonitoring()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            guard let self else { return event }
            let consumed = MainActor.assumeIsolated {
                self.handleKeyDown(event)
            }
            return consumed ? nil : event
        }

        mouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] event in
            guard let self else { return event }
            MainActor.assumeIsolated {
                if self.isActive || self.focusedId != nil {
                    self.clearFocus()
                }
            }
            return event
        }
    }

    func stopMonitoring() {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        if let mouseMonitor {
            NSEvent.removeMonitor(mouseMonitor)
            self.mouseMonitor = nil
        }
    }

    func isFocused(_ id: String) -> Bool {
        isActive && focusedId == id
    }

    func clearFocus() {
        isActive = false
        focusedId = nil
        isEditingWheel = false
        wheelOriginalHue = nil
    }

    func focus(_ id: String, ctx: SmartNavContext? = nil, scroll: Bool = true) {
        isActive = true
        focusedId = id
        let resolved = ctx ?? contextProvider?()
        if let resolved {
            if isTextInputID(id) {
                resolved.focusField(id)
            } else {
                resolved.focusField(nil)
            }
            if scroll {
                if id.hasPrefix("shader.item.") || id.hasPrefix("shader.cat.") {
                    shaderScrollTo?(id)
                } else if id.hasPrefix("profile.") {
                    profileScrollTo?(id)
                } else {
                    resolved.scrollTo(id)
                }
            }
        }
    }

    func handleSheetChange(sheet: String?, ctx: SmartNavContext) {
        defer { lastSheet = sheet }
        guard lastSheet != sheet else { return }

        if let sheet {
            switch sheet {
            case "shaders":
                let active = ctx.filteredShaders.first { $0.id == ctx.controller.selectedShader.id }
                let target = active.map { SmartNavID.shaderItem($0.id) } ?? SmartNavID.shaderSearch
                focus(target, ctx: ctx)
            case "save":
                focus(SmartNavID.saveName, ctx: ctx, scroll: false)
            case "profiles":
                if let first = ctx.controller.savedProfiles.first {
                    focus(SmartNavID.profilePlay(first.id), ctx: ctx)
                } else {
                    focus(SmartNavID.profilesClose, ctx: ctx, scroll: false)
                }
            case "lan":
                focus(SmartNavID.lanIP, ctx: ctx, scroll: false)
            default:
                break
            }
        } else if let prev = lastSheet, isActive {
            switch prev {
            case "shaders": focus(SmartNavID.footerShaders, ctx: ctx, scroll: false)
            case "save": focus(SmartNavID.footerSave, ctx: ctx, scroll: false)
            case "profiles": focus(SmartNavID.footerProfiles, ctx: ctx, scroll: false)
            case "lan": focus(SmartNavID.footerLAN, ctx: ctx, scroll: false)
            default: break
            }
        }
    }

    func footerHintText(for controller: BulbController) -> String {
        if controller.showShaderGallery {
            return "↑↓←→ navegar shaders  •  Enter aplicar  •  Esc fechar"
        }
        if controller.showSaveProfile {
            return "↑↓←→ campos/botões  •  Enter salvar  •  Esc cancelar"
        }
        if controller.showProfileManager {
            return "↑↓←→ perfis/ações  •  Enter confirmar  •  Esc voltar"
        }
        if controller.showLANSettings {
            return "↑↓←→ campos/ações  •  Enter confirmar  •  Esc fechar"
        }
        switch focusedId {
        case SmartNavID.colourWheel:
            return isEditingWheel
                ? "Editando Hue: ←→↑↓ ±1° (Shift ±5°)  •  Enter fixar  •  Esc cancelar"
                : "Enter editar ±1°  •  ←→ Hue ±5° (Shift ±15°)  •  ↑↓ navegar"
        case SmartNavID.whiteKelvin:
            return "←→ Kelvin ±5% (Shift ±15%)  •  ↑↓ navegar  •  Esc limpar"
        case SmartNavID.colourSaturation, SmartNavID.colourBrightness, SmartNavID.whiteBrightness:
            return "←→ ajustar ±2% (Shift ±10%)  •  ↑↓ navegar  •  Esc limpar"
        default:
            return "↑↓←→ navegar  •  Enter confirmar  •  Tab alternar  •  Esc voltar"
        }
    }

    private func isTextInputID(_ id: String) -> Bool {
        id == SmartNavID.shaderSearch
            || id == SmartNavID.saveName
            || id.hasPrefix("profile.editField.")
            || id == SmartNavID.lanDeviceID
            || id == SmartNavID.lanIP
            || id == SmartNavID.lanLocalKey
            || id == SmartNavID.lanVersion
    }

    private func activeSheet(for controller: BulbController) -> String? {
        if controller.showShaderGallery { return "shaders" }
        if controller.showSaveProfile { return "save" }
        if controller.showProfileManager { return "profiles" }
        if controller.showLANSettings { return "lan" }
        return nil
    }

    private func handleKeyDown(_ event: NSEvent) -> Bool {
        guard let window = event.window, window.isKeyWindow else { return false }
        let mods = event.modifierFlags.intersection([.command, .control, .option])
        if !mods.isEmpty { return false }
        guard let ctx = contextProvider?() else { return false }

        // Do not intercept keys inside MenuBarExtra popover window
        let className = String(describing: type(of: window))
        if className.contains("MenuBarExtra") || className.contains("StatusBar") {
            return false
        }

        let keyCode = event.keyCode
        let isRepeat = event.isARepeat
        let isShift = event.modifierFlags.contains(.shift)

        // 53 = Escape
        if keyCode == 53 {
            if isRepeat { return true }
            return handleEscape(ctx: ctx, window: window)
        }

        // 36 = Return, 76 = Numpad Enter
        if keyCode == 36 || keyCode == 76 {
            if isRepeat { return true }
            return handleEnter(ctx: ctx)
        }

        // 48 = Tab
        if keyCode == 48 {
            if isRepeat { return true }
            return handleTab(reverse: isShift, ctx: ctx)
        }

        // Arrows: 126 Up, 125 Down, 123 Left, 124 Right
        let direction: SmartNavDirection? = {
            switch keyCode {
            case 126: return .up
            case 125: return .down
            case 123: return .left
            case 124: return .right
            default: return nil
            }
        }()

        guard let dir = direction else { return false }

        // Allow left/right caret movement inside active TextField unless at edges
        if let textEditor = window.firstResponder as? NSTextView, (dir == .left || dir == .right) {
            let textLen = textEditor.string.count
            let sel = textEditor.selectedRange()
            if dir == .left && (sel.location > 0 || sel.length > 0) { return false }
            if dir == .right && (sel.location + sel.length < textLen || sel.length > 0) { return false }
        }

        return handleArrow(dir, isShift: isShift, ctx: ctx)
    }

    // MARK: - Escape

    private func handleEscape(ctx: SmartNavContext, window: NSWindow) -> Bool {
        let c = ctx.controller

        // Sheet: Shader Gallery
        if c.showShaderGallery {
            if !ctx.shaderSearch.isEmpty {
                ctx.setShaderSearch("")
                if focusedId == SmartNavID.shaderSearch || window.firstResponder is NSTextView {
                    focus(SmartNavID.shaderSearch, ctx: ctx, scroll: false)
                } else {
                    focus(SmartNavID.shaderCategory(ctx.selectedCategory), ctx: ctx, scroll: false)
                }
                return true
            }
            if focusedId == SmartNavID.shaderSearch || window.firstResponder is NSTextView {
                if let first = ctx.filteredShaders.first {
                    focus(SmartNavID.shaderItem(first.id), ctx: ctx)
                } else {
                    focus(SmartNavID.shaderClose, ctx: ctx, scroll: false)
                }
                return true
            }
            c.showShaderGallery = false
            focus(SmartNavID.footerShaders, ctx: ctx, scroll: false)
            return true
        }

        // Sheet: Save Profile
        if c.showSaveProfile {
            ctx.focusField(nil)
            c.showSaveProfile = false
            focus(SmartNavID.footerSave, ctx: ctx, scroll: false)
            return true
        }

        // Sheet: Profile Manager
        if c.showProfileManager {
            if let editId = ctx.editingProfileID {
                ctx.cancelEditProfile()
                focus(SmartNavID.profileEdit(editId), ctx: ctx, scroll: false)
                return true
            }
            c.showProfileManager = false
            focus(SmartNavID.footerProfiles, ctx: ctx, scroll: false)
            return true
        }

        // Sheet: LAN Settings
        if c.showLANSettings {
            ctx.focusField(nil)
            c.showLANSettings = false
            focus(SmartNavID.footerLAN, ctx: ctx, scroll: false)
            return true
        }

        // Main window: cancels Hue-edit mode first (restoring original hue)
        if isEditingWheel {
            if let orig = wheelOriginalHue {
                c.hue = orig
                c.resetAutoHueCountdown()
                c.commitCurrentState()
            }
            isEditingWheel = false
            wheelOriginalHue = nil
            focus(SmartNavID.colourWheel, ctx: ctx, scroll: false)
            return true
        }

        // Main window: if not on mode bar, return to active mode tab; otherwise clear focus ring
        if isActive, let current = focusedId, !current.hasPrefix("mode.") {
            focus(SmartNavID.mode(c.mode), ctx: ctx, scroll: false)
            return true
        }
        clearFocus()
        return true
    }

    // MARK: - Enter

    private func handleEnter(ctx: SmartNavContext) -> Bool {
        let c = ctx.controller
        guard isActive, let current = focusedId else {
            focus(initialTarget(ctx: ctx), ctx: ctx)
            return true
        }

        // Header
        if current == SmartNavID.headerPower {
            c.togglePower()
            return true
        }

        // Modes: enter main control card
        if current.hasPrefix("mode.") {
            let raw = String(current.dropFirst("mode.".count))
            if let m = BulbMode(rawValue: raw) {
                if c.mode != m {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        c.selectMode(m)
                    }
                }
                focus(firstMainControl(for: m, ctx: ctx), ctx: ctx, scroll: false)
            }
            return true
        }

        // Colour controls
        if current == SmartNavID.colourAutoHue {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                c.toggleAutoHue()
            }
            return true
        }
        if current == SmartNavID.colourWheel {
            if isEditingWheel {
                isEditingWheel = false
                wheelOriginalHue = nil
                c.resetAutoHueCountdown()
                c.commitCurrentState()
            } else {
                wheelOriginalHue = c.hue
                isEditingWheel = true
            }
            return true
        }
        if current == SmartNavID.colourSaturation || current == SmartNavID.colourBrightness ||
            current == SmartNavID.whiteKelvin || current == SmartNavID.whiteBrightness {
            c.commitCurrentState()
            return true
        }

        // Scenes
        if current.hasPrefix("scene."), let idx = Int(current.dropFirst("scene.".count)),
           idx >= 0 && idx < c.presets.count {
            c.applyPreset(c.presets[idx])
            return true
        }

        // Footer buttons
        if current == SmartNavID.footerShaders {
            c.showShaderGallery = true
            return true
        }
        if current == SmartNavID.footerSave {
            ctx.openSaveProfile()
            return true
        }
        if current == SmartNavID.footerProfiles {
            c.showProfileManager = true
            return true
        }
        if current == SmartNavID.footerLAN {
            c.showLANSettings = true
            return true
        }

        // Shader Gallery sheet
        if current == SmartNavID.shaderClose {
            c.showShaderGallery = false
            focus(SmartNavID.footerShaders, ctx: ctx, scroll: false)
            return true
        }
        if current == SmartNavID.shaderSearch {
            if let first = ctx.filteredShaders.first {
                focus(SmartNavID.shaderItem(first.id), ctx: ctx)
            }
            return true
        }
        if current.hasPrefix("shader.cat.") {
            let raw = String(current.dropFirst("shader.cat.".count))
            if let cat = ShaderCategory(rawValue: raw) {
                ctx.setShaderCategory(cat)
                if let first = ctx.filteredShaders.first {
                    focus(SmartNavID.shaderItem(first.id), ctx: ctx)
                }
            }
            return true
        }
        if current.hasPrefix("shader.item.") {
            let id = String(current.dropFirst("shader.item.".count))
            if let shader = BinauralShader.all.first(where: { $0.id == id }) {
                c.selectShader(shader)
            }
            return true
        }

        // Save Profile sheet
        if current == SmartNavID.saveName || current == SmartNavID.saveConfirm {
            ctx.confirmSaveProfile()
            focus(SmartNavID.footerSave, ctx: ctx, scroll: false)
            return true
        }
        if current == SmartNavID.saveCancel {
            ctx.focusField(nil)
            c.showSaveProfile = false
            focus(SmartNavID.footerSave, ctx: ctx, scroll: false)
            return true
        }

        // Profile Manager sheet
        if current == SmartNavID.profilesClear {
            c.clearProfiles()
            focus(SmartNavID.profilesClose, ctx: ctx, scroll: false)
            return true
        }
        if current == SmartNavID.profilesClose {
            ctx.cancelEditProfile()
            c.showProfileManager = false
            focus(SmartNavID.footerProfiles, ctx: ctx, scroll: false)
            return true
        }
        if current.hasPrefix("profile.play."),
           let id = UUID(uuidString: String(current.dropFirst("profile.play.".count))),
           let prof = c.savedProfiles.first(where: { $0.id == id }) {
            c.applyProfile(prof)
            return true
        }
        if current.hasPrefix("profile.edit."),
           let id = UUID(uuidString: String(current.dropFirst("profile.edit.".count))),
           let prof = c.savedProfiles.first(where: { $0.id == id }) {
            if ctx.editingProfileID == id {
                ctx.cancelEditProfile()
                focus(current, ctx: ctx, scroll: false)
            } else {
                ctx.startEditProfile(prof)
                focus(SmartNavID.profileEditField(id), ctx: ctx, scroll: false)
            }
            return true
        }
        if current.hasPrefix("profile.delete."),
           let id = UUID(uuidString: String(current.dropFirst("profile.delete.".count))) {
            let oldIdx = c.savedProfiles.firstIndex(where: { $0.id == id }) ?? 0
            ctx.deleteProfile(id)
            let remaining = c.savedProfiles
            if let nextProf = remaining.indices.contains(oldIdx) ? remaining[oldIdx] : remaining.last {
                focus(SmartNavID.profilePlay(nextProf.id), ctx: ctx)
            } else {
                focus(SmartNavID.profilesClose, ctx: ctx, scroll: false)
            }
            return true
        }
        if current.hasPrefix("profile.editField."),
           let id = UUID(uuidString: String(current.dropFirst("profile.editField.".count))) {
            ctx.saveEditProfileName(id)
            focus(SmartNavID.profileEdit(id), ctx: ctx, scroll: false)
            return true
        }
        if current.hasPrefix("profile.saveName."),
           let id = UUID(uuidString: String(current.dropFirst("profile.saveName.".count))) {
            ctx.saveEditProfileName(id)
            focus(SmartNavID.profileEdit(id), ctx: ctx, scroll: false)
            return true
        }
        if current.hasPrefix("profile.useCurrent."),
           let id = UUID(uuidString: String(current.dropFirst("profile.useCurrent.".count))) {
            ctx.updateEditProfileCurrent(id)
            focus(SmartNavID.profileEdit(id), ctx: ctx, scroll: false)
            return true
        }

        // LAN Settings sheet
        if current == SmartNavID.lanScan {
            c.scanLAN()
            return true
        }
        if current == SmartNavID.lanClose {
            ctx.focusField(nil)
            c.showLANSettings = false
            focus(SmartNavID.footerLAN, ctx: ctx, scroll: false)
            return true
        }
        if current == SmartNavID.lanSave || current == SmartNavID.lanVersion {
            ctx.focusField(nil)
            c.saveLANConfig()
            c.showLANSettings = false
            focus(SmartNavID.footerLAN, ctx: ctx, scroll: false)
            return true
        }
        if current == SmartNavID.lanDeviceID {
            focus(SmartNavID.lanIP, ctx: ctx, scroll: false)
            return true
        }
        if current == SmartNavID.lanIP {
            focus(SmartNavID.lanLocalKey, ctx: ctx, scroll: false)
            return true
        }
        if current == SmartNavID.lanLocalKey {
            focus(SmartNavID.lanVersion, ctx: ctx, scroll: false)
            return true
        }

        return true
    }

    // MARK: - Tab

    private func handleTab(reverse: Bool, ctx: SmartNavContext) -> Bool {
        let c = ctx.controller
        guard isActive, let current = focusedId else {
            focus(initialTarget(ctx: ctx), ctx: ctx)
            return true
        }
        if isEditingWheel {
            isEditingWheel = false
            wheelOriginalHue = nil
        }

        if let sheet = activeSheet(for: c) {
            let order = linearOrder(for: sheet, ctx: ctx)
            guard !order.isEmpty else { return true }
            let idx = order.firstIndex(of: current) ?? 0
            let nextIdx = reverse ? (idx - 1 + order.count) % order.count : (idx + 1) % order.count
            focus(order[nextIdx], ctx: ctx)
            return true
        }

        let order = mainLinearOrder(ctx: ctx)
        guard !order.isEmpty else { return true }
        let idx = order.firstIndex(of: current) ?? 0
        let nextIdx = reverse ? (idx - 1 + order.count) % order.count : (idx + 1) % order.count
        focus(order[nextIdx], ctx: ctx, scroll: false)
        return true
    }

    private func mainLinearOrder(ctx: SmartNavContext) -> [String] {
        var list = [SmartNavID.headerPower]
        list.append(contentsOf: BulbMode.allCases.map { SmartNavID.mode($0) })
        switch ctx.controller.mode {
        case .colour:
            list.append(contentsOf: [SmartNavID.colourWheel, SmartNavID.colourSaturation, SmartNavID.colourBrightness, SmartNavID.colourAutoHue])
        case .white:
            list.append(contentsOf: [SmartNavID.whiteKelvin, SmartNavID.whiteBrightness])
        case .scenes:
            list.append(contentsOf: ctx.controller.presets.indices.map { SmartNavID.scene($0) })
        }
        list.append(contentsOf: [SmartNavID.footerShaders, SmartNavID.footerSave, SmartNavID.footerProfiles, SmartNavID.footerLAN])
        return list
    }

    private func linearOrder(for sheet: String, ctx: SmartNavContext) -> [String] {
        switch sheet {
        case "shaders":
            var list = [SmartNavID.shaderClose, SmartNavID.shaderSearch]
            list.append(contentsOf: ShaderCategory.allCases.map { SmartNavID.shaderCategory($0) })
            list.append(contentsOf: ctx.filteredShaders.map { SmartNavID.shaderItem($0.id) })
            return list
        case "save":
            return [SmartNavID.saveName, SmartNavID.saveCancel, SmartNavID.saveConfirm]
        case "profiles":
            var list: [String] = []
            if !ctx.controller.savedProfiles.isEmpty { list.append(SmartNavID.profilesClear) }
            list.append(SmartNavID.profilesClose)
            for p in ctx.controller.savedProfiles {
                list.append(SmartNavID.profilePlay(p.id))
                list.append(SmartNavID.profileEdit(p.id))
                list.append(SmartNavID.profileDelete(p.id))
                if ctx.editingProfileID == p.id {
                    list.append(SmartNavID.profileEditField(p.id))
                    list.append(SmartNavID.profileSaveName(p.id))
                    list.append(SmartNavID.profileUseCurrent(p.id))
                }
            }
            return list
        case "lan":
            return [SmartNavID.lanDeviceID, SmartNavID.lanIP, SmartNavID.lanLocalKey, SmartNavID.lanVersion,
                    SmartNavID.lanScan, SmartNavID.lanClose, SmartNavID.lanSave]
        default:
            return []
        }
    }

    // MARK: - Arrows

    private func handleArrow(_ dir: SmartNavDirection, isShift: Bool, ctx: SmartNavContext) -> Bool {
        let c = ctx.controller
        guard isActive, let current = focusedId else {
            focus(initialTarget(ctx: ctx), ctx: ctx)
            return true
        }

        // Inline Hue-by-Hue editing mode: simple arrows step 1° (Shift = 5°)
        if isEditingWheel && current == SmartNavID.colourWheel {
            let sign = (dir == .right || dir == .up) ? 1.0 : -1.0
            let step = isShift ? 5.0 : 1.0
            var next = round(c.hue + sign * step).truncatingRemainder(dividingBy: 360.0)
            if next < 0 { next += 360.0 }
            c.hue = next
            c.resetAutoHueCountdown()
            c.commitCurrentState()
            return true
        }

        // Interactive radial/slider controls on Left/Right
        if dir == .left || dir == .right {
            let sign = dir == .right ? 1.0 : -1.0
            switch current {
            case SmartNavID.colourWheel:
                let step = isShift ? 15.0 : 5.0
                var next = (c.hue + sign * step).truncatingRemainder(dividingBy: 360.0)
                if next < 0 { next += 360.0 }
                c.hue = next
                c.resetAutoHueCountdown()
                c.commitCurrentState()
                return true
            case SmartNavID.colourSaturation:
                let step = isShift ? 0.10 : 0.02
                c.saturation = min(1.0, max(0.0, c.saturation + sign * step))
                c.commitCurrentState()
                return true
            case SmartNavID.colourBrightness, SmartNavID.whiteBrightness:
                let step = isShift ? 10.0 : 2.0
                c.brightness = min(100.0, max(1.0, c.brightness + sign * step))
                c.commitCurrentState()
                return true
            case SmartNavID.whiteKelvin:
                let step = isShift ? 15.0 : 5.0
                c.kelvinPct = min(100.0, max(0.0, c.kelvinPct + sign * step))
                c.commitCurrentState()
                return true
            default:
                break
            }
        }

        let next: String?
        if c.showShaderGallery {
            next = resolveShaderGallery(from: current, dir: dir, ctx: ctx)
        } else if c.showSaveProfile {
            next = resolveSaveSheet(from: current, dir: dir)
        } else if c.showProfileManager {
            next = resolveProfilesSheet(from: current, dir: dir, ctx: ctx)
        } else if c.showLANSettings {
            next = resolveLANSheet(from: current, dir: dir)
        } else {
            next = resolveMain(from: current, dir: dir, ctx: ctx)
        }

        if let next {
            focus(next, ctx: ctx)
        }
        return true
    }

    private func initialTarget(ctx: SmartNavContext) -> String {
        let c = ctx.controller
        if c.showShaderGallery {
            return ctx.filteredShaders.first.map { SmartNavID.shaderItem($0.id) } ?? SmartNavID.shaderSearch
        }
        if c.showSaveProfile { return SmartNavID.saveName }
        if c.showProfileManager {
            return c.savedProfiles.first.map { SmartNavID.profilePlay($0.id) } ?? SmartNavID.profilesClose
        }
        if c.showLANSettings { return SmartNavID.lanIP }
        return SmartNavID.mode(c.mode)
    }

    private func firstMainControl(for mode: BulbMode, ctx: SmartNavContext) -> String {
        switch mode {
        case .colour: return SmartNavID.colourWheel
        case .white: return SmartNavID.whiteKelvin
        case .scenes: return ctx.controller.presets.isEmpty ? SmartNavID.footerShaders : SmartNavID.scene(0)
        }
    }

    private func resolveMain(from current: String, dir: SmartNavDirection, ctx: SmartNavContext) -> String? {
        let c = ctx.controller
        let modes = BulbMode.allCases
        let footer = [SmartNavID.footerShaders, SmartNavID.footerSave, SmartNavID.footerProfiles, SmartNavID.footerLAN]

        if current == SmartNavID.headerPower {
            return dir == .down ? SmartNavID.mode(c.mode) : nil
        }

        if current.hasPrefix("mode.") {
            let raw = String(current.dropFirst("mode.".count))
            guard let idx = modes.firstIndex(where: { $0.rawValue == raw }) else { return nil }
            switch dir {
            case .up: return SmartNavID.headerPower
            case .down: return firstMainControl(for: c.mode, ctx: ctx)
            case .left:
                guard idx > 0 else { return nil }
                let m = modes[idx - 1]
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { c.selectMode(m) }
                return SmartNavID.mode(m)
            case .right:
                guard idx < modes.count - 1 else { return nil }
                let m = modes[idx + 1]
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { c.selectMode(m) }
                return SmartNavID.mode(m)
            }
        }

        // Colour mode
        if current == SmartNavID.colourWheel {
            return dir == .up ? SmartNavID.mode(.colour) : (dir == .down ? SmartNavID.colourSaturation : nil)
        }
        if current == SmartNavID.colourSaturation {
            return dir == .up ? SmartNavID.colourWheel : (dir == .down ? SmartNavID.colourBrightness : nil)
        }
        if current == SmartNavID.colourBrightness {
            return dir == .up ? SmartNavID.colourSaturation : (dir == .down ? SmartNavID.colourAutoHue : nil)
        }
        if current == SmartNavID.colourAutoHue {
            return dir == .up ? SmartNavID.colourBrightness : (dir == .down ? SmartNavID.footerShaders : nil)
        }

        // White mode
        if current == SmartNavID.whiteKelvin {
            return dir == .up ? SmartNavID.mode(.white) : (dir == .down ? SmartNavID.whiteBrightness : nil)
        }
        if current == SmartNavID.whiteBrightness {
            return dir == .up ? SmartNavID.whiteKelvin : (dir == .down ? SmartNavID.footerShaders : nil)
        }

        // Scenes (2-column grid)
        if current.hasPrefix("scene."), let idx = Int(current.dropFirst("scene.".count)) {
            let count = c.presets.count
            let cols = 2
            let col = idx % cols
            switch dir {
            case .left: return col > 0 ? SmartNavID.scene(idx - 1) : nil
            case .right: return (col < cols - 1 && idx + 1 < count) ? SmartNavID.scene(idx + 1) : nil
            case .up: return idx - cols >= 0 ? SmartNavID.scene(idx - cols) : SmartNavID.mode(.scenes)
            case .down:
                if idx + cols < count { return SmartNavID.scene(idx + cols) }
                return SmartNavID.footerShaders
            }
        }

        // Footer bar
        if let idx = footer.firstIndex(of: current) {
            switch dir {
            case .left: return idx > 0 ? footer[idx - 1] : nil
            case .right: return idx < footer.count - 1 ? footer[idx + 1] : nil
            case .up:
                switch c.mode {
                case .colour: return SmartNavID.colourAutoHue
                case .white: return SmartNavID.whiteBrightness
                case .scenes: return c.presets.isEmpty ? SmartNavID.mode(.scenes) : SmartNavID.scene(max(0, c.presets.count - 1))
                }
            case .down: return nil
            }
        }

        return nil
    }

    private func resolveShaderGallery(from current: String, dir: SmartNavDirection, ctx: SmartNavContext) -> String? {
        let cats = ShaderCategory.allCases
        let items = ctx.filteredShaders
        let cols = 3

        if current == SmartNavID.shaderClose {
            return dir == .down ? SmartNavID.shaderSearch : nil
        }
        if current == SmartNavID.shaderSearch {
            switch dir {
            case .up: return SmartNavID.shaderClose
            case .down: return SmartNavID.shaderCategory(ctx.selectedCategory)
            case .left, .right: return nil
            }
        }
        if current.hasPrefix("shader.cat.") {
            let raw = String(current.dropFirst("shader.cat.".count))
            guard let idx = cats.firstIndex(where: { $0.rawValue == raw }) else { return nil }
            switch dir {
            case .up: return SmartNavID.shaderSearch
            case .down: return items.first.map { SmartNavID.shaderItem($0.id) }
            case .left:
                guard idx > 0 else { return nil }
                let nextCat = cats[idx - 1]
                ctx.setShaderCategory(nextCat)
                return SmartNavID.shaderCategory(nextCat)
            case .right:
                guard idx < cats.count - 1 else { return nil }
                let nextCat = cats[idx + 1]
                ctx.setShaderCategory(nextCat)
                return SmartNavID.shaderCategory(nextCat)
            }
        }
        if current.hasPrefix("shader.item.") {
            let id = String(current.dropFirst("shader.item.".count))
            guard let idx = items.firstIndex(where: { $0.id == id }) else {
                return items.first.map { SmartNavID.shaderItem($0.id) } ?? SmartNavID.shaderCategory(ctx.selectedCategory)
            }
            let col = idx % cols
            switch dir {
            case .left: return col > 0 ? SmartNavID.shaderItem(items[idx - 1].id) : nil
            case .right: return (col < cols - 1 && idx + 1 < items.count) ? SmartNavID.shaderItem(items[idx + 1].id) : nil
            case .up:
                return idx - cols >= 0 ? SmartNavID.shaderItem(items[idx - cols].id) : SmartNavID.shaderCategory(ctx.selectedCategory)
            case .down:
                if idx + cols < items.count { return SmartNavID.shaderItem(items[idx + cols].id) }
                let lastRowStart = ((items.count - 1) / cols) * cols
                if idx < lastRowStart, let last = items.last { return SmartNavID.shaderItem(last.id) }
                return nil
            }
        }
        return nil
    }

    private func resolveSaveSheet(from current: String, dir: SmartNavDirection) -> String? {
        switch current {
        case SmartNavID.saveName:
            return dir == .down ? SmartNavID.saveConfirm : nil
        case SmartNavID.saveCancel:
            return dir == .up ? SmartNavID.saveName : (dir == .right ? SmartNavID.saveConfirm : nil)
        case SmartNavID.saveConfirm:
            return dir == .up ? SmartNavID.saveName : (dir == .left ? SmartNavID.saveCancel : nil)
        default:
            return nil
        }
    }

    private func resolveProfilesSheet(from current: String, dir: SmartNavDirection, ctx: SmartNavContext) -> String? {
        let profiles = ctx.controller.savedProfiles
        let hasClear = !profiles.isEmpty

        if current == SmartNavID.profilesClear {
            if dir == .right { return SmartNavID.profilesClose }
            if dir == .down { return profiles.first.map { SmartNavID.profilePlay($0.id) } }
            return nil
        }
        if current == SmartNavID.profilesClose {
            if dir == .left && hasClear { return SmartNavID.profilesClear }
            if dir == .down { return profiles.first.map { SmartNavID.profilePlay($0.id) } }
            return nil
        }

        let parts = current.split(separator: ".")
        guard parts.count == 3,
              let id = UUID(uuidString: String(parts[2])),
              let rowIdx = profiles.firstIndex(where: { $0.id == id }) else { return nil }
        let kind = String(parts[1])
        let isEditingThis = (ctx.editingProfileID == id)

        switch kind {
        case "play":
            if dir == .right { return SmartNavID.profileEdit(id) }
            if dir == .up { return rowIdx > 0 ? SmartNavID.profilePlay(profiles[rowIdx - 1].id) : SmartNavID.profilesClose }
            if dir == .down {
                if isEditingThis { return SmartNavID.profileEditField(id) }
                return rowIdx + 1 < profiles.count ? SmartNavID.profilePlay(profiles[rowIdx + 1].id) : nil
            }
        case "edit":
            if dir == .left { return SmartNavID.profilePlay(id) }
            if dir == .right { return SmartNavID.profileDelete(id) }
            if dir == .up { return rowIdx > 0 ? SmartNavID.profileEdit(profiles[rowIdx - 1].id) : SmartNavID.profilesClose }
            if dir == .down {
                if isEditingThis { return SmartNavID.profileSaveName(id) }
                return rowIdx + 1 < profiles.count ? SmartNavID.profileEdit(profiles[rowIdx + 1].id) : nil
            }
        case "delete":
            if dir == .left { return SmartNavID.profileEdit(id) }
            if dir == .up { return rowIdx > 0 ? SmartNavID.profileDelete(profiles[rowIdx - 1].id) : SmartNavID.profilesClose }
            if dir == .down {
                if isEditingThis { return SmartNavID.profileUseCurrent(id) }
                return rowIdx + 1 < profiles.count ? SmartNavID.profileDelete(profiles[rowIdx + 1].id) : nil
            }
        case "editField":
            if dir == .right { return SmartNavID.profileSaveName(id) }
            if dir == .up { return SmartNavID.profilePlay(id) }
            if dir == .down { return rowIdx + 1 < profiles.count ? SmartNavID.profilePlay(profiles[rowIdx + 1].id) : nil }
        case "saveName":
            if dir == .left { return SmartNavID.profileEditField(id) }
            if dir == .right { return SmartNavID.profileUseCurrent(id) }
            if dir == .up { return SmartNavID.profileEdit(id) }
            if dir == .down { return rowIdx + 1 < profiles.count ? SmartNavID.profileEdit(profiles[rowIdx + 1].id) : nil }
        case "useCurrent":
            if dir == .left { return SmartNavID.profileSaveName(id) }
            if dir == .up { return SmartNavID.profileDelete(id) }
            if dir == .down { return rowIdx + 1 < profiles.count ? SmartNavID.profileDelete(profiles[rowIdx + 1].id) : nil }
        default:
            break
        }
        return nil
    }

    private func resolveLANSheet(from current: String, dir: SmartNavDirection) -> String? {
        let fields = [SmartNavID.lanDeviceID, SmartNavID.lanIP, SmartNavID.lanLocalKey, SmartNavID.lanVersion]
        let buttons = [SmartNavID.lanScan, SmartNavID.lanClose, SmartNavID.lanSave]

        if let idx = fields.firstIndex(of: current) {
            if dir == .up && idx > 0 { return fields[idx - 1] }
            if dir == .down { return idx + 1 < fields.count ? fields[idx + 1] : SmartNavID.lanSave }
            return nil
        }
        if let idx = buttons.firstIndex(of: current) {
            if dir == .left && idx > 0 { return buttons[idx - 1] }
            if dir == .right && idx + 1 < buttons.count { return buttons[idx + 1] }
            if dir == .up { return SmartNavID.lanVersion }
            return nil
        }
        return nil
    }
}
