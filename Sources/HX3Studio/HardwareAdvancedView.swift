import SwiftUI

struct HardwareAdvancedView: View {
    @ObservedObject var store: HX3Store
    @State private var searchQuery: String = ""
    @State private var directParamText: String = "1353"
    @State private var directValueText: String = ""
    @State private var presetSaveSlot: Int = 1
    @State private var presetSaveName: String = "My Jazz B3"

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

    private var filteredParams: [HX3ParamMeta] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return Array(HX3Catalog.allParameters.prefix(40)) }
        return HX3Catalog.allParameters.filter { meta in
            String(meta.id).contains(q) ||
            meta.name.lowercased().contains(q) ||
            meta.group.lowercased().contains(q)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Row 1: Hardware Calibration + Foot Switch & Config Bits
                HStack(alignment: .top, spacing: 16) {
                    ConsoleCard(title: "Drawbars, Pots & Panel Calibration", subtitle: "System Inits", badge: "Permanent EEPROM") {
                        VStack(spacing: 8) {
                            StudioSliderRow(
                                title: "Drawbar ADC Hysteresis (Anti-Jitter)",
                                paramID: 1508,
                                value: byteBinding(1508),
                                maxVal: 31,
                                help: "Recommended 4 on custom organs to eliminate stray MIDI CC flicker"
                            )
                            StudioSliderRow(
                                title: "Drawbar ADC Scaling",
                                paramID: 1507,
                                value: byteBinding(1507),
                                formatter: { "\($0)%" },
                                help: "100% nominal; raise slightly if drawbars stop short of 127"
                            )
                            Divider().overlay(ConsoleTheme.border)
                            StudioPickerRow(
                                title: "Vibrato Knob Hardware",
                                paramID: 1497,
                                options: HX3Catalog.vibKnobModes,
                                selection: intBinding(1497, max: HX3Catalog.vibKnobModes.count - 1)
                            )
                            StudioPickerRow(
                                title: "ADC Drawbar Bus Mode",
                                paramID: 1503,
                                options: HX3Catalog.adcConfigs,
                                selection: intBinding(1503, max: HX3Catalog.adcConfigs.count - 1)
                            )
                            StudioPickerRow(
                                title: "Pedal Drawbar Setup",
                                paramID: 1506,
                                options: HX3Catalog.pedalDBConfigs,
                                selection: intBinding(1506, max: HX3Catalog.pedalDBConfigs.count - 1)
                            )
                            StudioPickerRow(
                                title: "HX3 Device Type",
                                paramID: 1509,
                                options: HX3Catalog.deviceTypes,
                                selection: intBinding(1509, max: HX3Catalog.deviceTypes.count - 1)
                            )
                        }
                    }

                    VStack(spacing: 16) {
                        ConsoleCard(title: "Rotary Footswitch & Options", subtitle: "Hardware Behavior", badge: "#1501 / #1502") {
                            VStack(spacing: 6) {
                                StudioToggleRow(
                                    title: "Latching Rotary Footswitch",
                                    paramID: 1502,
                                    subtitle: "ON = Latching / Halfmoon · OFF = Momentary pedal",
                                    isOn: Binding(get: { store.bitVal(1502, bit: 0) }, set: { store.setBit(1502, bit: 0, enabled: $0) })
                                )
                                StudioToggleRow(
                                    title: "Halfmoon Switch (Slow / Stop / Fast)",
                                    subtitle: "Requires Latching Rotary Footswitch ON",
                                    isOn: Binding(get: { store.bitVal(1502, bit: 1) }, set: { store.setBit(1502, bit: 1, enabled: $0) })
                                )
                                StudioToggleRow(
                                    title: "Swap Slow / Fast Jack Inputs",
                                    isOn: Binding(get: { store.bitVal(1502, bit: 5) }, set: { store.setBit(1502, bit: 5, enabled: $0) })
                                )
                                Divider().overlay(ConsoleTheme.border)
                                StudioToggleRow(
                                    title: "Pedal Routed Through Lower Vibrato (B-3)",
                                    paramID: 1501,
                                    isOn: Binding(get: { store.bitVal(1501, bit: 4) }, set: { store.setBit(1501, bit: 4, enabled: $0) })
                                )
                                StudioToggleRow(
                                    title: "Audio Taper Potentiometers",
                                    isOn: Binding(get: { store.bitVal(1501, bit: 5) }, set: { store.setBit(1501, bit: 5, enabled: $0) })
                                )
                                StudioToggleRow(
                                    title: "Tube Drive Volume Compensation",
                                    isOn: Binding(get: { store.bitVal(1501, bit: 2) }, set: { store.setBit(1501, bit: 2, enabled: $0) })
                                )
                            }
                        }

                        ConsoleCard(title: "Presets & Full Backup", subtitle: "Safety & Recall") {
                            VStack(spacing: 10) {
                                HStack(spacing: 8) {
                                    Picker("Preset", selection: $presetSaveSlot) {
                                        ForEach(0..<16, id: \.self) { slot in
                                            Text("#\(slot): \(store.presetNames[slot] ?? "Preset \(slot)")").tag(slot)
                                        }
                                    }
                                    .labelsHidden()
                                    .frame(maxWidth: .infinity)

                                    Button("Recall") {
                                        store.recallCommonPreset(slot: presetSaveSlot)
                                    }
                                    .buttonStyle(.bordered)
                                }

                                HStack(spacing: 8) {
                                    TextField("Preset name (slots 1..99)", text: $presetSaveName)
                                        .textFieldStyle(.roundedBorder)
                                        .disabled(presetSaveSlot == 0)
                                    Button("Save to #\(presetSaveSlot)") {
                                        Task { await store.saveCommonPreset(slot: presetSaveSlot, name: presetSaveName) }
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(ConsoleTheme.amber)
                                    .disabled(!store.isConnected || store.isSaving)
                                }

                                Divider().overlay(ConsoleTheme.border)

                                HStack(spacing: 10) {
                                    Button {
                                        Task { await store.exportJSONBackup() }
                                    } label: {
                                        Label("Export Full JSON Backup", systemImage: "square.and.arrow.down")
                                    }
                                    .buttonStyle(.bordered)

                                    Button {
                                        Task { await store.importJSONBackup(commitToEEPROM: false) }
                                    } label: {
                                        Label("Restore JSON to RAM", systemImage: "square.and.arrow.up")
                                    }
                                    .buttonStyle(.bordered)
                                }

                                Divider().overlay(ConsoleTheme.border)

                                VStack(alignment: .leading, spacing: 6) {
                                    Text("SAFE SOUND-ONLY .INI IMPORTER")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                        .foregroundColor(ConsoleTheme.amber)
                                    Text("Load any HX3 Manager .ini (e.g. Abel Boquera B3 Match) without overwriting your hardware pots, switches, MIDI CC Set or Split.")
                                        .font(.system(size: 10.5))
                                        .foregroundColor(ConsoleTheme.muted)
                                    HStack(spacing: 8) {
                                        Button {
                                            Task { await store.importHX3SoundINI(commitPermanently: false) }
                                        } label: {
                                            Label("Audition .ini in RAM", systemImage: "waveform")
                                        }
                                        .buttonStyle(.bordered)

                                        Button {
                                            Task { await store.importHX3SoundINI(commitPermanently: true) }
                                        } label: {
                                            Label("Import .ini & Save", systemImage: "checkmark.seal.fill")
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .tint(ConsoleTheme.amber)
                                        .disabled(!store.isConnected || store.isSaving)
                                    }
                                }
                            }
                        }
                    }
                }

                // Row 1.5: Front-Panel Analog Pots (#5009..#5011 UPR & #5021..#5023 LWR) + optional MPX Bus (#5024..#5031)
                ConsoleCard(title: "Front-Panel Analog Potentiometers", subtitle: "Quick Reassign (Volume, Drive, Reverb, Tone, Pedal Drawbars)", badge: "#5009..#5011 · #5021..#5023") {
                    VStack(alignment: .leading, spacing: 12) {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 10) {
                            ForEach([
                                (5009, "Pot 1 (#5009 · UPR 10)"),
                                (5010, "Pot 2 (#5010 · UPR 11)"),
                                (5011, "Pot 3 (#5011 · UPR 12)"),
                                (5021, "Pot 4 (#5021 · LWR 10)"),
                                (5022, "Pot 5 (#5022 · LWR 11)"),
                                (5023, "Pot 6 (#5023 · LWR 12)")
                            ], id: \.0) { paramID, label in
                                let code = store.intVal(paramID)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(label)
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(ConsoleTheme.amber)
                                    Menu {
                                        ForEach(HX3Catalog.commonAnalogPotChoices, id: \.0) { optCode, optLabel in
                                            Button(optLabel) {
                                                store.setParam(paramID, value: UInt8(clamping: optCode), immediate: true)
                                            }
                                        }
                                    } label: {
                                        HStack {
                                            Text(HX3Catalog.analogPotLabel(for: code))
                                                .font(.system(size: 11))
                                                .foregroundColor((code == 254 || code == 255) ? ConsoleTheme.muted : ConsoleTheme.ivory)
                                                .lineLimit(1)
                                            Spacer()
                                            Image(systemName: "chevron.up.chevron.down")
                                                .font(.system(size: 9))
                                                .foregroundColor(ConsoleTheme.muted)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(ConsoleTheme.elevated)
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    }
                                    .menuStyle(.borderlessButton)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }

                        DisclosureGroup("MPX Bus Analog Control Inputs (#5024..#5031)") {
                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 8) {
                                ForEach(0..<8, id: \.self) { idx in
                                    let paramID = 5024 + idx
                                    let code = store.intVal(paramID)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("MPX \(idx) (#\(paramID))")
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundColor(ConsoleTheme.muted)
                                        Menu {
                                            ForEach(HX3Catalog.commonAnalogPotChoices, id: \.0) { optCode, optLabel in
                                                Button(optLabel) {
                                                    store.setParam(paramID, value: UInt8(clamping: optCode), immediate: true)
                                                }
                                            }
                                        } label: {
                                            HStack {
                                                Text(HX3Catalog.analogPotLabel(for: code))
                                                    .font(.system(size: 10.5))
                                                    .foregroundColor((code == 254 || code == 255) ? ConsoleTheme.muted : ConsoleTheme.ivory)
                                                    .lineLimit(1)
                                                Spacer()
                                                Image(systemName: "chevron.up.chevron.down")
                                                    .font(.system(size: 8.5))
                                                    .foregroundColor(ConsoleTheme.muted)
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 5)
                                            .background(ConsoleTheme.elevated)
                                            .clipShape(RoundedRectangle(cornerRadius: 6))
                                        }
                                        .menuStyle(.borderlessButton)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            }
                            .padding(.top, 8)
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(ConsoleTheme.ivory)
                    }
                }

                // Row 2: Onboard Panel16 Physical Switches (16 inputs: #5132..#5147 & #5232..#5247)
                ConsoleCard(title: "Onboard Panel16 Physical Switches", subtitle: "Assign Function, Toggle vs Momentary, or Disable Faulty Switches", badge: "#5132..#5147 / #5232..#5247") {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 8) {
                        ForEach(0..<16, id: \.self) { idx in
                            let assignParam = 5132 + idx
                            let modeParam = 5232 + idx
                            let code = store.intVal(assignParam)
                            let isToggle = store.boolVal(modeParam)

                            HStack(spacing: 8) {
                                Text("SW \(idx)")
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(code == 254 ? ConsoleTheme.muted : ConsoleTheme.amber)
                                    .frame(width: 40, alignment: .leading)

                                Menu {
                                    ForEach(HX3Catalog.commonButtonChoices, id: \.0) { optCode, optLabel in
                                        Button(optLabel) {
                                            store.setParam(assignParam, value: UInt8(clamping: optCode), immediate: true)
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(HX3Catalog.buttonAssignLabel(for: code))
                                            .font(.system(size: 11))
                                            .foregroundColor(code == 254 ? ConsoleTheme.muted : ConsoleTheme.ivory)
                                            .lineLimit(1)
                                        Spacer()
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.system(size: 9))
                                            .foregroundColor(ConsoleTheme.muted)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(ConsoleTheme.elevated)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                                .menuStyle(.borderlessButton)

                                Button {
                                    store.setBool(modeParam, !isToggle)
                                } label: {
                                    Text(isToggle ? "TOGGLE" : "MOMENT")
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(isToggle ? .black : ConsoleTheme.ivory)
                                        .frame(width: 58)
                                        .padding(.vertical, 4)
                                        .background(isToggle ? ConsoleTheme.teal : ConsoleTheme.elevated)
                                        .clipShape(RoundedRectangle(cornerRadius: 5))
                                }
                                .buttonStyle(.plain)
                                .help("Click to switch between Latching Toggle (ON) and Momentary Pushbutton (OFF)")
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.22))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }

                // Row 3: Power-User Parameter Search & Direct #Param Inspector
                ConsoleCard(title: "Advanced Parameter Inspector", subtitle: "Search any HX3.5 parameter by #number or name") {
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            TextField("Search catalog (e.g. split, 1370, percussion, 1508...)", text: $searchQuery)
                                .textFieldStyle(.roundedBorder)

                            Divider().frame(height: 20)

                            Text("Direct #:")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(ConsoleTheme.muted)
                            TextField("#", text: $directParamText)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 64)
                            Button("Read") {
                                if let p = Int(directParamText.trimmingCharacters(in: .whitespaces)) {
                                    Task {
                                        if let v = await store.readSingleArbitraryParam(p) {
                                            directValueText = "\(v)"
                                        }
                                    }
                                }
                            }
                            .buttonStyle(.bordered)
                            TextField("Val", text: $directValueText)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 54)
                            Button("Set RAM") {
                                if let p = Int(directParamText.trimmingCharacters(in: .whitespaces)),
                                   let v = Int(directValueText.trimmingCharacters(in: .whitespaces)),
                                   (0...255).contains(v) {
                                    store.setParam(p, value: UInt8(v), immediate: true)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(ConsoleTheme.amber)
                        }

                        VStack(spacing: 4) {
                            ForEach(filteredParams.prefix(25)) { meta in
                                let curVal = store.intVal(meta.id)
                                let isDirty = store.dirtyParams.contains(meta.id)
                                HStack(spacing: 10) {
                                    Text("#\(meta.id)")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundColor(isDirty ? ConsoleTheme.amber : ConsoleTheme.muted)
                                        .frame(width: 52, alignment: .leading)
                                    Text(meta.name)
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundColor(ConsoleTheme.ivory)
                                    Spacer()
                                    Text(meta.group)
                                        .font(.system(size: 10))
                                        .foregroundColor(ConsoleTheme.muted)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(ConsoleTheme.elevated)
                                        .clipShape(Capsule())
                                    Text("\(curVal)")
                                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(ConsoleTheme.amber)
                                        .frame(width: 36, alignment: .trailing)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.black.opacity(0.20))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
