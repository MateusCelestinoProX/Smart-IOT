import AppKit
import SwiftUI

@main
struct SmartIOTApp: App {
    @State private var controller = BulbController()

    var body: some Scene {
        WindowGroup("Smart IOT") {
            ContentView(controller: controller)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)

        MenuBarExtra {
            Button(controller.isPoweredOn ? "Desligar \(controller.deviceName)" : "Ligar \(controller.deviceName)") {
                controller.togglePower()
            }
            Divider()
            if controller.savedProfiles.isEmpty {
                Text("Nenhum perfil salvo")
            } else {
                ForEach(controller.savedProfiles) { profile in
                    Button(profile.name) {
                        controller.applyProfile(profile)
                    }
                }
                Divider()
                Button("Limpar perfis") {
                    controller.clearProfiles()
                }
            }
            Divider()
            Button("Configurar LAN...") {
                controller.showLANSettings = true
                NSApp.activate(ignoringOtherApps: true)
            }
            Button("Sair") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            Image(nsImage: Self.invertedBulbIcon(filled: controller.isPoweredOn))
        }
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
