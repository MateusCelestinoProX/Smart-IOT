import AppKit
import SwiftUI

@MainActor
final class SmartIOTAppDelegate: NSObject, NSApplicationDelegate {
    weak var controller: BulbController?
    private var windowCloseObserver: NSObjectProtocol?

    func applicationWillFinishLaunching(_ notification: Notification) {
        guard Self.isRunningFromApplications() else {
            NSApp.terminate(nil)
            exit(0)
        }
        ProcessInfo.processInfo.automaticTerminationSupportEnabled = true
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        windowCloseObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let closedID = (note.object as? NSWindow).map(ObjectIdentifier.init)
            MainActor.assumeIsolated {
                guard self != nil, let closedID,
                      let closedWindow = NSApp.windows.first(where: { ObjectIdentifier($0) == closedID }),
                      Self.isPrimaryAppWindow(closedWindow) else { return }
                DispatchQueue.main.async {
                    let hasRemainingPrimaryWindow = NSApp.windows.contains { win in
                        ObjectIdentifier(win) != closedID && Self.isPrimaryAppWindow(win) && (win.isVisible || win.isMiniaturized)
                    }
                    if !hasRemainingPrimaryWindow {
                        NSApp.terminate(nil)
                    }
                }
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let windowCloseObserver {
            NotificationCenter.default.removeObserver(windowCloseObserver)
            self.windowCloseObserver = nil
        }
        controller?.terminateAllBackgroundWork()
    }

    private static func isRunningFromApplications() -> Bool {
        let path = Bundle.main.bundleURL.standardizedFileURL.path
        let userApps = NSHomeDirectory() + "/Applications/"
        return path.hasPrefix("/Applications/") || path.hasPrefix(userApps)
    }

    private static func isPrimaryAppWindow(_ window: NSWindow) -> Bool {
        let className = String(describing: type(of: window))
        return window.level == .normal
            && window.styleMask.contains(.closable)
            && !className.contains("MenuBarExtra")
            && !className.contains("StatusBar")
    }
}

@main
struct SmartIOTApp: App {
    @NSApplicationDelegateAdaptor(SmartIOTAppDelegate.self) private var appDelegate
    @State private var controller = BulbController()

    var body: some Scene {
        WindowGroup("Smart IOT") {
            ContentView(controller: controller)
                .onAppear {
                    appDelegate.controller = controller
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)

        MenuBarExtra {
            MenuBarPopoverView(controller: controller)
        } label: {
            Image(nsImage: Self.invertedBulbIcon(filled: controller.isPoweredOn))
        }
        .menuBarExtraStyle(.window)
    }

    private static func invertedBulbIcon(filled: Bool) -> NSImage {
        let symbolName = filled ? "lightbulb.fill" : "lightbulb"
        let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        guard let base = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Smart IOT")?
            .withSymbolConfiguration(config)
        else {
            return NSImage()
        }

        let size = base.size
        let rotated = NSImage(size: size, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.translateBy(x: rect.width / 2, y: rect.height / 2)
            ctx.rotate(by: .pi)
            ctx.translateBy(x: -rect.width / 2, y: -rect.height / 2)
            base.draw(in: rect)
            return true
        }
        rotated.isTemplate = true
        return rotated
    }
}

private struct MenuBarPopoverView: View {
    @Bindable var controller: BulbController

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

            VStack(spacing: 12) {
                BinauralGlassPanel(cornerRadius: 18, padding: 12, accentGlow: controller.swiftAccentColor) {
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(controller.isPoweredOn ? controller.swiftAccentColor.opacity(0.32) : Color.white.opacity(0.08))
                                .frame(width: 34, height: 34)
                            Image(systemName: controller.isPoweredOn ? "lightbulb.fill" : "lightbulb.slash")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(controller.deviceName)
                                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text(controller.isConnectedLAN ? "LAN · \(controller.localIP)" : "Offline")
                                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(controller.isConnectedLAN ? .green : .orange)
                        }

                        Spacer()

                        Button {
                            controller.togglePower()
                        } label: {
                            Image(systemName: "power")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                                .background(
                                    Circle().fill(controller.isPoweredOn ? controller.swiftAccentColor.opacity(0.65) : Color.white.opacity(0.10))
                                )
                                .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                BinauralGlassPanel(cornerRadius: 18, padding: 12, accentGlow: controller.swiftAccentColor) {
                    VStack(spacing: 10) {
                        BinauralSlider(
                            title: "BRILHO",
                            valueText: "\(Int(round(controller.brightness)))%",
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

                        autoHueOrModeRow
                    }
                }

                BinauralGlassPanel(cornerRadius: 18, padding: 12, accentGlow: .clear) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("PERFIS SALVOS")
                                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.65))
                            Spacer()
                            if !controller.savedProfiles.isEmpty {
                                Button("Limpar") {
                                    controller.clearProfiles()
                                }
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.65))
                                .buttonStyle(.plain)
                            }
                        }

                        if controller.savedProfiles.isEmpty {
                            Text("Nenhum perfil salvo")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.white.opacity(0.5))
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 8)
                        } else {
                            ScrollView {
                                VStack(spacing: 6) {
                                    ForEach(controller.savedProfiles) { profile in
                                        let swatch = profile.modeRaw == BulbMode.white.rawValue
                                            ? Color.white
                                            : Color(hue: profile.hue / 360.0, saturation: profile.saturation, brightness: 1.0)
                                        Button {
                                            controller.applyProfile(profile)
                                        } label: {
                                            HStack(spacing: 8) {
                                                Circle()
                                                    .fill(swatch)
                                                    .frame(width: 12, height: 12)
                                                    .overlay(Circle().stroke(.white.opacity(0.5), lineWidth: 0.8))
                                                Text(profile.name)
                                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                                    .foregroundStyle(.white)
                                                    .lineLimit(1)
                                                Spacer()
                                                Image(systemName: "play.fill")
                                                    .font(.system(size: 9))
                                                    .foregroundStyle(.white.opacity(0.6))
                                            }
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 7)
                                            .background(Color.white.opacity(0.08))
                                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .frame(maxHeight: 150)
                        }
                    }
                }

                HStack(spacing: 8) {
                    Button {
                        NSApp.activate(ignoringOtherApps: true)
                    } label: {
                        Label("Abrir App", systemImage: "macwindow")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.92))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.10))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        NSApplication.shared.terminate(nil)
                    } label: {
                        Label("Sair", systemImage: "xmark.circle")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.78))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.08))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
        }
        .frame(width: 300)
    }

    @ViewBuilder
    private var autoHueOrModeRow: some View {
        if controller.mode == .colour {
            AutoHueToggleButton(
                isActive: controller.isAutoHueActive,
                currentHue: controller.normalizedHueInt,
                nextHue: controller.nextAutoHueInt,
                secondsRemaining: controller.autoHueSecondsRemaining,
                intervalSeconds: BulbController.autoHueIntervalSeconds,
                progress: controller.autoHueProgress,
                accentColor: controller.swiftAccentColor,
                compact: true,
                action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                        controller.toggleAutoHue()
                    }
                }
            )
        } else {
            let kelvin = Int(round(2700 + (controller.kelvinPct / 100.0) * 3800))
            let iconName = controller.mode == .white ? "sun.max.fill" : "sparkles"
            let label = controller.mode == .white ? "Modo Branco · \(kelvin)K" : "Modo Cenas"
            HStack(spacing: 6) {
                Image(systemName: iconName)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.78))
                Text(label)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.06))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}
