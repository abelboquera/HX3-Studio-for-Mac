import SwiftUI

struct EffectsEQView: View {
    @ObservedObject var store: HX3Store
    @State private var selectedRevSlot: Int = 1 // 1 = Rev I, 2 = Rev II, 3 = Rev I+II

    private func byteBinding(_ param: Int) -> Binding<UInt8> {
        Binding(
            get: { store.byte(param) },
            set: { store.setParam(param, value: $0) }
        )
    }

    private func intBinding(_ param: Int, max maxVal: Int) -> Binding<Int> {
        Binding(
            get: { min(maxVal, store.intVal(param)) },
            set: { store.setParam(param, value: UInt8(clamping: $0), immediate: true) }
        )
    }

    private func gainText(_ v: Int) -> String {
        if v == 64 { return "0 dB" }
        let db = Double(v - 64) * 0.25
        return String(format: "%+.1f dB", db)
    }

    private func freqText(_ v: Int, minHz: Double, maxHz: Double) -> String {
        let ratio = maxHz / minHz
        let hz = minHz * pow(ratio, Double(v) / 127.0)
        if hz >= 1000 { return String(format: "%.1f kHz", hz / 1000.0) }
        return "\(Int(hz.rounded())) Hz"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Reverb Section
                HStack(alignment: .top, spacing: 16) {
                    ConsoleCard(title: "Reverb Live Mix", subtitle: "Quick Selection & Program Levels") {
                        VStack(spacing: 10) {
                            HStack(spacing: 6) {
                                ForEach([(0, "OFF"), (1, "REV I"), (2, "REV II"), (3, "REV I + II")], id: \.0) { code, label in
                                    let active = store.reverbSelection == code
                                    Button {
                                        store.reverbSelection = code
                                        if code > 0 { selectedRevSlot = code }
                                    } label: {
                                        Text(label)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundColor(active ? .black : ConsoleTheme.ivory)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 9)
                                            .background(active ? ConsoleTheme.amber : ConsoleTheme.elevated)
                                            .clipShape(RoundedRectangle(cornerRadius: 6))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            StudioSliderRow(
                                title: "Overall Reverb Master",
                                paramID: 1086,
                                value: byteBinding(1086),
                                formatter: { "\(Int(Double($0) / 1.27))%" }
                            )
                            Divider().overlay(ConsoleTheme.border)
                            StudioSliderRow(title: "Program I Level", paramID: 1400, value: byteBinding(1400))
                            StudioSliderRow(title: "Program II Level", paramID: 1401, value: byteBinding(1401))
                            StudioSliderRow(title: "Program I+II Level", paramID: 1402, value: byteBinding(1402))
                        }
                    }

                    ConsoleCard(title: "SAM5504 Reverb DSP Voicing", subtitle: "Per-Program Room Character", badge: "EEPROM Default") {
                        VStack(spacing: 10) {
                            Picker("Program Slot", selection: $selectedRevSlot) {
                                Text("Reverb I").tag(1)
                                Text("Reverb II").tag(2)
                                Text("Reverb I + II").tag(3)
                            }
                            .pickerStyle(.segmented)

                            StudioPickerRow(
                                title: "Reverb Algorithm",
                                paramID: 2000 + selectedRevSlot,
                                options: HX3Catalog.reverbAlgorithms,
                                selection: intBinding(2000 + selectedRevSlot, max: HX3Catalog.reverbAlgorithms.count - 1)
                            )
                            StudioSliderRow(title: "Decay Time", paramID: 2004 + selectedRevSlot, value: byteBinding(2004 + selectedRevSlot))
                            StudioSliderRow(title: "Pre High-Pass Filter", paramID: 2008 + selectedRevSlot, value: byteBinding(2008 + selectedRevSlot), help: "Reduces low-end mud from pedal bass in the reverb tail")
                            StudioSliderRow(title: "High Frequency Damping", paramID: 2012 + selectedRevSlot, value: byteBinding(2012 + selectedRevSlot), help: "Rolls off highs for a warmer spring/wood room decay")
                        }
                    }
                }

                // 3-Band Parametric Master EQ
                ConsoleCard(title: "3-Band Parametric Master Equalizer", subtitle: "Console Output Shaping") {
                    VStack(spacing: 14) {
                        HStack(spacing: 16) {
                            RockerTabView(
                                title: "Master EQ",
                                onLabel: "ACTIVE",
                                offLabel: "BYPASSED",
                                isOn: Binding(
                                    get: { !store.boolVal(1159) },
                                    set: { store.setBool(1159, !$0) }
                                ),
                                accent: ConsoleTheme.green
                            )
                            .frame(width: 120)

                            StudioToggleRow(
                                title: "Full Parametric Mode (Bass & Treble)",
                                paramID: 1121,
                                subtitle: "Enables peaking/Q control on Bass & Treble instead of shelving",
                                isOn: Binding(
                                    get: { store.boolVal(1121) },
                                    set: { store.setBool(1121, $0) }
                                )
                            )

                            Button("Reset Flat") {
                                store.setParamsBatch([(1112, 64), (1115, 64), (1118, 64)])
                            }
                            .buttonStyle(.bordered)
                        }

                        EQCurveView(
                            bassGain: store.intVal(1112, default: 64),
                            bassFreq: store.intVal(1113, default: 32),
                            midGain: store.intVal(1115, default: 64),
                            midFreq: store.intVal(1116, default: 54),
                            trebleGain: store.intVal(1118, default: 64),
                            trebleFreq: store.intVal(1119, default: 84),
                            bypassed: store.boolVal(1159)
                        )

                        HStack(alignment: .top, spacing: 20) {
                            VStack(spacing: 6) {
                                Text("BASS BAND")
                                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                    .foregroundColor(ConsoleTheme.amber)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                StudioSliderRow(title: "Gain", paramID: 1112, value: byteBinding(1112), formatter: gainText)
                                StudioSliderRow(title: "Freq", paramID: 1113, value: byteBinding(1113), formatter: { freqText($0, minHz: 32, maxHz: 2000) })
                                StudioSliderRow(title: "Q", paramID: 1114, value: byteBinding(1114), formatter: { String(format: "%.2f", 0.3 + Double($0) / 127.0 * 1.2) })
                            }
                            VStack(spacing: 6) {
                                Text("MID BAND")
                                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                    .foregroundColor(ConsoleTheme.amber)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                StudioSliderRow(title: "Gain", paramID: 1115, value: byteBinding(1115), formatter: gainText)
                                StudioSliderRow(title: "Freq", paramID: 1116, value: byteBinding(1116), formatter: { freqText($0, minHz: 125, maxHz: 4000) })
                                StudioSliderRow(title: "Q", paramID: 1117, value: byteBinding(1117), formatter: { String(format: "%.2f", 0.3 + Double($0) / 127.0 * 1.2) })
                            }
                            VStack(spacing: 6) {
                                Text("TREBLE BAND")
                                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                    .foregroundColor(ConsoleTheme.amber)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                StudioSliderRow(title: "Gain", paramID: 1118, value: byteBinding(1118), formatter: gainText)
                                StudioSliderRow(title: "Freq", paramID: 1119, value: byteBinding(1119), formatter: { freqText($0, minHz: 500, maxHz: 8500) })
                                StudioSliderRow(title: "Q", paramID: 1120, value: byteBinding(1120), formatter: { String(format: "%.2f", 0.3 + Double($0) / 127.0 * 1.2) })
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
