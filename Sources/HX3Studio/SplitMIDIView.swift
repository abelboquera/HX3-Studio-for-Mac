import SwiftUI

struct SplitMIDIView: View {
    @ObservedObject var store: HX3Store

    private func intBinding(_ param: Int, max maxVal: Int) -> Binding<Int> {
        Binding(
            get: { min(maxVal, store.intVal(param)) },
            set: { store.setParam(param, value: UInt8(clamping: $0), immediate: true) }
        )
    }

    private func boolBinding(_ param: Int) -> Binding<Bool> {
        Binding(
            get: { store.boolVal(param) },
            set: { store.setBool(param, $0) }
        )
    }

    private var splitSwitchDisabled: Bool {
        store.intVal(5147) == 254
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Visual Interactive Split Keyboard
                ConsoleCard(title: "Keyboard Split & Zones", subtitle: "Interactive 61-Note Manual", badge: "Click Key to Split") {
                    VStack(spacing: 14) {
                        HStack(spacing: 16) {
                            RockerTabView(
                                title: "Keyboard Split",
                                onLabel: "SPLIT ON",
                                offLabel: "SPLIT OFF",
                                isOn: boolBinding(1143),
                                accent: ConsoleTheme.teal
                            )
                            .frame(width: 120)

                            StudioPickerRow(
                                title: "Split Routing Mode",
                                paramID: 1354,
                                options: HX3Catalog.splitModes,
                                selection: intBinding(1354, max: HX3Catalog.splitModes.count - 1),
                                help: "Choose whether left zone plays Lower manual or Pedal bass"
                            )
                        }

                        SplitKeyboardView(
                            splitPoint: Binding(
                                get: { min(60, store.intVal(1353, default: 24)) },
                                set: { store.setParam(1353, value: UInt8(clamping: $0), immediate: true) }
                            ),
                            splitEnabled: store.boolVal(1143),
                            splitModeIndex: store.intVal(1354)
                        )

                        // Dedicated helper banner for broken physical Split switch (#5147)
                        HStack(spacing: 12) {
                            Image(systemName: splitSwitchDisabled ? "checkmark.shield.fill" : "wrench.and.screwdriver")
                                .font(.system(size: 16))
                                .foregroundColor(splitSwitchDisabled ? ConsoleTheme.green : ConsoleTheme.amber)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(splitSwitchDisabled
                                     ? "Software Split Override Active (Physical Switch #5147 Disabled)"
                                     : "Broken Physical Split Switch? Force Software Split at Boot")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(ConsoleTheme.ivory)
                                Text("Sets Panel16 Input 15 (#5147) = 254 (Not Assigned) so a faulty hardware toggle never turns Split off. Then click Save Startup State.")
                                    .font(.system(size: 10.5))
                                    .foregroundColor(ConsoleTheme.muted)
                            }
                            Spacer()

                            if splitSwitchDisabled {
                                Button("Re-enable Hardware Switch") {
                                    store.setParam(5147, value: 15, immediate: true)
                                }
                                .buttonStyle(.bordered)
                            } else {
                                Button("Disable Broken Switch & Enable Split") {
                                    store.setParamsBatch([(5147, 254), (1143, 255)])
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(ConsoleTheme.amber)
                            }
                        }
                        .padding(12)
                        .background(ConsoleTheme.elevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(splitSwitchDisabled ? ConsoleTheme.green.opacity(0.45) : ConsoleTheme.amber.opacity(0.35), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                // Bottom Row: Keybed & MIDI Setup + Live MIDI Monitor
                HStack(alignment: .top, spacing: 16) {
                    ConsoleCard(title: "MIDI Channel, CC Set & Routing", subtitle: "Controller Integration", badge: "EEPROM Default") {
                        VStack(spacing: 8) {
                            StudioPickerRow(
                                title: "MIDI Base Channel",
                                paramID: 1368,
                                options: HX3Catalog.midiChannels,
                                selection: intBinding(1368, max: HX3Catalog.midiChannels.count - 1)
                            )
                            StudioPickerRow(
                                title: "MIDI CC Map (Set)",
                                paramID: 1370,
                                options: HX3Catalog.midiCCSets,
                                selection: intBinding(1370, max: HX3Catalog.midiCCSets.count - 1),
                                help: "Select the MIDI CC translation map (Custom 1 = Slot 9, Custom 2 = Slot 10)"
                            )
                            StudioPickerRow(
                                title: "MIDI Output Routing",
                                paramID: 1369,
                                options: HX3Catalog.midiOptions,
                                selection: intBinding(1369, max: HX3Catalog.midiOptions.count - 1)
                            )

                            Divider().overlay(ConsoleTheme.border)

                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Local Keyboards Active (#1373)")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(ConsoleTheme.ivory)
                                    Text("Uncheck a manual to use it as a pure MIDI controller only")
                                        .font(.system(size: 10.5))
                                        .foregroundColor(ConsoleTheme.muted)
                                }
                                Spacer()
                                HStack(spacing: 12) {
                                    Toggle("Upper", isOn: Binding(
                                        get: { store.bitVal(1373, bit: 0) },
                                        set: { store.setBit(1373, bit: 0, enabled: $0) }
                                    ))
                                    Toggle("Lower", isOn: Binding(
                                        get: { store.bitVal(1373, bit: 1) },
                                        set: { store.setBit(1373, bit: 1, enabled: $0) }
                                    ))
                                    Toggle("Pedal", isOn: Binding(
                                        get: { store.bitVal(1373, bit: 2) },
                                        set: { store.setBit(1373, bit: 2, enabled: $0) }
                                    ))
                                }
                                .toggleStyle(.checkbox)
                            }

                            Divider().overlay(ConsoleTheme.border)

                            HStack(spacing: 16) {
                                Stepper("Swell CC: \(store.intVal(1371))", value: intBinding(1371, max: 127), in: 0...127)
                                    .font(.system(size: 11.5, design: .monospaced))
                                Stepper("Vol CC: \(store.intVal(1372))", value: intBinding(1372, max: 127), in: 0...127)
                                    .font(.system(size: 11.5, design: .monospaced))
                            }
                            StudioToggleRow(
                                title: "Disable Incoming Program Changes",
                                paramID: 1376,
                                isOn: boolBinding(1376)
                            )
                        }
                    }

                    VStack(spacing: 16) {
                        ConsoleCard(title: "Transpose & Keybed Feel", subtitle: "Performance") {
                            VStack(spacing: 10) {
                                HStack {
                                    Text("Keyboard Transpose (#1355)")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(ConsoleTheme.ivory)
                                    Spacer()
                                    HStack(spacing: 8) {
                                        Button("-") { store.transposeSemitones -= 1 }.buttonStyle(.bordered)
                                        Text(store.transposeSemitones == 0 ? "0 st" : String(format: "%+d st", store.transposeSemitones))
                                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                                            .foregroundColor(store.transposeSemitones == 0 ? ConsoleTheme.ivory : ConsoleTheme.amber)
                                            .frame(width: 48)
                                        Button("+") { store.transposeSemitones += 1 }.buttonStyle(.bordered)
                                        if store.transposeSemitones != 0 {
                                            Button("0") { store.transposeSemitones = 0 }.buttonStyle(.bordered)
                                        }
                                    }
                                }
                                StudioSliderRow(
                                    title: "Fatar Velocity Curve",
                                    paramID: 1363,
                                    value: Binding(
                                        get: { store.byte(1363) },
                                        set: { store.setParam(1363, value: $0) }
                                    )
                                )
                            }
                        }

                        ConsoleCard(title: "Live MIDI Monitor", subtitle: "Incoming CCs & Notes", badge: "\(store.midiLog.count) msgs") {
                            VStack(alignment: .leading, spacing: 6) {
                                if store.midiLog.isEmpty {
                                    Text("Play a key or move a drawbar/button on your HX3 to verify live MIDI transmission here.")
                                        .font(.system(size: 11))
                                        .foregroundColor(ConsoleTheme.muted)
                                        .frame(maxWidth: .infinity, minHeight: 110, alignment: .center)
                                } else {
                                    ScrollView {
                                        VStack(alignment: .leading, spacing: 3) {
                                            ForEach(store.midiLog.prefix(12)) { ev in
                                                HStack {
                                                    Text(ev.kind)
                                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                                        .foregroundColor(ev.kind == "CC" ? ConsoleTheme.amber : ConsoleTheme.teal)
                                                        .frame(width: 46, alignment: .leading)
                                                    Text(ev.summary)
                                                        .font(.system(size: 11, design: .monospaced))
                                                        .foregroundColor(ConsoleTheme.ivory)
                                                    Spacer()
                                                }
                                                .padding(.vertical, 1)
                                            }
                                        }
                                    }
                                    .frame(height: 118)
                                }

                                HStack {
                                    Button("Clear Log") {
                                        store.midiLog.removeAll()
                                        store.lastMIDISummary = "Cleared"
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)

                                    Spacer()

                                    Button("Ensure Live MIDI TX (9902=0)") {
                                        Task { await store.ensureNormalMIDIMode() }
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
