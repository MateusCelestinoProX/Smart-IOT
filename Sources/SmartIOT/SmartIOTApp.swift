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

        MenuBarExtra("Smart IOT", systemImage: controller.isPoweredOn ? "lightbulb.fill" : "lightbulb") {
            Button(controller.isPoweredOn ? "Desligar \(controller.deviceName)" : "Ligar \(controller.deviceName)") {
                controller.togglePower()
            }
            Divider()
            ForEach(controller.presets.prefix(4)) { preset in
                Button(preset.name) {
                    controller.applyPreset(preset)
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
        }
    }
}
