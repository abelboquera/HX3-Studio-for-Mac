import SwiftUI

struct ConsoleDrawbarsView: View {
    @ObservedObject var store: HX3Store

    private func byteBinding(_ param: Int) -> Binding<UInt8> {
        Binding(
            get: { store.byte(param) },
            set: { store.setParam(param, value: $0) }
        )
    }

    private func boolBinding(_ param: Int) -> Binding<Bool> {
        Binding(
            get: { store.boolVal(param) },
            set: { store.setBool(param, $0) }
        )
    }

    private var upperCode: String {
        (0..<9).map { "\(HX3Catalog.midiToDigit(store.byte(1000 + $0)))" }.joined()
    }

    private var lowerCode: String {
        (0..<9).map { "\(HX3Catalog.midiToDigit(store.byte(1016 + $0)))" }.joined()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Row 1: Upper & Lower Drawbar Sets side by side
                HStack(alignment: .top, spacing: 16) {
                    ConsoleCard(title: "Upper Manual", subtitle: "Classic 9-Drawbar Set", badge: upperCode) {
                        VStack(spacing: 12) {
                            HStack(spacing: 6) {
                                ForEach(0..<9, id: \.self) { i in
                                    DrawbarControl(
                                        label: HX3Catalog.drawbarLabels[i],
                                        style: DrawbarColorStyle.forIndex(i),
                                        value: byteBinding(1000 + i),
                                        height: 152
                                    )
                                }
                            }
                            .frame(maxWidth: .infinity)

                            // Quick musician registration chips
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(HX3Catalog.upperRegistrations) { reg in
                                        Button(reg.name) {
                                            store.applyRegistration(reg, lower: false)
                                        }
                                        .buttonStyle(.plain)
                                        .font(.system(size: 10.5, weight: .medium))
                                        .foregroundColor(ConsoleTheme.ivory.opacity(0.88))
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(ConsoleTheme.elevated)
                                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(ConsoleTheme.border, lineWidth: 1))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    }
                                }
                            }
                        }
                    }

                    ConsoleCard(title: "Lower Manual", subtitle: "Accompaniment & Walking", badge: lowerCode) {
                        VStack(spacing: 12) {
                            HStack(spacing: 6) {
                                ForEach(0..<9, id: \.self) { i in
                                    DrawbarControl(
                                        label: HX3Catalog.drawbarLabels[i],
                                        style: DrawbarColorStyle.forIndex(i),
                                        value: byteBinding(1016 + i),
                                        height: 152
                                    )
                                }
                            }
                            .frame(maxWidth: .infinity)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(HX3Catalog.lowerRegistrations) { reg in
                                        Button(reg.name) {
                                            store.applyRegistration(reg, lower: true)
                                        }
                                        .buttonStyle(.plain)
                                        .font(.system(size: 10.5, weight: .medium))
                                        .foregroundColor(ConsoleTheme.ivory.opacity(0.88))
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(ConsoleTheme.elevated)
                                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(ConsoleTheme.border, lineWidth: 1))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    }
                                }
                            }
                        }
                    }
                }

                // Row 2: Pedal Drawbars + Percussion + Vibrato/Chorus
                HStack(alignment: .top, spacing: 16) {
                    ConsoleCard(title: "Pedal", subtitle: "Bass", badge: "\(HX3Catalog.midiToDigit(store.byte(1072)))\(HX3Catalog.midiToDigit(store.byte(1074)))") {
                        HStack(spacing: 14) {
                            DrawbarControl(label: "16'", style: .brown, value: byteBinding(1072), height: 128)
                            DrawbarControl(label: "8'", style: .ivory, value: byteBinding(1074), height: 128)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .frame(width: 170)

                    ConsoleCard(title: "Harmonic Percussion", subtitle: "B-3 Tablet Switches") {
                        VStack(spacing: 10) {
                            HStack(spacing: 8) {
                                RockerTabView(title: "Percussion", onLabel: "ON", offLabel: "OFF", isOn: boolBinding(1128))
                                RockerTabView(title: "Volume", onLabel: "SOFT", offLabel: "NORM", isOn: boolBinding(1129))
                                RockerTabView(title: "Decay", onLabel: "FAST", offLabel: "SLOW", isOn: boolBinding(1130))
                                RockerTabView(title: "Harmonic", onLabel: "3RD", offLabel: "2ND", isOn: boolBinding(1131))
                            }
                            Text("Classic Jazz: ON + NORM + FAST + 3RD · Ballad: ON + SOFT + SLOW + 2ND")
                                .font(.system(size: 10.5))
                                .foregroundColor(ConsoleTheme.muted)
                        }
                    }

                    ConsoleCard(title: "Scanner Vibrato & Chorus", subtitle: "V1–C3 + Live Voicing A/B") {
                        VStack(spacing: 10) {
                            VibratoDialView(selection: Binding(
                                get: { min(5, store.intVal(1264)) },
                                set: { store.setParam(1264, value: UInt8($0), immediate: true) }
                            ))
                            HStack(spacing: 8) {
                                RockerTabView(title: "Upper Vib", onLabel: "ON", offLabel: "OFF", isOn: boolBinding(1132))
                                RockerTabView(title: "Lower Vib", onLabel: "ON", offLabel: "OFF", isOn: boolBinding(1133))
                            }
                            HStack(spacing: 5) {
                                ForEach(HX3Catalog.vibratoPresets) { preset in
                                    Button(preset.shortName) {
                                        store.setParamsBatch(preset.pairs)
                                    }
                                    .buttonStyle(.plain)
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundColor(preset.shortName == "Abel B3 Match" ? .black : ConsoleTheme.ivory)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 5)
                                    .background(preset.shortName == "Abel B3 Match" ? ConsoleTheme.amber : ConsoleTheme.elevated)
                                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(ConsoleTheme.border, lineWidth: 1))
                                    .clipShape(RoundedRectangle(cornerRadius: 5))
                                }
                            }
                        }
                    }
                }

                // Row 3: Leslie Controls + Reverb + Quick Console Master Strip
                HStack(alignment: .top, spacing: 16) {
                    ConsoleCard(title: "Rotary / Leslie", subtitle: "Live Speed Control") {
                        VStack(spacing: 10) {
                            HStack(spacing: 8) {
                                RockerTabView(
                                    title: "Motor",
                                    onLabel: "RUN",
                                    offLabel: "STOP",
                                    isOn: boolBinding(1134),
                                    accent: ConsoleTheme.green
                                )
                                RockerTabView(
                                    title: "Speed",
                                    onLabel: "FAST",
                                    offLabel: "SLOW",
                                    isOn: boolBinding(1135),
                                    accent: ConsoleTheme.amber
                                )
                                RockerTabView(
                                    title: "Speaker",
                                    onLabel: "BYPASS",
                                    offLabel: "ACTIVE",
                                    isOn: boolBinding(1137),
                                    accent: ConsoleTheme.red
                                )
                            }
                            RockerTabView(
                                title: "Keyboard Split",
                                onLabel: "SPLIT ON",
                                offLabel: "SPLIT OFF",
                                isOn: boolBinding(1143),
                                accent: ConsoleTheme.teal
                            )
                        }
                    }

                    ConsoleCard(title: "Reverb", subtitle: "Program & Mix") {
                        VStack(spacing: 10) {
                            HStack(spacing: 6) {
                                ForEach([(0, "OFF"), (1, "REV I"), (2, "REV II"), (3, "I + II")], id: \.0) { code, label in
                                    let active = store.reverbSelection == code
                                    Button {
                                        store.reverbSelection = code
                                    } label: {
                                        Text(label)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundColor(active ? .black : ConsoleTheme.ivory)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(active ? ConsoleTheme.amber : ConsoleTheme.elevated)
                                            .clipShape(RoundedRectangle(cornerRadius: 6))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            StudioSliderRow(
                                title: "Overall Reverb Mix",
                                paramID: 1086,
                                value: byteBinding(1086),
                                formatter: { "\(Int(Double($0) / 1.27))%" }
                            )
                        }
                    }

                    ConsoleCard(title: "Master Console Strip", subtitle: "Everyday Controls") {
                        VStack(spacing: 5) {
                            StudioSliderRow(
                                title: "Master Volume",
                                paramID: 1080,
                                value: byteBinding(1080),
                                formatter: { "\(Int(Double($0) / 1.27))%" }
                            )
                            StudioSliderRow(
                                title: "Organ Output Trim",
                                paramID: 1491,
                                value: byteBinding(1491),
                                formatter: { "\($0) / 127" }
                            )
                            StudioSliderRow(
                                title: "Tube Amp Overdrive",
                                paramID: 1081,
                                value: byteBinding(1081),
                                formatter: { "\(Int(Double($0) / 1.27))%" }
                            )
                            StudioSliderRow(
                                title: "AO-28 Tone Control",
                                paramID: 1087,
                                value: byteBinding(1087),
                                formatter: { $0 == 64 ? "Flat" : String(format: "%+d", $0 - 64) }
                            )
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
