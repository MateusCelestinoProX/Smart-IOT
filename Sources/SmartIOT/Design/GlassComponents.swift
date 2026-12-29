import AppKit
import SwiftUI

struct VisualEffectBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blendingMode: NSVisualEffectView.BlendingMode = .withinWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.wantsLayer = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
    }
}

struct BinauralGlassPanel<Content: View>: View {
    var cornerRadius: CGFloat = 22
    var padding: CGFloat = 18
    var accentGlow: Color = .clear
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background {
                ZStack {
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .opacity(0.32)
                    Color(red: 16 / 255, green: 6 / 255, blue: 14 / 255).opacity(0.34)
                    if accentGlow != .clear {
                        LinearGradient(
                            colors: [accentGlow.opacity(0.16), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.22),
                                Color.white.opacity(0.08),
                                Color.white.opacity(0.03)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: .black.opacity(0.28), radius: 18, x: 0, y: 8)
    }
}

struct BinauralPillBadge: View {
    let text: String
    var dotColor: Color = .green

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
                .shadow(color: dotColor.opacity(0.8), radius: 4)
            Text(text)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.10))
        .overlay(
            Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
        )
        .clipShape(Capsule())
    }
}

struct BinauralSlider: View {
    let title: String
    let valueText: String
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...100
    var gradient: LinearGradient
    var onEditingChanged: (Bool) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text(valueText)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.95))
            }

            GeometryReader { geo in
                let width = max(geo.size.width, 1)
                let norm = CGFloat((value - range.lowerBound) / max(range.upperBound - range.lowerBound, 0.001))
                let knobX = min(max(norm * width, 11), width - 11)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(gradient)
                        .frame(height: 12)
                        .overlay(
                            Capsule().strokeBorder(Color.white.opacity(0.20), lineWidth: 1)
                        )

                    Circle()
                        .fill(.white)
                        .frame(width: 20, height: 20)
                        .shadow(color: .black.opacity(0.35), radius: 4, x: 0, y: 2)
                        .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))
                        .position(x: knobX, y: 10)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            let pct = min(max(drag.location.x / width, 0), 1)
                            value = range.lowerBound + Double(pct) * (range.upperBound - range.lowerBound)
                            onEditingChanged(true)
                        }
                        .onEnded { _ in
                            onEditingChanged(false)
                        }
                )
            }
            .frame(height: 22)
        }
    }
}

struct HSVColorWheel: View {
    @Binding var hue: Double       // 0...360
    @Binding var saturation: Double // 0...1
    var onDrag: (() -> Void)? = nil
    var onCommit: () -> Void

    private var colorLabel: String {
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

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let radius = size / 2
            let ringWidth = size * 0.225
            let innerSize = max(size - ringWidth * 2, 1)
            let trackRadius = radius - ringWidth / 2
            let knobSize = max(ringWidth * 0.70, 26)
            // 0° at 3 o'clock, increasing counter-clockwise (matching Android Smart Life wheel)
            let angle = hue * .pi / 180.0
            let knobX = radius + cos(angle) * trackRadius
            let knobY = radius - sin(angle) * trackRadius
            let activeColor = Color(hue: hue / 360.0, saturation: saturation, brightness: 1)

            ZStack {
                Circle()
                    .strokeBorder(
                        AngularGradient(
                            gradient: Gradient(colors: [
                                Color(hue: 0.0, saturation: 1, brightness: 1),
                                Color(hue: 5 / 6, saturation: 1, brightness: 1),
                                Color(hue: 4 / 6, saturation: 1, brightness: 1),
                                Color(hue: 3 / 6, saturation: 1, brightness: 1),
                                Color(hue: 2 / 6, saturation: 1, brightness: 1),
                                Color(hue: 1 / 6, saturation: 1, brightness: 1),
                                Color(hue: 0.0, saturation: 1, brightness: 1)
                            ]),
                            center: .center
                        ),
                        lineWidth: ringWidth
                    )
                    .overlay(
                        Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                    )
                    .shadow(color: activeColor.opacity(0.42), radius: 18)

                Circle()
                    .fill(Color(red: 12 / 255, green: 12 / 255, blue: 15 / 255).opacity(0.92))
                    .frame(width: innerSize, height: innerSize)
                    .overlay(
                        Circle().strokeBorder(Color.black.opacity(0.65), lineWidth: 2)
                    )
                    .overlay(
                        Circle()
                            .inset(by: 5)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    )
                    .overlay {
                        VStack(spacing: 3) {
                            Text(colorLabel)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Hue: \(Int(round(hue)))°")
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.66))
                        }
                    }

