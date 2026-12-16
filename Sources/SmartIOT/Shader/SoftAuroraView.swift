import AppKit
import MetalKit
import SwiftUI

struct SoftAuroraUniforms {
    var uTime: Float
    var uSpeed: Float
    var uScale: Float
    var uBrightness: Float
    var uColor1: SIMD3<Float>
    var uNoiseFreq: Float
    var uColor2: SIMD3<Float>
    var uNoiseAmp: Float
    var uResolution: SIMD2<Float>
    var uMouse: SIMD2<Float>
    var uBandHeight: Float
    var uBandSpread: Float
    var uOctaveDecay: Float
    var uLayerOffset: Float
    var uColorSpeed: Float
    var uMouseInfluence: Float
    var uEnableMouse: Float
    var uPowerMix: Float
    var uShaderMode: Int32
}

struct SoftAuroraView: NSViewRepresentable {
    var primaryColor: SIMD3<Float>
    var secondaryColor: SIMD3<Float>
    var brightness: Float
    var isPoweredOn: Bool
    var shader: BinauralShader
    var speed: Float = 0.65

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> MTKView {
        let mtkView = InteractiveMTKView()
        mtkView.device = MTLCreateSystemDefaultDevice()
        mtkView.colorPixelFormat = .bgra8Unorm
        mtkView.framebufferOnly = true
        mtkView.isPaused = false
        mtkView.enableSetNeedsDisplay = false
        mtkView.preferredFramesPerSecond = 60
        mtkView.layer?.isOpaque = true
        mtkView.clearColor = MTLClearColor(red: 0.025, green: 0.018, blue: 0.04, alpha: 1.0)
        mtkView.delegate = context.coordinator
        mtkView.onMouseMove = { point in
            context.coordinator.targetMouse = point
        }
        context.coordinator.setupMetal(device: mtkView.device)
        context.coordinator.attachPowerObservers(to: mtkView)
        return mtkView
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.ensurePipeline(for: shader)
        context.coordinator.updatePowerState()
    }

    static func dismantleNSView(_ nsView: MTKView, coordinator: Coordinator) {
        nsView.isPaused = true
        coordinator.detachPowerObservers()
    }

