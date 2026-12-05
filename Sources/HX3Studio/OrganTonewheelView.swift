import SwiftUI

struct OrganTonewheelView: View {
    @ObservedObject var store: HX3Store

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

    private func boolBinding(_ param: Int) -> Binding<Bool> {
        Binding(
            get: { store.boolVal(param) },
            set: { store.setBool(param, $0) }
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(alignment: .top, spacing: 16) {
                    // Tonewheel Generator Card
                    ConsoleCard(title: "Tonewheel Generator", subtitle: "Vintage Voicing & Character", badge: "Organ Model") {
                        VStack(spacing: 8) {
                            StudioPickerRow(
                                title: "Organ Model",
                                paramID: 1265,
                                options: HX3Catalog.organModels,
                                selection: intBinding(1265, max: HX3Catalog.organModels.count - 1)
                            )
                            StudioPickerRow(
                                title: "Capacitor Age / Tapering",
                                paramID: 1392,
                                options: HX3Catalog.taperings,
                                selection: intBinding(1392, max: HX3Catalog.taperings.count - 1),
                                help: "1955 = warm/mellow · 1961 = classic punch · Recapped = bright & crisp"
                            )
                            StudioPickerRow(
                                title: "Tonewheel Wave Set",
                                paramID: 1388,
                                options: HX3Catalog.waveSets,
                                selection: intBinding(1388, max: HX3Catalog.waveSets.count - 1)
                            )
                            StudioPickerRow(
                                title: "Tuning Spread",
                                paramID: 1385,
                                options: HX3Catalog.tuningSpreads,
                                selection: intBinding(1385, max: HX3Catalog.tuningSpreads.count - 1)
                            )
                            Divider().overlay(ConsoleTheme.border)
                            StudioSliderRow(
                                title: "Generator Leakage (Crosstalk)",
                                paramID: 1390,
                                value: byteBinding(1390),
                                maxVal: 7,
                                formatter: { $0 == 0 ? "Off" : "\($0) / 7" },
                                help: "Authentic electromagnetic bleed between adjacent tonewheels (4 = classic B3)"
                            )
                            StudioSliderRow(
                                title: "Mechanical Flutter",
                                paramID: 1389,
                                value: byteBinding(1389),
                                maxVal: 15,
                                formatter: { $0 == 0 ? "Off" : "\($0) / 15" }
                            )
                            StudioSliderRow(
                                title: "Master Pitch (A4)",
                                paramID: 1391,
                                value: byteBinding(1391),
                                maxVal: 15,
                                formatter: { "\(433 + $0) Hz" }
                            )
                            StudioSliderRow(
                                title: "Taper Multiplier",
                                paramID: 1387,
                                value: byteBinding(1387),
                                maxVal: 63,
                                formatter: { $0 == 32 ? "32 (Nom)" : "\($0)" }
                            )
                            StudioSliderRow(
                                title: "LC Filter Brightness",
                                paramID: 1393,
                                value: byteBinding(1393)
                            )
                        }
                    }

                    // Key Click, Contacts & Foldback + Percussion Setup
                    VStack(spacing: 16) {
                        ConsoleCard(title: "Key Click & Contacts", subtitle: "Busbar Mechanics", badge: "Organ Model") {
                            VStack(spacing: 8) {
                                StudioSliderRow(
                                    title: "Key Click Tone (Spring Flex)",
                                    paramID: 1360,
                                    value: byteBinding(1360),
                                    maxVal: 15,
                                    help: "Controls key click harmonic bite / frequency"
                                )
                                StudioSliderRow(
                                    title: "Key Click Length (Damping)",
                                    paramID: 1361,
                                    value: byteBinding(1361),
                                    maxVal: 15,
                                    help: "Shorter = snappy transient · Longer = gritty vintage contact bounce"
                                )
                                Divider().overlay(ConsoleTheme.border)
                                StudioToggleRow(
                                    title: "High Trigger (Early Key Action)",
                                    paramID: 1356,
                                    subtitle: "Fires organ on upper Fatar contact for authentic B-3 fast response",
                                    isOn: boolBinding(1356)
                                )
                                StudioToggleRow(
                                    title: "Upper Octave Foldback (B-3)",
                                    paramID: 1359,
                                    subtitle: "Folds top drawbars back one octave like a real Hammond console",
                                    isOn: boolBinding(1359)
                                )
                                StudioPickerRow(
                                    title: "16' Lowest Octave Foldback",
                                    paramID: 1358,
                                    options: HX3Catalog.foldback16Modes,
                                    selection: intBinding(1358, max: HX3Catalog.foldback16Modes.count - 1)
                                )
                            }
                        }

                        ConsoleCard(title: "Percussion Calibration", subtitle: "Level, Decay & B-3 Rules", badge: "Organ Model") {
                            VStack(spacing: 8) {
                                StudioSliderRow(title: "Normal Level", paramID: 1480, value: byteBinding(1480))
                                StudioSliderRow(title: "Soft Level", paramID: 1481, value: byteBinding(1481))
                                StudioSliderRow(title: "Fast Decay Time", paramID: 1483, value: byteBinding(1483))
                                StudioSliderRow(title: "Slow Decay Time", paramID: 1482, value: byteBinding(1482))
                                StudioSliderRow(
                                    title: "Drawbar Drop on Norm Perc",
                                    paramID: 1484,
                                    value: byteBinding(1484),
                                    help: "Volume attenuation applied to drawbars when Percussion = Normal"
                                )
                                StudioSliderRow(title: "Precharge Recovery Time", paramID: 1486, value: byteBinding(1486))
                                Divider().overlay(ConsoleTheme.border)
                                StudioToggleRow(
                                    title: "Cancel 1' Drawbar When Perc ON",
                                    paramID: 1357,
                                    subtitle: "Authentic B-3 behavior (1' busbar feeds the percussion circuit)",
                                    isOn: boolBinding(1357)
                                )
                                StudioToggleRow(
                                    title: "Percussion on Live Drawbars Only",
                                    paramID: 1362,
                                    subtitle: "Disable percussion on non-live voice presets (Voice > 0)",
                                    isOn: boolBinding(1362)
                                )
                            }
                        }
                    }
                }

                // Bottom Row: Scanner Vibrato Voicing + AO-28 Preamp & Balances
                HStack(alignment: .top, spacing: 16) {
                    ConsoleCard(title: "Scanner Vibrato / Chorus Voicing", subtitle: "Delay Line & Mix · Live A/B Presets", badge: "Organ Model") {
                        VStack(spacing: 8) {
                            // Instant live RAM A/B presets (audition while holding chords!)
                            HStack(spacing: 6) {
                                ForEach(HX3Catalog.vibratoPresets) { preset in
                                    if preset.shortName == "Abel B3 Match" {
                                        Button(preset.shortName) {
                                            store.setParamsBatch(preset.pairs)
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .tint(ConsoleTheme.amber)
                                        .controlSize(.small)
                                    } else {
                                        Button(preset.shortName) {
                                            store.setParamsBatch(preset.pairs)
                                        }
                                        .buttonStyle(.bordered)
                                        .controlSize(.small)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Divider().overlay(ConsoleTheme.border)

                            StudioSliderRow(title: "Scanner Speed (~6.88 Hz = 82)", paramID: 1326, value: byteBinding(1326))
                            HStack(spacing: 12) {
                                StudioSliderRow(title: "Pre-Emphasis", paramID: 1320, value: byteBinding(1320))
                                StudioSliderRow(title: "Pre-Emph HP Freq", paramID: 1334, value: byteBinding(1334))
                            }
                            HStack(spacing: 12) {
                                StudioSliderRow(title: "LC Age / AM", paramID: 1321, value: byteBinding(1321))
                                StudioSliderRow(title: "LC Cutoff Freq", paramID: 1324, value: byteBinding(1324))
                            }
                            HStack(spacing: 12) {
                                StudioSliderRow(title: "LC Feedback", paramID: 1322, value: byteBinding(1322))
                                StudioSliderRow(title: "LC Reflection", paramID: 1323, value: byteBinding(1323))
                            }
                            HStack(spacing: 12) {
                                StudioSliderRow(title: "Chorus Dry", paramID: 1327, value: byteBinding(1327))
                                StudioSliderRow(title: "Chorus Wet", paramID: 1328, value: byteBinding(1328))
                            }
                            HStack(spacing: 12) {
                                StudioSliderRow(title: "V1 / C1", paramID: 1329, value: byteBinding(1329))
                                StudioSliderRow(title: "V2 / C2", paramID: 1330, value: byteBinding(1330))
                                StudioSliderRow(title: "V3 / C3", paramID: 1331, value: byteBinding(1331))
                            }
                            HStack(spacing: 12) {
                                StudioSliderRow(title: "Chorus Enhance", paramID: 1332, value: byteBinding(1332))
                                StudioSliderRow(title: "Segment Flutter", paramID: 1333, value: byteBinding(1333))
                                StudioSliderRow(title: "LC Shelving", paramID: 1325, value: byteBinding(1325))
                            }
                        }
                    }

                    ConsoleCard(title: "AO-28 Preamp & Manual Balances", subtitle: "Expression & Gain Staging", badge: "Organ Model") {
                        VStack(spacing: 6) {
                            StudioPickerRow(
                                title: "Swell Pedal EQ Curve",
                                paramID: 1384,
                                options: HX3Catalog.swellTypes,
                                selection: intBinding(1384, max: HX3Catalog.swellTypes.count - 1)
                            )
                            StudioSliderRow(title: "AO-28 Tone Control", paramID: 1087, value: byteBinding(1087))
                            StudioSliderRow(title: "AO-28 Output Trim Cap", paramID: 1088, value: byteBinding(1088), help: "Level sent from AO-28 into Leslie tube amp")
                            StudioSliderRow(title: "AO-28 Tube Age (Triode Warmth)", paramID: 1090, value: byteBinding(1090))
                            StudioSliderRow(title: "Minimum Swell Volume (Heel Down)", paramID: 1089, value: byteBinding(1089), maxVal: 50)
                            Divider().overlay(ConsoleTheme.border)
                            StudioSliderRow(title: "Upper Manual Level", paramID: 1082, value: byteBinding(1082))
                            StudioSliderRow(title: "Lower Manual Level", paramID: 1083, value: byteBinding(1083))
                            StudioSliderRow(title: "Pedalboard Level", paramID: 1084, value: byteBinding(1084))
                            StudioSliderRow(title: "Percussion / Dry Bus Level", paramID: 1085, value: byteBinding(1085))
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
