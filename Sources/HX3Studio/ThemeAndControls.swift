import SwiftUI

enum ConsoleTheme {
    static let bg = Color(red: 0.075, green: 0.068, blue: 0.062)           // #131110 obsidian walnut
    static let sidebar = Color(red: 0.098, green: 0.088, blue: 0.080)      // #191614
    static let card = Color(red: 0.125, green: 0.114, blue: 0.104)         // #201D1A
    static let elevated = Color(red: 0.165, green: 0.149, blue: 0.135)     // #2A2622
    static let border = Color.white.opacity(0.08)
    static let borderStrong = Color.white.opacity(0.15)

    static let amber = Color(red: 0.878, green: 0.627, blue: 0.231)        // #E0A03B Hammond brass
    static let amberSoft = Color(red: 0.878, green: 0.627, blue: 0.231).opacity(0.18)
    static let ivory = Color(red: 0.945, green: 0.914, blue: 0.855)        // #F1E9DA
    static let muted = Color(red: 0.65, green: 0.61, blue: 0.56)
    static let green = Color(red: 0.32, green: 0.72, blue: 0.53)
    static let red = Color(red: 0.88, green: 0.36, blue: 0.29)
    static let teal = Color(red: 0.30, green: 0.68, blue: 0.76)

    // Authentic Hammond B-3 Drawbar colors
    static let dbBrown = Color(red: 0.45, green: 0.26, blue: 0.15)
    static let dbIvory = Color(red: 0.92, green: 0.88, blue: 0.79)
    static let dbBlack = Color(red: 0.15, green: 0.14, blue: 0.13)
}

// MARK: - Section Card Container

struct ConsoleCard<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var badge: String? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.1)
                    .foregroundColor(ConsoleTheme.amber)
                if let sub = subtitle {
                    Text(sub)
                        .font(.system(size: 11))
                        .foregroundColor(ConsoleTheme.muted)
                }
                Spacer()
                if let b = badge {
                    Text(b)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(ConsoleTheme.muted)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(ConsoleTheme.elevated)
                        .clipShape(Capsule())
                }
            }
            content()
        }
        .padding(16)
        .background(ConsoleTheme.card)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(ConsoleTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Authentic Hammond Vertical Drawbar

enum DrawbarColorStyle {
    case brown, ivory, black

    static func forIndex(_ index: Int) -> DrawbarColorStyle {
        switch index {
        case 0, 1: return .brown       // 16', 5 1/3'
        case 2, 3, 5, 8: return .ivory // 8', 4', 2', 1'
        default: return .black         // 2 2/3', 1 3/5', 1 1/3'
        }
    }

    var capFill: Color {
        switch self {
        case .brown: return ConsoleTheme.dbBrown
        case .ivory: return ConsoleTheme.dbIvory
        case .black: return ConsoleTheme.dbBlack
        }
    }

    var capText: Color {
        switch self {
        case .ivory: return Color(red: 0.14, green: 0.12, blue: 0.10)
        case .brown, .black: return ConsoleTheme.ivory
        }
    }
}

struct DrawbarControl: View {
    let label: String
    let style: DrawbarColorStyle
    @Binding var value: UInt8 // 0..127
    var height: CGFloat = 156

    private var digit: Int { HX3Catalog.midiToDigit(value) }
    private var fraction: CGFloat { CGFloat(value) / 127.0 }

    var body: some View {
        VStack(spacing: 6) {
            Text(label)
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .foregroundColor(ConsoleTheme.ivory.opacity(0.9))
                .frame(height: 14)

            GeometryReader { geo in
                let trackHeight = geo.size.height - 30
                let pullLength = max(0, min(trackHeight, fraction * trackHeight))

                ZStack(alignment: .top) {
                    // Recessed vertical channel
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.black.opacity(0.55))
                        .frame(width: 14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.white.opacity(0.06), lineWidth: 1)
                        )

                    // Metallic drawbar stem with engraved 1..8 marks
                    VStack(spacing: 0) {
                        ZStack(alignment: .bottom) {
                            Rectangle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(white: 0.42), Color(white: 0.62), Color(white: 0.36)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: 12, height: max(4, pullLength + 6))

                            // Subtle horizontal tick lines
                            VStack(spacing: max(6, trackHeight / 9.5)) {
                                ForEach(0..<8, id: \.self) { _ in
                                    Rectangle()
                                        .fill(Color.black.opacity(0.35))
                                        .frame(width: 8, height: 1)
                                }
                            }
                            .frame(height: max(0, pullLength), alignment: .bottom)
                            .clipped()
                        }

                        // Authentic shaped drawbar tip / cap
                        ZStack {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(style.capFill)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(Color.white.opacity(style == .ivory ? 0.35 : 0.20), lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(0.55), radius: 3, y: 2)

                            Text("\(digit)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(style.capText)
                        }
                        .frame(width: 30, height: 26)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            let y = drag.location.y - 14
                            let norm = max(0, min(1, y / max(1, trackHeight)))
                            let snappedDigit = Int((norm * 8.0).rounded())
                            let next = HX3Catalog.digitToMIDI(snappedDigit)
                            if next != value { value = next }
                        }
                )
                .onTapGesture(count: 2) {
                    value = value > 0 ? 0 : 127
                }
            }
            .frame(width: 34, height: height)

            Text("\(digit)")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(digit > 0 ? ConsoleTheme.amber : ConsoleTheme.muted)
        }
    }
}