    final class InteractiveMTKView: MTKView {
        var onMouseMove: ((SIMD2<Float>) -> Void)?
        private var trackingArea: NSTrackingArea?

        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            if let existing = trackingArea {
                removeTrackingArea(existing)
            }
            let area = NSTrackingArea(
                rect: bounds,
                options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect],
                owner: self,
                userInfo: nil
            )
            addTrackingArea(area)
            trackingArea = area
        }

        override func mouseMoved(with event: NSEvent) {
            let loc = convert(event.locationInWindow, from: nil)
            let nx = Float(max(0, min(1, loc.x / max(bounds.width, 1))))
            let ny = Float(max(0, min(1, loc.y / max(bounds.height, 1))))
            onMouseMove?(SIMD2<Float>(nx, ny))
        }
    }

    final class Coordinator: NSObject, MTKViewDelegate, @unchecked Sendable {
        var parent: SoftAuroraView
        private var device: MTLDevice?
        private var commandQueue: MTLCommandQueue?
        private var commonSource = ""
        private var moduleLibraries: [String: MTLLibrary] = [:]
        private var pipelineCache: [String: MTLRenderPipelineState] = [:]
        private var activePipeline: MTLRenderPipelineState?
        private var previousPipeline: MTLRenderPipelineState?
        private var activeShaderID: String?
        private var transitionStartTime: CFTimeInterval = 0
        private let transitionDuration: CFTimeInterval = 2.5
        private let startTime = CACurrentMediaTime()

        private var currentColor1 = SIMD3<Float>(0.45, 0.25, 0.95)
        private var currentColor2 = SIMD3<Float>(0.10, 0.85, 0.78)
        private var currentBrightness: Float = 1.0
        private var currentPowerMix: Float = 1.0
        private var currentMouse = SIMD2<Float>(0.5, 0.5)
        var targetMouse = SIMD2<Float>(0.5, 0.5)
        @MainActor private weak var mtkView: MTKView?
        private nonisolated(unsafe) var observers: [NSObjectProtocol] = []

        init(_ parent: SoftAuroraView) {
            self.parent = parent
            self.currentColor1 = parent.primaryColor
            self.currentColor2 = parent.secondaryColor
            self.currentBrightness = parent.brightness
            self.currentPowerMix = parent.isPoweredOn ? 1.0 : 0.0
        }

        deinit {
            let nc = NotificationCenter.default
            for obs in observers {
                nc.removeObserver(obs)
            }
        }

        @MainActor
        func attachPowerObservers(to view: MTKView) {
            self.mtkView = view
            detachPowerObservers()

            let nc = NotificationCenter.default
            let names: [Notification.Name] = [
                NSWindow.didChangeOcclusionStateNotification,
                NSWindow.didMiniaturizeNotification,
                NSWindow.didDeminiaturizeNotification,
                NSApplication.didHideNotification,
                NSApplication.didUnhideNotification,
                NSApplication.didBecomeActiveNotification,
                NSApplication.didResignActiveNotification
            ]
            observers = names.map { name in
                nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.updatePowerState()
                    }
                }
            }
            Task { @MainActor [weak self] in
                self?.updatePowerState()
            }
        }

        @MainActor
        func detachPowerObservers() {
            let nc = NotificationCenter.default
            for obs in observers {
                nc.removeObserver(obs)
            }
            observers.removeAll()
        }

        @MainActor
        func updatePowerState() {
            guard let view = mtkView else { return }
            let window = view.window
            let isWindowVisible = (window?.occlusionState.contains(.visible) ?? false) && !(window?.isMiniaturized ?? false)
            if NSApp.isHidden || !isWindowVisible {
                view.isPaused = true
            } else {
                view.isPaused = false
                view.preferredFramesPerSecond = NSApp.isActive ? 60 : 15
            }
        }

        func setupMetal(device: MTLDevice?) {
            guard let device else { return }
            self.device = device
            self.commandQueue = device.makeCommandQueue()

            if let commonURL = Bundle.module.url(forResource: "Common", withExtension: "metal"),
               let src = try? String(contentsOf: commonURL, encoding: .utf8) {
                commonSource = src
            }
            ensurePipeline(for: parent.shader)
        }

        func ensurePipeline(for shader: BinauralShader) {
            if activeShaderID == shader.id, activePipeline != nil {
                return
            }
            if let cached = pipelineCache[shader.id] {
                activatePipeline(cached, for: shader.id)
                return
            }
            guard let device, !commonSource.isEmpty else { return }

            let library: MTLLibrary
            if let existingLib = moduleLibraries[shader.module] {
                library = existingLib
            } else {
                guard let modURL = Bundle.module.url(forResource: shader.module, withExtension: "metal"),
                      let modSrc = try? String(contentsOf: modURL, encoding: .utf8)
                else { return }
                do {
                    library = try device.makeLibrary(source: commonSource + "\n" + modSrc, options: nil)
                    moduleLibraries[shader.module] = library
                } catch {
                    NSLog("Metal module compile error (\(shader.module)): \(error)")
                    return
                }
            }

            let desc = MTLRenderPipelineDescriptor()
            desc.vertexFunction = library.makeFunction(name: "binauralVertex")
            desc.fragmentFunction = library.makeFunction(name: shader.functionName)
            desc.colorAttachments[0].pixelFormat = .bgra8Unorm
            desc.colorAttachments[0].isBlendingEnabled = true
            desc.colorAttachments[0].rgbBlendOperation = .add
            desc.colorAttachments[0].alphaBlendOperation = .add
            desc.colorAttachments[0].sourceRGBBlendFactor = .blendAlpha
            desc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusBlendAlpha
            desc.colorAttachments[0].sourceAlphaBlendFactor = .one
            desc.colorAttachments[0].destinationAlphaBlendFactor = .zero
            do {
                let pso = try device.makeRenderPipelineState(descriptor: desc)
                pipelineCache[shader.id] = pso
                activatePipeline(pso, for: shader.id)
            } catch {
                NSLog("Metal PSO error (\(shader.functionName)): \(error)")
            }
        }

        private func activatePipeline(_ pso: MTLRenderPipelineState, for shaderID: String) {
            if let current = activePipeline, activeShaderID != shaderID {
                previousPipeline = current
                transitionStartTime = CACurrentMediaTime()
            }
            activePipeline = pso
            activeShaderID = shaderID
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let activePipeline,
                  let commandQueue,
                  let drawable = view.currentDrawable,
                  let passDescriptor = view.currentRenderPassDescriptor,
                  let commandBuffer = commandQueue.makeCommandBuffer(),
                  let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: passDescriptor)
            else { return }

            let lerpRate: Float = 0.08
            currentColor1 = mix(currentColor1, parent.primaryColor, t: lerpRate)
            currentColor2 = mix(currentColor2, parent.secondaryColor, t: lerpRate)
            currentBrightness += (parent.brightness - currentBrightness) * lerpRate
            let targetPower: Float = parent.isPoweredOn ? 1.0 : 0.0
            currentPowerMix += (targetPower - currentPowerMix) * lerpRate
            currentMouse = mix(currentMouse, targetMouse, t: 0.06)

            let elapsed = Float(CACurrentMediaTime() - startTime)
            var uniforms = SoftAuroraUniforms(
                uTime: elapsed,
                uSpeed: parent.speed,
                uScale: 1.35,
                uBrightness: max(0.55, currentBrightness * 1.75),
                uColor1: currentColor1,
                uNoiseFreq: 1.45,
                uColor2: currentColor2,
                uNoiseAmp: 0.78,
                uResolution: SIMD2<Float>(Float(view.drawableSize.width), Float(view.drawableSize.height)),
                uMouse: currentMouse,
                uBandHeight: 0.50,
                uBandSpread: 1.05,
                uOctaveDecay: 0.48,
                uLayerOffset: 0.65,
                uColorSpeed: 0.75,
                uMouseInfluence: 0.16,
                uEnableMouse: 1.0,
                uPowerMix: currentPowerMix,
                uShaderMode: 0
            )

            let now = CACurrentMediaTime()
            if let prev = previousPipeline {
                let rawT = Float(max(0.0, min(1.0, (now - transitionStartTime) / transitionDuration)))
                let smoothT = rawT * rawT * (3.0 - 2.0 * rawT)
                if rawT >= 1.0 {
                    previousPipeline = nil
                    encoder.setRenderPipelineState(activePipeline)
                    encoder.setBlendColor(red: 0, green: 0, blue: 0, alpha: 1.0)
                    encoder.setFragmentBytes(&uniforms, length: MemoryLayout<SoftAuroraUniforms>.stride, index: 0)
                    encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
                } else {
                    encoder.setRenderPipelineState(prev)
                    encoder.setBlendColor(red: 0, green: 0, blue: 0, alpha: 1.0)
                    encoder.setFragmentBytes(&uniforms, length: MemoryLayout<SoftAuroraUniforms>.stride, index: 0)
                    encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)

                    encoder.setRenderPipelineState(activePipeline)
                    encoder.setBlendColor(red: 0, green: 0, blue: 0, alpha: smoothT)
                    encoder.setFragmentBytes(&uniforms, length: MemoryLayout<SoftAuroraUniforms>.stride, index: 0)
                    encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
                }
            } else {
                encoder.setRenderPipelineState(activePipeline)
                encoder.setBlendColor(red: 0, green: 0, blue: 0, alpha: 1.0)
                encoder.setFragmentBytes(&uniforms, length: MemoryLayout<SoftAuroraUniforms>.stride, index: 0)
                encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
            }
            encoder.endEncoding()

            commandBuffer.present(drawable)
            commandBuffer.commit()
        }

        private func mix(_ a: SIMD3<Float>, _ b: SIMD3<Float>, t: Float) -> SIMD3<Float> {
            a + (b - a) * t
        }

        private func mix(_ a: SIMD2<Float>, _ b: SIMD2<Float>, t: Float) -> SIMD2<Float> {
            a + (b - a) * t
        }
    }
}