                Circle()
                    .fill(activeColor)
                    .frame(width: knobSize, height: knobSize)
                    .overlay(Circle().stroke(.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.5), radius: 5)
                    .position(x: knobX, y: knobY)
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let dx = drag.location.x - radius
                        let dy = drag.location.y - radius
                        guard hypot(dx, dy) > 4 else { return }
                        let rawAngle = atan2(-dy, dx) * 180.0 / .pi
                        hue = rawAngle < 0 ? rawAngle + 360.0 : rawAngle
                        onDrag?()
                    }
                    .onEnded { _ in
                        onCommit()
                    }
            )
        }
    }
}

struct WhiteTemperatureArc: View {
    @Binding var kelvinPct: Double // 0 (2700K warm) ... 100 (6500K cool)
    var onDrag: (() -> Void)? = nil
    var onCommit: () -> Void

    private var kelvinValue: Int {
        Int(round(2700 + (kelvinPct / 100.0) * 3800))
    }

    private var activeColor: Color {
        let t = min(max(kelvinPct / 100.0, 0), 1)
        if t <= 0.55 {
            let p = t / 0.55
            return Color(
                red: 1.0,
                green: 0.78 + (1.0 - 0.78) * p,
                blue: 0.36 + (1.0 - 0.36) * p
            )
        } else {
            let p = (t - 0.55) / 0.45
            return Color(
                red: 1.0 - (1.0 - 0.83) * p,
                green: 1.0 - (1.0 - 0.93) * p,
                blue: 1.0
            )
        }
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let radius = size / 2
            let ringWidth = size * 0.225
            let innerSize = max(size - ringWidth * 2, 1)
            let trackRadius = radius - ringWidth / 2
            let knobSize = max(ringWidth * 0.70, 26)
            // 135° (bottom-left, 0%) -> 270° (top, 50%) -> 405°/45° (bottom-right, 100%)
            let angleRad = (135.0 + (min(max(kelvinPct, 0), 100) / 100.0) * 270.0) * .pi / 180.0
            let knobX = radius + cos(angleRad) * trackRadius
            let knobY = radius + sin(angleRad) * trackRadius

            ZStack {
                Circle()
                    .trim(from: 0, to: 0.75)
                    .rotation(.degrees(135))
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(stops: [
                                .init(color: Color(red: 1.0, green: 0.78, blue: 0.36), location: 0.0),
                                .init(color: Color(red: 1.0, green: 0.95, blue: 0.84), location: 0.35),
                                .init(color: .white, location: 0.55),
                                .init(color: Color(red: 0.83, green: 0.93, blue: 1.0), location: 1.0)
                            ]),
                            center: .center,
                            startAngle: .degrees(135),
                            endAngle: .degrees(405)
                        ),
                        style: StrokeStyle(lineWidth: ringWidth, lineCap: .round)
                    )
                    .frame(width: max(size - ringWidth, 1), height: max(size - ringWidth, 1))
                    .shadow(color: activeColor.opacity(0.32), radius: 18)