// MARK: - Vintage Hammond Rocker Tab Switch

struct RockerTabView: View {
    let title: String
    var onLabel: String = "ON"
    var offLabel: String = "OFF"
    @Binding var isOn: Bool
    var accent: Color = ConsoleTheme.amber

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            VStack(spacing: 5) {
                Circle()
                    .fill(isOn ? accent : Color.white.opacity(0.10))
                    .frame(width: 6, height: 6)
                    .shadow(color: isOn ? accent.opacity(0.8) : .clear, radius: 4)

                Text(title)
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundColor(isOn ? ConsoleTheme.ivory : ConsoleTheme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(isOn ? onLabel : offLabel)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(isOn ? Color.black : ConsoleTheme.muted)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(isOn ? accent : Color.black.opacity(0.35))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .frame(minWidth: 64, maxWidth: .infinity)
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .background(isOn ? ConsoleTheme.elevated : Color.black.opacity(0.28))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isOn ? accent.opacity(0.55) : ConsoleTheme.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 6-Position Classic B-3 Vibrato/Chorus Selector

struct VibratoDialView: View {
    @Binding var selection: Int // 0=V1, 1=C1, 2=V2, 3=C2, 4=V3, 5=C3
    private let labels = HX3Catalog.vibratoPositions

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<6, id: \.self) { idx in
                let active = selection == idx
                Button {
                    selection = idx
                } label: {
                    Text(labels[idx])
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(active ? .black : ConsoleTheme.ivory.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(active ? ConsoleTheme.amber : ConsoleTheme.elevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(active ? ConsoleTheme.amber : ConsoleTheme.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Studio Parameter Controls

struct StudioSliderRow: View {
    let title: String
    var paramID: Int? = nil
    @Binding var value: UInt8
    var minVal: Int = 0
    var maxVal: Int = 127
    var formatter: ((Int) -> String)? = nil
    var help: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(ConsoleTheme.ivory)
                if let id = paramID {
                    Text("#\(id)")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundColor(ConsoleTheme.muted.opacity(0.65))
                }
                Spacer()
                Text(formatter?(Int(value)) ?? "\(Int(value))")
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(ConsoleTheme.amber)
                    .frame(minWidth: 44, alignment: .trailing)
            }
            Slider(
                value: Binding(
                    get: { Double(value) },
                    set: { value = UInt8(clamping: Int($0.rounded())) }
                ),
                in: Double(minVal)...Double(maxVal),
                step: 1
            )
            .tint(ConsoleTheme.amber)
            if let h = help, !h.isEmpty {
                Text(h)
                    .font(.system(size: 10.5))
                    .foregroundColor(ConsoleTheme.muted)
            }
        }
        .padding(.vertical, 2)
    }
}

struct StudioPickerRow: View {
    let title: String
    var paramID: Int? = nil
    let options: [String]
    @Binding var selection: Int
    var help: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(title)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(ConsoleTheme.ivory)
                        if let id = paramID {
                            Text("#\(id)")
                                .font(.system(size: 9.5, design: .monospaced))
                                .foregroundColor(ConsoleTheme.muted.opacity(0.65))
                        }
                    }
                    if let h = help, !h.isEmpty {
                        Text(h)
                            .font(.system(size: 10.5))
                            .foregroundColor(ConsoleTheme.muted)
                    }
                }
                Spacer()
                Picker("", selection: $selection) {
                    ForEach(0..<options.count, id: \.self) { idx in
                        Text(options[idx]).tag(idx)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 215)
            }
        }
        .padding(.vertical, 3)
    }
}

struct StudioToggleRow: View {
    let title: String
    var paramID: Int? = nil
    var subtitle: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(ConsoleTheme.ivory)
                    if let id = paramID {
                        Text("#\(id)")
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundColor(ConsoleTheme.muted.opacity(0.65))
                    }
                }
                if let sub = subtitle {
                    Text(sub)
                        .font(.system(size: 10.5))
                        .foregroundColor(ConsoleTheme.muted)
                }
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(ConsoleTheme.amber)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Interactive 61-Key Visual Split Keyboard (C1..C6)

struct SplitKeyboardView: View {
    @Binding var splitPoint: Int // 0..60 (C1..C6)
    let splitEnabled: Bool
    let splitModeIndex: Int

