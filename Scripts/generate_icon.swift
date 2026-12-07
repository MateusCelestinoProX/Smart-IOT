#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

func renderIcon(size: Int, outputURL: URL) throws {
    let s = CGFloat(size)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        throw NSError(domain: "IconGen", code: 1)
    }

    NSGraphicsContext.saveGraphicsState()
    guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else {
        throw NSError(domain: "IconGen", code: 2)
    }
    NSGraphicsContext.current = nsCtx
    let ctx = nsCtx.cgContext
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let inset = s * 0.09765625 // standard macOS 100/1024 margin
    let cardRect = CGRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    let cornerRadius = cardRect.width * 0.225
    let squircle = NSBezierPath(roundedRect: cardRect, xRadius: cornerRadius, yRadius: cornerRadius)

    // Drop shadow behind squircle
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.018),
        blur: s * 0.036,
        color: NSColor(red: 0, green: 0, blue: 0, alpha: 0.55).cgColor
    )
    NSColor(red: 0.035, green: 0.024, blue: 0.065, alpha: 1.0).setFill()
    squircle.fill()
    ctx.restoreGState()

    // Clip to squircle for internal layers
    ctx.saveGState()
    squircle.addClip()

    // Base deep obsidian gradient
    let cs = CGColorSpaceCreateDeviceRGB()
    if let baseGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            NSColor(red: 0.03, green: 0.02, blue: 0.06, alpha: 1).cgColor,
            NSColor(red: 0.07, green: 0.04, blue: 0.14, alpha: 1).cgColor,
            NSColor(red: 0.02, green: 0.03, blue: 0.07, alpha: 1).cgColor,
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    ) {
        ctx.drawLinearGradient(
            baseGrad,
            start: CGPoint(x: cardRect.minX, y: cardRect.maxY),
            end: CGPoint(x: cardRect.maxX, y: cardRect.minY),
            options: []
        )
    }

    // Soft Aurora radial glows (Violet, Cyan, Magenta)
    let glows: [(CGPoint, CGFloat, NSColor)] = [
        (CGPoint(x: cardRect.minX + cardRect.width * 0.28, y: cardRect.minY + cardRect.height * 0.70), cardRect.width * 0.68, NSColor(red: 0.48, green: 0.22, blue: 0.98, alpha: 0.62)),
        (CGPoint(x: cardRect.minX + cardRect.width * 0.74, y: cardRect.minY + cardRect.height * 0.30), cardRect.width * 0.65, NSColor(red: 0.08, green: 0.88, blue: 0.80, alpha: 0.55)),
        (CGPoint(x: cardRect.minX + cardRect.width * 0.52, y: cardRect.minY + cardRect.height * 0.50), cardRect.width * 0.48, NSColor(red: 0.96, green: 0.20, blue: 0.62, alpha: 0.32)),
    ]
    for (center, radius, color) in glows {
        if let g = CGGradient(
            colorsSpace: cs,
            colors: [color.cgColor, color.withAlphaComponent(0.0).cgColor] as CFArray,
            locations: [0.0, 1.0]
        ) {
            ctx.drawRadialGradient(g, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
        }
    }

    // Precision architectural construction grid (subtle)
    let cx = s * 0.5
    let cy = s * 0.5
    ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.07).cgColor)
    ctx.setLineWidth(max(1.0, s * 0.002))
    for rMult in [0.18, 0.28, 0.36] as [CGFloat] {
        let r = cardRect.width * rMult
        ctx.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
    }
    ctx.move(to: CGPoint(x: cardRect.minX + cardRect.width * 0.14, y: cy))
    ctx.addLine(to: CGPoint(x: cardRect.maxX - cardRect.width * 0.14, y: cy))
    ctx.move(to: CGPoint(x: cx, y: cardRect.minY + cardRect.height * 0.14))
    ctx.addLine(to: CGPoint(x: cx, y: cardRect.maxY - cardRect.height * 0.14))
    ctx.strokePath()

    // Glassmorphism inner lens disc
    let lensR = cardRect.width * 0.31
    let lensRect = CGRect(x: cx - lensR, y: cy - lensR, width: lensR * 2, height: lensR * 2)
    let lensPath = NSBezierPath(ovalIn: lensRect)
    ctx.saveGState()
    lensPath.addClip()
    if let glassGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            NSColor.white.withAlphaComponent(0.20).cgColor,
            NSColor.white.withAlphaComponent(0.06).cgColor,
            NSColor.black.withAlphaComponent(0.18).cgColor,
        ] as CFArray,
        locations: [0.0, 0.45, 1.0]
    ) {
        ctx.drawLinearGradient(
            glassGrad,
            start: CGPoint(x: lensRect.minX, y: lensRect.maxY),
            end: CGPoint(x: lensRect.maxX, y: lensRect.minY),
            options: []
        )
    }
    ctx.restoreGState()

    // Lens specular ring
    ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.38).cgColor)
    ctx.setLineWidth(max(1.2, s * 0.0038))
    ctx.strokeEllipse(in: lensRect)

    // Geometric Smart Bulb + IoT Signal Arcs Logotype
    let bulbCY = cy - cardRect.height * 0.015
    let orbR = cardRect.width * 0.125

    // Glowing core aura
    if let coreAura = CGGradient(
        colorsSpace: cs,
        colors: [
            NSColor.white.withAlphaComponent(0.95).cgColor,
            NSColor(red: 0.40, green: 0.94, blue: 0.92, alpha: 0.45).cgColor,
            NSColor.clear.cgColor,
        ] as CFArray,
        locations: [0.0, 0.4, 1.0]
    ) {
        ctx.drawRadialGradient(
            coreAura,
            startCenter: CGPoint(x: cx, y: bulbCY + orbR * 0.15),
            startRadius: 0,
            endCenter: CGPoint(x: cx, y: bulbCY + orbR * 0.15),
            endRadius: orbR * 2.1,
            options: []
        )
    }

    // Crisp bulb silhouette (geometric arc + tapered neck)
    let neckW = orbR * 0.62
    let neckBottomY = bulbCY - orbR * 1.18
    let bulbPath = CGMutablePath()
    bulbPath.addArc(
        center: CGPoint(x: cx, y: bulbCY + orbR * 0.15),
        radius: orbR,
        startAngle: -.pi * 0.22,
        endAngle: .pi * 1.22,
        clockwise: false
    )
    bulbPath.addLine(to: CGPoint(x: cx - neckW * 0.5, y: neckBottomY))
    bulbPath.addLine(to: CGPoint(x: cx + neckW * 0.5, y: neckBottomY))
    bulbPath.closeSubpath()

    ctx.saveGState()
    ctx.addPath(bulbPath)
    ctx.clip()
    if let bulbGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            NSColor.white.cgColor,
            NSColor(red: 0.72, green: 0.96, blue: 1.0, alpha: 0.95).cgColor,
        ] as CFArray,
        locations: [0.0, 1.0]
    ) {
        ctx.drawLinearGradient(
            bulbGrad,
            start: CGPoint(x: cx, y: bulbCY + orbR * 1.2),
            end: CGPoint(x: cx, y: neckBottomY),
            options: []
        )
    }
    ctx.restoreGState()

    // Base cap bars (2 precision horizontal pills)
    let barW = neckW * 0.78
    let barH = max(2.0, cardRect.width * 0.018)
    let barGap = max(2.0, cardRect.width * 0.016)
    NSColor.white.withAlphaComponent(0.88).setFill()
    for i in 0..<2 {
        let by = neckBottomY - barGap * CGFloat(i + 1) - barH * CGFloat(i + 1)
        let barRect = CGRect(x: cx - barW * 0.5, y: by, width: barW, height: barH)
        NSBezierPath(roundedRect: barRect, xRadius: barH * 0.5, yRadius: barH * 0.5).fill()
    }

    // Concentric IoT Wi-Fi / Wave arcs above the bulb
    ctx.setLineCap(.round)
    for (idx, arcR) in [orbR * 1.55, orbR * 1.98].enumerated() {
        let alpha: CGFloat = idx == 0 ? 0.85 : 0.52
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(alpha).cgColor)
        ctx.setLineWidth(max(1.5, cardRect.width * 0.018))
        let arcPath = CGMutablePath()
        arcPath.addArc(
            center: CGPoint(x: cx, y: bulbCY + orbR * 0.15),
            radius: arcR,
            startAngle: .pi * 0.28,
            endAngle: .pi * 0.72,
            clockwise: false
        )
        ctx.addPath(arcPath)
        ctx.strokePath()
    }

    // Squircle specular rim highlight
    ctx.restoreGState()
    ctx.saveGState()
    if let rimGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            NSColor.white.withAlphaComponent(0.55).cgColor,
            NSColor.white.withAlphaComponent(0.14).cgColor,
            NSColor.white.withAlphaComponent(0.05).cgColor,
        ] as CFArray,
        locations: [0.0, 0.5, 1.0]
    ) {
        let strokeW = max(1.5, s * 0.0045)
        let rimPath = NSBezierPath(
            roundedRect: cardRect.insetBy(dx: strokeW * 0.5, dy: strokeW * 0.5),
            xRadius: cornerRadius - strokeW * 0.5,
            yRadius: cornerRadius - strokeW * 0.5
        )
        rimPath.lineWidth = strokeW
        ctx.addPath(rimPath.cgPath)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        ctx.drawLinearGradient(
            rimGrad,
            start: CGPoint(x: cardRect.minX, y: cardRect.maxY),
            end: CGPoint(x: cardRect.maxX, y: cardRect.minY),
            options: []
        )
    }
    ctx.restoreGState()

    NSGraphicsContext.restoreGraphicsState()

    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "IconGen", code: 3)
    }
    try pngData.write(to: outputURL)
}

extension NSBezierPath {
    var cgPath: CGPath {
        let path = CGMutablePath()
        var points = [CGPoint](repeating: .zero, count: 3)
        for i in 0..<elementCount {
            let type = element(at: i, associatedPoints: &points)
            switch type {
            case .moveTo: path.move(to: points[0])
            case .lineTo: path.addLine(to: points[0])
            case .curveTo: path.addCurve(to: points[2], control1: points[0], control2: points[1])
            case .cubicCurveTo: path.addCurve(to: points[2], control1: points[0], control2: points[1])
            case .quadraticCurveTo: path.addQuadCurve(to: points[1], control: points[0])
            case .closePath: path.closeSubpath()
            @unknown default: break
            }
        }
        return path
    }
}

let outDir = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for (name, px) in specs {
    try renderIcon(size: px, outputURL: outDir.appendingPathComponent(name))
}
print("Generated \(specs.count) icon sizes in \(outDir.path)")