                Circle()
                    .fill(Color(red: 12 / 255, green: 12 / 255, blue: 15 / 255).opacity(0.92))
                    .frame(width: innerSize, height: innerSize)
                    .overlay(
                        Circle().strokeBorder(Color.black.opacity(0.65), lineWidth: 2)
                    )
                    .overlay(
                        Circle()
                            .inset(by: 5)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    )
                    .overlay {
                        VStack(spacing: 3) {
                            Text("\(Int(round(kelvinPct)))%")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Temperatura da cor")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.66))
                            Text("\(kelvinValue)K")
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.48))
                        }
                    }

                Circle()
                    .fill(activeColor)
                    .frame(width: knobSize, height: knobSize)
                    .overlay(Circle().stroke(.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.5), radius: 5)
                    .position(x: knobX, y: knobY)
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let dx = drag.location.x - radius
                        let dy = drag.location.y - radius
                        guard hypot(dx, dy) > 4 else { return }
                        var deg = atan2(dy, dx) * 180.0 / .pi
                        if deg < 0 { deg += 360.0 }
                        var rel = deg - 135.0
                        if rel < 0 { rel += 360.0 }

                        if rel <= 270.0 {
                            kelvinPct = (rel / 270.0) * 100.0
                        } else {
                            kelvinPct = rel < 315.0 ? 100.0 : 0.0
                        }
                        onDrag?()
                    }
                    .onEnded { _ in
                        onCommit()
                    }
            )
        }
    }
}

struct KeyboardFocusRingModifier: ViewModifier {
    var isFocused: Bool
    var isEditing: Bool = false
    var accentColor: Color = .white
    var cornerRadius: CGFloat = 14
    var isCircle: Bool = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if isFocused || isEditing {
                    let ringColor = isEditing ? accentColor : Color.white.opacity(0.90)
                    let width: CGFloat = isEditing ? 2.6 : (isCircle ? 2.2 : 2.0)
                    if isCircle {
                        Circle()
                            .strokeBorder(ringColor, lineWidth: width)
                            .padding(-3)
                    } else {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(ringColor, lineWidth: width)
                            .padding(-2)
                    }
                }
            }
            .shadow(
                color: (isFocused || isEditing) ? accentColor.opacity(isEditing ? 0.72 : 0.45) : .clear,
                radius: isEditing ? 14 : 10,
                x: 0,
                y: 0
            )
            .shadow(
                color: (isFocused || isEditing) ? Color.black.opacity(0.35) : .clear,
                radius: 6,
                x: 0,
                y: 3
            )
            .animation(.easeOut(duration: 0.12), value: isFocused)
            .animation(.easeOut(duration: 0.12), value: isEditing)
    }
}

extension View {
    func keyboardFocusRing(isFocused: Bool, isEditing: Bool = false, accentColor: Color = .white, cornerRadius: CGFloat = 14, isCircle: Bool = false) -> some View {
        modifier(KeyboardFocusRingModifier(
            isFocused: isFocused,
            isEditing: isEditing,
            accentColor: accentColor,
            cornerRadius: cornerRadius,
            isCircle: isCircle
        ))
    }
}

struct AutoHueToggleButton: View {
    let isActive: Bool
    let currentHue: Int
    let nextHue: Int
    let secondsRemaining: Int
    let intervalSeconds: Int
    let progress: Double
    let accentColor: Color
    var compact: Bool = false
    let action: () -> Void