    // 61 keys: indices 0..60, where C=0, C#=1, D=2, D#=3, E=4, F=5, F#=6, G=7, G#=8, A=9, A#=10, B=11
    private static let isBlackKey: [Bool] = [false, true, false, true, false, false, true, false, true, false, true, false]

    private var whiteKeys: [Int] {
        (0...60).filter { !Self.isBlackKey[$0 % 12] } // 36 white keys
    }

    private var leftZoneLabel: String {
        switch splitModeIndex {
        case 0, 2, 5: return "PEDAL ZONE"
        default: return "LOWER ZONE"
        }
    }

    private var rightZoneLabel: String {
        switch splitModeIndex {
        case 0, 5: return "LOWER ZONE"
        default: return "UPPER ZONE"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Circle().fill(splitEnabled ? ConsoleTheme.teal : ConsoleTheme.muted).frame(width: 8, height: 8)
                    Text("\(leftZoneLabel): C1 – \(HX3Catalog.noteNameForKeyIndex(max(0, splitPoint - 1)))")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(splitEnabled ? ConsoleTheme.teal : ConsoleTheme.muted)
                }
                Spacer()
                Text("Split Point: \(HX3Catalog.noteNameForKeyIndex(splitPoint)) (#\(splitPoint))")
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                    .foregroundColor(ConsoleTheme.amber)
                Spacer()
                HStack(spacing: 6) {
                    Text("\(rightZoneLabel): \(HX3Catalog.noteNameForKeyIndex(splitPoint)) – C6")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(ConsoleTheme.ivory)
                    Circle().fill(ConsoleTheme.amber).frame(width: 8, height: 8)
                }
            }

