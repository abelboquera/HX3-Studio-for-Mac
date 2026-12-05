import SwiftUI

struct RotaryAmpView: View {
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

    private func tubeLabel(_ v: Int) -> String {
        let names = ["Old 6550", "Warm 6550", "6550 Std", "6550 Crisp", "KT88", "6L6", "EL34 Warm", "New EL34"]
        return names[max(0, min(names.count - 1, v))]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Top: Cabinet Selection & Live Transport + Tube Amp
                HStack(alignment: .top, spacing: 16) {
                    ConsoleCard(title: "Leslie Cabinet & Transport", subtitle: "Model & Routing", badge: "Rotary Model") {
                        VStack(spacing: 10) {
                            StudioPickerRow(
                                title: "Rotary Speaker Model",
                                paramID: 1266,
                                options: HX3Catalog.rotaryModels,
                                selection: intBinding(1266, max: HX3Catalog.rotaryModels.count - 1)
                            )

                            HStack(spacing: 8) {
                                RockerTabView(title: "Motor", onLabel: "RUN", offLabel: "BRAKE", isOn: boolBinding(1134), accent: ConsoleTheme.green)
                                RockerTabView(title: "Speed", onLabel: "FAST", offLabel: "SLOW", isOn: boolBinding(1135), accent: ConsoleTheme.amber)
                                RockerTabView(title: "Rotary Sim", onLabel: "BYPASS", offLabel: "ACTIVE", isOn: boolBinding(1137), accent: ConsoleTheme.red)
                                RockerTabView(title: "Tube Amp", onLabel: "BYPASS", offLabel: "ACTIVE", isOn: boolBinding(1136), accent: ConsoleTheme.red)
                            }

                            Divider().overlay(ConsoleTheme.border)
                            StudioToggleRow(
                                title: "Horn FIR Cabinet Filter",
                                paramID: 2128,
                                subtitle: "Authentic wooden horn frequency response (off = linear horn)",
                                isOn: boolBinding(2128)
                            )
                            StudioToggleRow(
                                title: "Pedal Rotary Bypass (Separate Bass)",
                                paramID: 1142,
                                subtitle: "Route pedalboard dry to extension output",
                                isOn: boolBinding(1142)
                            )
                        }
                    }

                    ConsoleCard(title: "Tube Power Amplifier", subtitle: "Push-Pull 6550 / EL34 Stage", badge: "Rotary Model") {
                        VStack(spacing: 8) {
                            StudioSliderRow(
                                title: "Tube Amp Overdrive (Gain)",
                                paramID: 1081,
                                value: byteBinding(1081),
                                formatter: { "\(Int(Double($0) / 1.27))%" },
                                help: "Controls tube saturation and grit before the rotary horns"
                            )
                            StudioSliderRow(
                                title: "Rotary Sim Input Level",
                                paramID: 2104,
                                value: byteBinding(2104),
                                maxVal: 255
                            )
                            Divider().overlay(ConsoleTheme.border)
                            StudioSliderRow(
                                title: "Push Tube A Character",
                                paramID: 1460,
                                value: byteBinding(1460),
                                maxVal: 7,
                                formatter: tubeLabel,
                                help: "Upper half of push-pull output stage — offset A vs B for asymmetric vintage grit"
                            )
                            StudioSliderRow(
                                title: "Pull Tube B Character",
                                paramID: 1461,
                                value: byteBinding(1461),
                                maxVal: 7,
                                formatter: tubeLabel
                            )
                        }
                    }
                }

                // Middle: Horn & Bass Rotor Speeds + Ramp Inertia
                HStack(alignment: .top, spacing: 16) {
                    ConsoleCard(title: "Treble Horn Mechanics", subtitle: "Speed & Belt Inertia", badge: "Rotary Model") {
                        VStack(spacing: 6) {
                            StudioSliderRow(title: "Horn Slow Speed (Chorale)", paramID: 1448, value: byteBinding(1448))
                            StudioSliderRow(title: "Horn Fast Speed (Tremolo)", paramID: 1450, value: byteBinding(1450))
                            StudioSliderRow(title: "Horn Ramp Up (Acceleration)", paramID: 1452, value: byteBinding(1452))
                            StudioSliderRow(title: "Horn Ramp Down (Deceleration)", paramID: 1454, value: byteBinding(1454))
                        }
                    }

                    ConsoleCard(title: "Bass Rotor Mechanics", subtitle: "Drum Weight & Inertia", badge: "Rotary Model") {
                        VStack(spacing: 6) {
                            StudioSliderRow(title: "Bass Rotor Slow Speed", paramID: 1449, value: byteBinding(1449))
                            StudioSliderRow(title: "Bass Rotor Fast Speed", paramID: 1451, value: byteBinding(1451))
                            StudioSliderRow(title: "Bass Rotor Ramp Up", paramID: 1453, value: byteBinding(1453))
                            StudioSliderRow(title: "Bass Rotor Ramp Down", paramID: 1455, value: byteBinding(1455))
                        }
                    }
                }

                // Bottom: Miking, Room Acoustics & Balance
                ConsoleCard(title: "Miking, Crossover & Room Acoustics", subtitle: "Stereo Image & Cabinet Balance", badge: "Rotary Model") {
                    HStack(alignment: .top, spacing: 24) {
                        VStack(spacing: 6) {
                            StudioSliderRow(
                                title: "Horn / Rotor Balance",
                                paramID: 1458,
                                value: byteBinding(1458),
                                formatter: { $0 == 64 ? "Center" : ($0 < 64 ? "Bass +\(64 - $0)" : "Horn +\($0 - 64)") }
                            )
                            StudioSliderRow(title: "Horn Level", paramID: 2105, value: byteBinding(2105), maxVal: 255)
                            StudioSliderRow(title: "Bass Rotor Level", paramID: 2106, value: byteBinding(2106), maxVal: 255)
                            StudioSliderRow(
                                title: "Crossover Frequency",
                                paramID: 2109,
                                value: byteBinding(2109),
                                formatter: { "\(Int(Double($0) * 16.0)) Hz" },
                                help: "Classic Leslie 122 passive crossover = 800 Hz (value 50)"
                            )
                        }

                        VStack(spacing: 6) {
                            StudioSliderRow(title: "Stereo Mic Spread", paramID: 1457, value: byteBinding(1457))
                            StudioSliderRow(title: "Speaker Throb (Doppler AM)", paramID: 1456, value: byteBinding(1456))
                            StudioSliderRow(title: "Near Cabinet Reflections", paramID: 2107, value: byteBinding(2107), maxVal: 255)
                            StudioSliderRow(title: "Far Room Reflections", paramID: 2108, value: byteBinding(2108), maxVal: 255)
                            StudioSliderRow(
                                title: "Room Initial Delay",
                                paramID: 2111,
                                value: byteBinding(2111),
                                maxVal: 255,
                                formatter: { String(format: "%.1f ms", Double($0) * 10.0 / 64.0) }
                            )
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