    private var rainbowGradient: AngularGradient {
        AngularGradient(
            gradient: Gradient(colors: [
                Color(hue: 0.0, saturation: 1, brightness: 1),
                Color(hue: 5 / 6, saturation: 1, brightness: 1),
                Color(hue: 4 / 6, saturation: 1, brightness: 1),
                Color(hue: 3 / 6, saturation: 1, brightness: 1),
                Color(hue: 2 / 6, saturation: 1, brightness: 1),
                Color(hue: 1 / 6, saturation: 1, brightness: 1),
                Color(hue: 0.0, saturation: 1, brightness: 1)
            ]),
            center: .center
        )
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: compact ? 6 : 8) {
                HStack(spacing: compact ? 10 : 12) {
                    ZStack {
                        Circle()
                            .strokeBorder(rainbowGradient, lineWidth: compact ? 2.5 : 3)
                            .frame(width: compact ? 28 : 34, height: compact ? 28 : 34)
                            .opacity(isActive ? 0.95 : 0.65)
                            .shadow(color: isActive ? accentColor.opacity(0.65) : .clear, radius: 8)

                        Circle()
                            .fill(isActive ? accentColor.opacity(0.32) : Color.white.opacity(0.08))
                            .frame(width: compact ? 20 : 25, height: compact ? 20 : 25)

                        Image(systemName: isActive ? "pause.fill" : "arrow.triangle.2.circlepath")
                            .font(.system(size: compact ? 9.5 : 11.5, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(isActive ? "Auto Hue Ativo" : "Auto Hue")
                                .font(.system(size: compact ? 12 : 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)

                            if !compact && isActive {
                                Text("• +\(1)°/\(intervalSeconds)s")
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                        }

                        Text(
                            isActive
                                ? (compact
                                    ? "\(currentHue)° → \(nextHue)°"
                                    : "Hue \(currentHue)° → \(nextHue)° · Ciclo 7h")
                                : (compact
                                    ? "+1° / \(intervalSeconds)s"
                                    : "+1° a cada \(intervalSeconds)s · Ciclo completo 7h")
                        )
                        .font(.system(size: compact ? 10 : 10.5, weight: .medium, design: isActive ? .monospaced : .rounded))
                        .foregroundStyle(.white.opacity(isActive ? 0.82 : 0.62))
                        .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 5) {
                        Circle()
                            .fill(isActive ? Color.green : Color.white.opacity(0.35))
                            .frame(width: 6, height: 6)
                            .shadow(color: isActive ? Color.green.opacity(0.85) : .clear, radius: 4)
                        Text(isActive ? "\(secondsRemaining)s" : (compact ? "Off" : "Ativar"))
                            .font(.system(size: compact ? 10.5 : 11, weight: .bold, design: isActive ? .monospaced : .rounded))
                            .foregroundStyle(.white.opacity(isActive ? 0.98 : 0.82))
                    }
                    .padding(.horizontal, compact ? 8 : 10)
                    .padding(.vertical, compact ? 4 : 5)
                    .background(
                        Capsule()
                            .fill(isActive ? Color.black.opacity(0.28) : Color.white.opacity(0.10))
                    )
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.white.opacity(isActive ? 0.28 : 0.16), lineWidth: 1)
                    )
                }

                if isActive {
                    GeometryReader { geo in
                        let width = max(geo.size.width, 1)
                        let fillWidth = max(4, width * CGFloat(min(max(progress, 0), 1)))
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.10))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [accentColor.opacity(0.75), .white.opacity(0.92)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: fillWidth)
                        }
                    }
                    .frame(height: 3)
                    .animation(.linear(duration: 0.9), value: progress)
                }
            }
            .padding(.horizontal, compact ? 10 : 14)
            .padding(.vertical, compact ? 9 : 11)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: compact ? 14 : 16, style: .continuous)
                        .fill(isActive ? accentColor.opacity(0.20) : Color.white.opacity(0.06))
                    if isActive {
                        LinearGradient(
                            colors: [accentColor.opacity(0.22), Color.white.opacity(0.04)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .clipShape(RoundedRectangle(cornerRadius: compact ? 14 : 16, style: .continuous))
                    }
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: compact ? 14 : 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: isActive
                                ? [Color.white.opacity(0.42), accentColor.opacity(0.55), Color.white.opacity(0.14)]
                                : [Color.white.opacity(0.22), Color.white.opacity(0.08), Color.white.opacity(0.04)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: isActive ? accentColor.opacity(0.32) : .clear, radius: 12, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .help(isActive ? "Parar ciclo automático de cor (+1 hue a cada 70s)" : "Iniciar ciclo automático de cor (+1 hue a cada 70s)")
    }
}