            GeometryReader { geo in
                let wKeys = whiteKeys
                let whiteW = geo.size.width / CGFloat(wKeys.count)
                let blackW = whiteW * 0.64
                let blackH = geo.size.height * 0.62

                ZStack(alignment: .topLeading) {
                    // White keys
                    HStack(spacing: 0) {
                        ForEach(wKeys, id: \.self) { noteIdx in
                            let isLeft = splitEnabled && noteIdx < splitPoint
                            let isBoundary = noteIdx == splitPoint
                            ZStack(alignment: .bottom) {
                                Rectangle()
                                    .fill(
                                        isBoundary
                                        ? ConsoleTheme.amber
                                        : (isLeft ? ConsoleTheme.teal.opacity(0.82) : ConsoleTheme.ivory)
                                    )
                                    .overlay(
                                        Rectangle()
                                            .stroke(Color.black.opacity(0.45), lineWidth: 0.7)
                                    )
                                if noteIdx % 12 == 0 {
                                    Text("C\((noteIdx / 12) + 1)")
                                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(.black.opacity(0.65))
                                        .padding(.bottom, 4)
                                }
                            }
                            .frame(width: whiteW, height: geo.size.height)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                splitPoint = noteIdx
                            }
                        }
                    }

                    // Black keys overlaid accurately between white keys
                    ForEach(0...60, id: \.self) { noteIdx in
                        if Self.isBlackKey[noteIdx % 12] {
                            let precedingWhites = (0..<noteIdx).filter { !Self.isBlackKey[$0 % 12] }.count
                            let xPos = CGFloat(precedingWhites) * whiteW - (blackW * 0.5)
                            let isLeft = splitEnabled && noteIdx < splitPoint
                            let isBoundary = noteIdx == splitPoint

                            RoundedRectangle(cornerRadius: 2)
                                .fill(
                                    isBoundary
                                    ? ConsoleTheme.amber
                                    : (isLeft ? Color(red: 0.10, green: 0.34, blue: 0.40) : Color(red: 0.11, green: 0.10, blue: 0.09))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 2)
                                        .stroke(Color.black, lineWidth: 0.8)
                                )
                                .frame(width: blackW, height: blackH)
                                .offset(x: xPos, y: 0)
                                .onTapGesture {
                                    splitPoint = noteIdx
                                }
                        }
                    }
                }
            }
            .frame(height: 82)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(ConsoleTheme.borderStrong, lineWidth: 1)
            )

            Text("Click any key on the 61-note manual to set the split point instantly.")
                .font(.system(size: 10.5))
                .foregroundColor(ConsoleTheme.muted)
        }
    }
}

// MARK: - 3-Band Parametric EQ Visual Preview

struct EQCurveView: View {
    let bassGain: Int   // 0..127 (64 = 0 dB)
    let bassFreq: Int
    let midGain: Int
    let midFreq: Int
    let trebleGain: Int
    let trebleFreq: Int
    let bypassed: Bool

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let midY = h * 0.5

            // Grid lines
            for frac in [0.25, 0.5, 0.75] {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: h * frac))
                line.addLine(to: CGPoint(x: w, y: h * frac))
                ctx.stroke(line, with: .color(.white.opacity(frac == 0.5 ? 0.16 : 0.06)), lineWidth: 1)
            }

            let bX = w * (0.08 + (Double(bassFreq) / 127.0) * 0.28)
            let mX = w * (0.30 + (Double(midFreq) / 127.0) * 0.38)
            let tX = w * (0.62 + (Double(trebleFreq) / 127.0) * 0.30)

            let bG = bypassed ? 0.0 : (Double(bassGain) - 64.0) / 64.0
            let mG = bypassed ? 0.0 : (Double(midGain) - 64.0) / 64.0
            let tG = bypassed ? 0.0 : (Double(trebleGain) - 64.0) / 64.0

            var curve = Path()
            let steps = 96
            for s in 0...steps {
                let x = w * CGFloat(s) / CGFloat(steps)
                let dbB = bG * exp(-pow(Double(x - bX) / (Double(w) * 0.15), 2))
                let dbM = mG * exp(-pow(Double(x - mX) / (Double(w) * 0.14), 2))
                let dbT = tG * exp(-pow(Double(x - tX) / (Double(w) * 0.18), 2))
                let total = max(-1.0, min(1.0, dbB + dbM + dbT))
                let y = midY - CGFloat(total) * (h * 0.38)
                if s == 0 { curve.move(to: CGPoint(x: x, y: y)) }
                else { curve.addLine(to: CGPoint(x: x, y: y)) }
            }

            ctx.stroke(
                curve,
                with: .color(bypassed ? ConsoleTheme.muted : ConsoleTheme.amber),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
            )

            // Band handles
            for (ptX, gVal) in [(bX, bG), (mX, mG), (tX, tG)] {
                let y = midY - CGFloat(gVal) * (h * 0.38)
                let rect = CGRect(x: ptX - 4, y: y - 4, width: 8, height: 8)
                ctx.fill(Path(ellipseIn: rect), with: .color(bypassed ? ConsoleTheme.muted : ConsoleTheme.ivory))
            }
        }
        .frame(height: 96)
        .background(Color.black.opacity(0.35))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(ConsoleTheme.border, lineWidth: 1)
        )
    }
}
