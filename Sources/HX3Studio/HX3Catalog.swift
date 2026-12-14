import Foundation

enum HX3StorageScope: String, Codable {
    case preset        // Saved in Common Preset (#900) & Startup Preset 0
    case organModel    // Saved in Organ Model (#908)
    case rotaryModel   // Saved in Rotary Model (#909)
    case eepromDefault // Saved via WEN=1 -> write -> WEN=0 -> 906=1
    case systemInit    // Saved in Permanent System Inits via WEN=1 + 906=1
    case hardwareRemap // 5000..5295 saved via WEN=1 + 906=1
}

enum HX3ControlKind: String {
    case slider
    case toggle
    case dropdown
    case numeric
    case bits
}

struct HX3ParamMeta: Identifiable {
    let id: Int
    let name: String
    let group: String
    let maxValue: Int
    let kind: HX3ControlKind
    let scope: HX3StorageScope
    let help: String
    let options: [String]?

    init(
        _ id: Int,
        _ name: String,
        group: String,
        max: Int = 127,
        kind: HX3ControlKind = .slider,
        scope: HX3StorageScope = .eepromDefault,
        help: String = "",
        options: [String]? = nil
    ) {
        self.id = id
        self.name = name
        self.group = group
        self.maxValue = max
        self.kind = kind
        self.scope = scope
        self.help = help
        self.options = options
    }
}

enum HX3Catalog {
    // MARK: - Dropdown Option Lists (verified against HX35_DropDowns.hxd v5.840)

    static let organModels: [String] = [
        "0: B3 Standard",
        "1: B3 Old",
        "2: B3 Recapped",
        "3: M100 / M3",
        "4: H100 (12 DBs)",
        "5: Böhm 2000",
        "6: Böhm CnT/L",
        "7: Wersi Space",
        "8: Wersi Sacral",
        "9: Farfisa Combo",
        "10: Vox Continental",
        "11: Custom 1",
        "12: Custom 2",
        "13: Custom 3",
        "14: Custom 4",
        "15: Custom 5"
    ]

    static let rotaryModels: [String] = [
        "0: 122 Std (Small Room)",
        "1: 122 Std (Large Room)",
        "2: 122 Old (Small Room)",
        "3: 122 Old (Large Room)",
        "4: 147 (Small Room)",
        "5: 147 (Large Room)",
        "6: 760 (Small Room)",
        "7: 760 (Large Room)",
        "8: SpaceSound",
        "9: Sharma 2001",
        "10: Vibratone",
        "11: Dynacord 100",
        "12: CLS-222",
        "13: Custom 1",
        "14: Custom 2",
        "15: Custom 3"
    ]

    static let splitModes: [String] = [
        "Pedal to Lower",
        "Lower to Upper",
        "Pedal to Upper",
        "Lower to Upper (+1 Oct)",
        "Lower to Upper (+2 Oct)",
        "Add Pedal to Lower"
    ]

    static let foldback16Modes: [String] = [
        "Foldback to 8'",
        "No Foldback (Full 16')",
        "Foldback to Muted 8' (B3)",
        "No Foldback, Muted 16'"
    ]

    static let swellTypes: [String] = [
        "Hammond AO-28 EQ",
        "Böhm / Conn / Wersi EQ",
        "Linear Response",
        "Test Swell Params"
    ]

    static let tuningSpreads: [String] = [
        "Hammond Tonewheel Spread",
        "Equal Temperament (TOS)",
        "Single Note Random",
        "Detuned Single Note"
    ]

    static let waveSets: [String] = [
        "TWG 25% k2 (Warm)",
        "TWG 28% k2 (B3 Std)",
        "TWG 35% k2 (Rich)",
        "TWG 38% k2 (Gritty)",
        "Pure Sine (2% THD)",
        "Soft Sawtooth",
        "Filtered Square 1",
        "Filtered Square 2"
    ]

    static let taperings: [String] = [
        "B3 1955",
        "B3 1961",
        "B3 1972",
        "B3 Recapped",
        "M100 (Linear)",
        "Enhanced",
        "Brilliant",
        "Sharp"
    ]

    static let midiChannels: [String] = (1...13).map { ch in
        "Ch \(ch) (U), \(ch + 1) (L), \(ch + 2) (P)"
    }

    static let midiOptions: [String] = [
        "Local Out (Normal)",
        "MIDI IN 1 Thru",
        "MIDI IN 2 Thru",
        "USB Thru"
    ]

    static let midiCCSets: [String] = [
        "0: NI B4 / d3c",
        "1: Hammond XK Series",
        "2: Hammond SK Series",
        "3: Versatile",
        "4: Nord C1 / C2",
        "5: Voce Drawbar",
        "6: KeyB / Duo",
        "7: Hamichord / Mojo",
        "8: HX3.5 Touchpad",
        "9: Custom 1",
        "10: Custom 2"
    ]

    static let reverbAlgorithms: [String] = [
        "0: Off",
        "1: Short Room",
        "2: Room A",
        "3: Room B",
        "4: Small Hall A (noGM)",
        "5: Small Hall B (noGM)",
        "6: Large Hall A (noGM)",
        "7: Large Hall B (noGM)",
        "8: Short Plate (noGM)",
        "9: Vocal Plate (noGM)"
    ]

    static let vibKnobModes: [String] = [
        "0: Hardware Rotary Switch",
        "1: 3 Toggle Buttons",
        "2: 4 Radio Buttons (Expander)",
        "3: 6 Radio Buttons (V1..C3)"
    ]

    static let adcConfigs: [String] = [
        "0: ADC Off / Böhm Module",
        "1: Swell Only (MIDI Expander)",
        "2: DB9/12 Legacy Board",
        "3: DBX/PTX (MPX Bus)",
        "4: Single Drawbar Set (XB2)",
        "5: Single DB Autoswitch"
    ]

    static let pedalDBConfigs: [String] = [
        "0: 2 Pedal Drawbars (B3)",
        "1: 4 Pedal Drawbars (H100)",
        "2: 12 Pedal Drawbars (Custom)"
    ]

    static let deviceTypes: [String] = [
        "0: Default",
        "1: MIDI Expander Plexi",
        "2: MIDI Expander Pro",
        "3: Custom Organ (Fatar)",
        "4: Custom Organ (Scan61)",
        "5: UHL Instruments",
        "6: MAG Organs",
        "7: Böhm Sempra",
        "8: XB-2 Kit",
        "9: Other"
    ]

    static let vibratoPositions: [String] = ["V1", "C1", "V2", "C2", "V3", "C3"]

    static let drawbarLabels: [String] = ["16'", "5⅓'", "8'", "4'", "2⅔'", "2'", "1⅗'", "1⅓'", "1'"]

    /// Button assignment labels for Panel16 inputs (#5132..#5147)
    static let buttonAssignNames: [Int: String] = [
        0: "Perc ON",
        1: "Perc SOFT",
        2: "Perc FAST",
        3: "Perc THIRD",
        4: "Vibrato Upper ON",
        5: "Vibrato Lower ON",
        6: "Leslie RUN",
        7: "Leslie FAST",
        8: "Tube Amp Bypass",
        9: "Rotary Bypass",
        10: "PhR Upper ON",
        11: "PhR Lower ON",
        12: "Reverb 1",
        13: "Reverb 2",
        14: "Separate Pedal",
        15: "Keyboard Split ON",
        16: "PhR Mode W/B",
        17: "PhR Ensemble",
        18: "PhR Celeste",
        19: "PhR Fading",
        24: "H100 Mode",
        31: "EQ Bypass",
        46: "Octave Down Upper",
        47: "Octave Down Lower",
        90: "Single DB U/L/P Toggle",
        100: "Common Presets",
        101: "Upper Voices",
        102: "Lower Voices",
        103: "Pedal Voices",
        112: "Organ Model",
        113: "Rotary Model",
        120: "Upper Cancel",
        121: "Lower Cancel",
        254: "Disabled (Not Assigned)",
        255: "End of Table"
    ]

    static let commonButtonChoices: [(Int, String)] = [
        (0, "0: Perc ON"),
        (1, "1: Perc SOFT"),
        (2, "2: Perc FAST"),
        (3, "3: Perc THIRD"),
        (4, "4: Vibrato Upper ON"),
        (5, "5: Vibrato Lower ON"),
        (6, "6: Leslie RUN"),
        (7, "7: Leslie FAST"),
        (8, "8: Tube Amp Bypass"),
        (9, "9: Rotary Bypass"),
        (12, "12: Reverb 1"),
        (13, "13: Reverb 2"),
        (14, "14: Separate Pedal"),
        (15, "15: Keyboard Split ON"),
        (31, "31: EQ Bypass"),
        (46, "46: Octave Down Upper"),
        (47, "47: Octave Down Lower"),
        (254, "254: Disabled (Software Control)"),
        (255, "255: End of Table")
    ]

    static func buttonAssignLabel(for code: Int) -> String {
        buttonAssignNames[code] ?? "Function #\(code)"
    }

    static func noteNameForKeyIndex(_ keyIndex: Int) -> String {
        // HX3 61-key manual: 0 = C1 (MIDI 36) ... 60 = C6 (MIDI 96)
        let names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        let clamped = max(0, min(63, keyIndex))
        let note = names[clamped % 12]
        let octave = (clamped / 12) + 1
        return "\(note)\(octave)"
    }

    /// Classic Hammond registration presets for Upper / Lower drawbars (0..8 scale -> 0..127)
    struct Registration: Identifiable {
        let id = UUID()
        let name: String
        let digits: [Int] // 9 values in 0..8
    }

    static let upperRegistrations: [Registration] = [
        Registration(name: "888 Jimmy Smith", digits: [8, 8, 8, 0, 0, 0, 0, 0, 0]),
        Registration(name: "888000008 Jazz", digits: [8, 8, 8, 0, 0, 0, 0, 0, 8]),
        Registration(name: "800000008 Gospel", digits: [8, 0, 0, 0, 0, 0, 0, 0, 8]),
        Registration(name: "888888888 Full", digits: [8, 8, 8, 8, 8, 8, 8, 8, 8]),
        Registration(name: "848000000 Comp", digits: [8, 4, 8, 0, 0, 0, 0, 0, 0]),
        Registration(name: "008800000 Flute", digits: [0, 0, 8, 8, 0, 0, 0, 0, 0]),
        Registration(name: "888534334 Rock", digits: [8, 8, 8, 5, 3, 4, 3, 3, 4]),
        Registration(name: "000000000 Clear", digits: [0, 0, 0, 0, 0, 0, 0, 0, 0])
    ]

    static let lowerRegistrations: [Registration] = [
        Registration(name: "838000000 Walk", digits: [8, 3, 8, 0, 0, 0, 0, 0, 0]),
        Registration(name: "848000000 Comp", digits: [8, 4, 8, 0, 0, 0, 0, 0, 0]),
        Registration(name: "008400000 Soft", digits: [0, 0, 8, 4, 0, 0, 0, 0, 0]),
        Registration(name: "888000000 Fat", digits: [8, 8, 8, 0, 0, 0, 0, 0, 0]),
        Registration(name: "000000000 Clear", digits: [0, 0, 0, 0, 0, 0, 0, 0, 0])
    ]

    /// Convert Hammond 0..8 drawbar digit to HX3 0..127 byte
    static func digitToMIDI(_ digit: Int) -> UInt8 {
        let table: [UInt8] = [0, 16, 32, 48, 64, 80, 96, 112, 127]
        return table[max(0, min(8, digit))]
    }

    /// Convert HX3 0..127 byte to nearest Hammond 0..8 digit
    static func midiToDigit(_ value: UInt8) -> Int {
        Int((Double(value) / 127.0 * 8.0).rounded())
    }

    // MARK: - Complete Curated Parameter Catalog (for Searchable Inspector & Metadata)

    static let allParameters: [HX3ParamMeta] = {
        var list: [HX3ParamMeta] = []

        // Upper Drawbars 1000..1008
        for i in 0..<9 {
            list.append(HX3ParamMeta(1000 + i, "Upper Drawbar \(drawbarLabels[i])", group: "Drawbars", max: 127, kind: .slider, scope: .preset, help: "Upper manual drawbar \(drawbarLabels[i])"))
        }
        // Lower Drawbars 1016..1024
        for i in 0..<9 {
            list.append(HX3ParamMeta(1016 + i, "Lower Drawbar \(drawbarLabels[i])", group: "Drawbars", max: 127, kind: .slider, scope: .preset, help: "Lower manual drawbar \(drawbarLabels[i])"))
        }
        // Pedal Drawbars 1032, 1034, 1072..1075
        list.append(contentsOf: [
            HX3ParamMeta(1032, "Pedal Drawbar 16'", group: "Drawbars", max: 127, kind: .slider, scope: .preset, help: "Pedalboard 16' fundamental drawbar"),
            HX3ParamMeta(1034, "Pedal Drawbar 8'", group: "Drawbars", max: 127, kind: .slider, scope: .preset, help: "Pedalboard 8' drawbar"),
            HX3ParamMeta(1072, "Pedal 16' AutoMix", group: "Drawbars", max: 127, kind: .slider, scope: .preset, help: "Pedal 16' bass drawbar (2/4 DB mode)"),
            HX3ParamMeta(1073, "Pedal 16'H AutoMix", group: "Drawbars", max: 127, kind: .slider, scope: .preset, help: "Pedal 16' harmonic drawbar"),
            HX3ParamMeta(1074, "Pedal 8' AutoMix", group: "Drawbars", max: 127, kind: .slider, scope: .preset, help: "Pedal 8' drawbar (2/4 DB mode)"),
            HX3ParamMeta(1075, "Pedal 8'H AutoMix", group: "Drawbars", max: 127, kind: .slider, scope: .preset, help: "Pedal 8' harmonic drawbar"),
        ])

        // Volumes & AO-28 Preamp
        list.append(contentsOf: [
            HX3ParamMeta(1080, "Master Volume", group: "Console & Preamp", max: 127, kind: .slider, scope: .preset, help: "Main output volume"),
            HX3ParamMeta(1081, "Tube Amp Drive", group: "Rotary & Amp", max: 127, kind: .slider, scope: .preset, help: "Leslie tube amplifier input gain & overdrive"),
            HX3ParamMeta(1082, "Upper Manual Level", group: "Console & Preamp", max: 127, kind: .slider, scope: .organModel, help: "Upper manual volume balance prior to tube amp"),
            HX3ParamMeta(1083, "Lower Manual Level", group: "Console & Preamp", max: 127, kind: .slider, scope: .organModel, help: "Lower manual volume balance prior to tube amp"),
            HX3ParamMeta(1084, "Pedal Level", group: "Console & Preamp", max: 127, kind: .slider, scope: .organModel, help: "Pedalboard volume balance"),
            HX3ParamMeta(1085, "Percussion / Dry Level", group: "Console & Preamp", max: 127, kind: .slider, scope: .organModel, help: "Upper dry / percussion bus level"),
            HX3ParamMeta(1086, "Overall Reverb Level", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Global reverb wet amount"),
            HX3ParamMeta(1087, "AO-28 Tone Control", group: "Console & Preamp", max: 127, kind: .slider, scope: .organModel, help: "AO-28 preamp treble/tone control"),
            HX3ParamMeta(1088, "AO-28 Trim Cap (Output)", group: "Console & Preamp", max: 127, kind: .slider, scope: .organModel, help: "Preamp G-G output trim before Leslie tube amp"),
            HX3ParamMeta(1089, "Min Swell Volume", group: "Console & Preamp", max: 50, kind: .slider, scope: .organModel, help: "Minimum volume when swell pedal is heel-down"),
            HX3ParamMeta(1090, "AO-28 Tube Age (Triode)", group: "Console & Preamp", max: 127, kind: .slider, scope: .organModel, help: "Preamp triode 2nd-harmonic warmth"),
            HX3ParamMeta(1091, "Swell Loudness Bass", group: "Console & Preamp", max: 127, kind: .slider, scope: .organModel, help: "AO-28 swell pedal bass loudness compensation"),
            HX3ParamMeta(1095, "Swell Loudness Treble", group: "Console & Preamp", max: 127, kind: .slider, scope: .organModel, help: "AO-28 swell pedal treble loudness compensation"),
        ])

        // 3-Band EQ
        list.append(contentsOf: [
            HX3ParamMeta(1112, "EQ Bass Gain", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Bass boost/cut (64 = flat)"),
            HX3ParamMeta(1113, "EQ Bass Frequency", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Bass center frequency (32..2000 Hz)"),
            HX3ParamMeta(1114, "EQ Bass Q", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Bass bandwidth Q (0.3..1.5)"),
            HX3ParamMeta(1115, "EQ Mid Gain", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Mid boost/cut (64 = flat)"),
            HX3ParamMeta(1116, "EQ Mid Frequency", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Mid center frequency (125..4000 Hz)"),
            HX3ParamMeta(1117, "EQ Mid Q", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Mid bandwidth Q (0.3..1.5)"),
            HX3ParamMeta(1118, "EQ Treble Gain", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Treble boost/cut (64 = flat)"),
            HX3ParamMeta(1119, "EQ Treble Frequency", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Treble center frequency (500..8500 Hz)"),
            HX3ParamMeta(1120, "EQ Treble Q", group: "Effects & EQ", max: 127, kind: .slider, scope: .preset, help: "Treble bandwidth Q (0.3..1.5)"),
            HX3ParamMeta(1121, "EQ Full Parametric Mode", group: "Effects & EQ", max: 255, kind: .toggle, scope: .eepromDefault, help: "Enable full parametric Bass/Treble bands"),
            HX3ParamMeta(1159, "EQ Bypass", group: "Effects & EQ", max: 255, kind: .toggle, scope: .preset, help: "Bypass 3-band EQ when ON"),
        ])

        // Console Tabs
        list.append(contentsOf: [
            HX3ParamMeta(1128, "Percussion ON", group: "Console Tabs", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1129, "Percussion SOFT", group: "Console Tabs", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1130, "Percussion FAST", group: "Console Tabs", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1131, "Percussion 3RD", group: "Console Tabs", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1132, "Vibrato Upper ON", group: "Console Tabs", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1133, "Vibrato Lower ON", group: "Console Tabs", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1134, "Leslie RUN", group: "Console Tabs", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1135, "Leslie FAST", group: "Console Tabs", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1136, "Tube Amp Bypass", group: "Rotary & Amp", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1137, "Rotary Speaker Bypass", group: "Rotary & Amp", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1140, "Reverb I", group: "Effects & EQ", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1141, "Reverb II", group: "Effects & EQ", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1142, "Pedal Rotary Bypass", group: "Rotary & Amp", max: 255, kind: .toggle, scope: .preset),
            HX3ParamMeta(1143, "Keyboard Split ON", group: "Split & MIDI", max: 255, kind: .toggle, scope: .preset),
        ])

        // Knobs & Models
        list.append(contentsOf: [
            HX3ParamMeta(1264, "Vibrato/Chorus Knob", group: "Console Tabs", max: 5, kind: .dropdown, scope: .preset, options: vibratoPositions),
            HX3ParamMeta(1265, "Organ Model", group: "Organ & Tonewheel", max: 15, kind: .dropdown, scope: .preset, options: organModels),
            HX3ParamMeta(1266, "Rotary Speaker Model", group: "Rotary & Amp", max: 15, kind: .dropdown, scope: .preset, options: rotaryModels),
            HX3ParamMeta(1268, "Common Preset", group: "Presets", max: 99, kind: .numeric, scope: .preset),
        ])

        // Scanner Vibrato
        list.append(contentsOf: [
            HX3ParamMeta(1320, "Scanner Pre-Emphasis", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel, help: "High-frequency boost into scanner line"),
            HX3ParamMeta(1321, "LC Line Age (AM)", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel, help: "Delay line capacitor aging / AM shimmer"),
            HX3ParamMeta(1322, "LC Line Feedback", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1323, "LC Line Reflection", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1324, "LC Line Cutoff Freq", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1325, "LC Shelving / PhaseLk", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1326, "Scanner Speed", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel, help: "Vibrato scanner rotation frequency (~6.88 Hz = 82)"),
            HX3ParamMeta(1327, "Chorus Dry Level", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1328, "Chorus Wet Level", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1329, "V1 / C1 Depth", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1330, "V2 / C2 Depth", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1331, "V3 / C3 Depth", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1332, "Chorus Enhance", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1333, "Scanner Segment Flutter", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1334, "Pre-Emphasis HP Cutoff", group: "Scanner Vibrato", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1335, "Modulation Slope & Noise", group: "Scanner Vibrato", max: 255, kind: .bits, scope: .organModel),
        ])

        // Keyboard, Split & Contacts
        list.append(contentsOf: [
            HX3ParamMeta(1353, "Keyboard Split Point", group: "Split & MIDI", max: 63, kind: .numeric, scope: .organModel, help: "Key index 0..60 (C1..C6) where split occurs"),
            HX3ParamMeta(1354, "Keyboard Split Mode", group: "Split & MIDI", max: 5, kind: .dropdown, scope: .organModel, options: splitModes),
            HX3ParamMeta(1355, "Keyboard Transpose", group: "Split & MIDI", max: 255, kind: .numeric, scope: .eepromDefault, help: "0=off, 1..12=+1..+12, 244..255=-12..-1"),
            HX3ParamMeta(1356, "High Trigger (Early Action)", group: "Organ & Tonewheel", max: 255, kind: .toggle, scope: .eepromDefault, help: "Trigger organ on upper key contact (Fatar keybeds)"),
            HX3ParamMeta(1357, "Cancel 1' Drawbar on Perc", group: "Organ & Tonewheel", max: 255, kind: .toggle, scope: .organModel, help: "Authentic B3 behavior: 1' drawbar muted when Percussion is ON"),
            HX3ParamMeta(1358, "16' Lowest Octave Foldback", group: "Organ & Tonewheel", max: 3, kind: .dropdown, scope: .organModel, options: foldback16Modes),
            HX3ParamMeta(1359, "Upper Octave Foldback", group: "Organ & Tonewheel", max: 255, kind: .toggle, scope: .organModel, help: "Classic B3 upper harmonic foldback"),
            HX3ParamMeta(1360, "Key Click Tone (Flex)", group: "Organ & Tonewheel", max: 15, kind: .slider, scope: .organModel, help: "Contact spring flex / key click frequency"),
            HX3ParamMeta(1361, "Key Click Length (Damp)", group: "Organ & Tonewheel", max: 15, kind: .slider, scope: .organModel, help: "Contact spring damping / key click duration"),
            HX3ParamMeta(1362, "Percussion on Live DB Only", group: "Organ & Tonewheel", max: 255, kind: .toggle, scope: .organModel),
            HX3ParamMeta(1363, "Fatar Velocity Curve", group: "Split & MIDI", max: 127, kind: .slider, scope: .eepromDefault),
        ])

        // MIDI Settings
        list.append(contentsOf: [
            HX3ParamMeta(1368, "MIDI Base Channel", group: "Split & MIDI", max: 12, kind: .dropdown, scope: .eepromDefault, options: midiChannels),
            HX3ParamMeta(1369, "MIDI Output Mode", group: "Split & MIDI", max: 3, kind: .dropdown, scope: .eepromDefault, options: midiOptions),
            HX3ParamMeta(1370, "MIDI CC Set", group: "Split & MIDI", max: 10, kind: .dropdown, scope: .eepromDefault, options: midiCCSets),
            HX3ParamMeta(1371, "MIDI Swell CC", group: "Split & MIDI", max: 127, kind: .numeric, scope: .eepromDefault),
            HX3ParamMeta(1372, "MIDI Volume CC", group: "Split & MIDI", max: 127, kind: .numeric, scope: .eepromDefault),
            HX3ParamMeta(1373, "MIDI Local Enable Mask", group: "Split & MIDI", max: 7, kind: .bits, scope: .eepromDefault),
            HX3ParamMeta(1374, "MIDI Common Preset CC", group: "Split & MIDI", max: 127, kind: .numeric, scope: .eepromDefault),
            HX3ParamMeta(1376, "Disable Program Change", group: "Split & MIDI", max: 255, kind: .toggle, scope: .eepromDefault),
        ])

        // Tonewheel Generator
        list.append(contentsOf: [
            HX3ParamMeta(1384, "Swell Pedal EQ Type", group: "Organ & Tonewheel", max: 3, kind: .dropdown, scope: .organModel, options: swellTypes),
            HX3ParamMeta(1385, "Generator Tuning Spread", group: "Organ & Tonewheel", max: 3, kind: .dropdown, scope: .organModel, options: tuningSpreads),
            HX3ParamMeta(1386, "Generator Size (Wheels)", group: "Organ & Tonewheel", max: 96, kind: .numeric, scope: .organModel),
            HX3ParamMeta(1387, "Taper Multiplier", group: "Organ & Tonewheel", max: 63, kind: .slider, scope: .organModel, help: "Nominal 32"),
            HX3ParamMeta(1388, "Tonewheel Wave Set", group: "Organ & Tonewheel", max: 7, kind: .dropdown, scope: .organModel, options: waveSets),
            HX3ParamMeta(1389, "Generator Mechanical Flutter", group: "Organ & Tonewheel", max: 15, kind: .slider, scope: .organModel, help: "0=off, 3=typical B3"),
            HX3ParamMeta(1390, "Generator Leakage (Crosstalk)", group: "Organ & Tonewheel", max: 7, kind: .slider, scope: .organModel, help: "0=clean, 4=typical vintage B3"),
            HX3ParamMeta(1391, "Master Tuning (433..447 Hz)", group: "Organ & Tonewheel", max: 15, kind: .slider, scope: .eepromDefault, help: "7 = 440 Hz"),
            HX3ParamMeta(1392, "Cap Set / Tapering Vintage", group: "Organ & Tonewheel", max: 7, kind: .dropdown, scope: .organModel, options: taperings),
            HX3ParamMeta(1393, "Generator LC Filter", group: "Organ & Tonewheel", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1394, "Bottom 16' Octave Taper", group: "Organ & Tonewheel", max: 127, kind: .slider, scope: .organModel),
        ])

        // Reverb Levels & DSP
        list.append(contentsOf: [
            HX3ParamMeta(1400, "Reverb I Level", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(1401, "Reverb II Level", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(1402, "Reverb I+II Level", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(2001, "Reverb I Algorithm", group: "Effects & EQ", max: 9, kind: .dropdown, scope: .eepromDefault, options: reverbAlgorithms),
            HX3ParamMeta(2002, "Reverb II Algorithm", group: "Effects & EQ", max: 9, kind: .dropdown, scope: .eepromDefault, options: reverbAlgorithms),
            HX3ParamMeta(2003, "Reverb I+II Algorithm", group: "Effects & EQ", max: 9, kind: .dropdown, scope: .eepromDefault, options: reverbAlgorithms),
            HX3ParamMeta(2005, "Reverb I Time", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(2006, "Reverb II Time", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(2007, "Reverb I+II Time", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(2009, "Reverb I Pre-HP", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(2010, "Reverb II Pre-HP", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(2011, "Reverb I+II Pre-HP", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(2013, "Reverb I High Damp", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(2014, "Reverb II High Damp", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
            HX3ParamMeta(2015, "Reverb I+II High Damp", group: "Effects & EQ", max: 127, kind: .slider, scope: .eepromDefault),
        ])

        // Rotary Live Control & Cabinet Inits
        list.append(contentsOf: [
            HX3ParamMeta(1448, "Horn Slow Speed", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1449, "Bass Rotor Slow Speed", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1450, "Horn Fast Speed", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1451, "Bass Rotor Fast Speed", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1452, "Horn Ramp Up", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1453, "Bass Rotor Ramp Up", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1454, "Horn Ramp Down", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1455, "Bass Rotor Ramp Down", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1456, "Speaker Throb Amount", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1457, "Stereo Mic Spread", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1458, "Horn / Rotor Balance", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1460, "Power Tube A (6550..EL34)", group: "Rotary & Amp", max: 7, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(1461, "Power Tube B (6550..EL34)", group: "Rotary & Amp", max: 7, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(2104, "Rotary Input Level", group: "Rotary & Amp", max: 255, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(2105, "Horn Level", group: "Rotary & Amp", max: 255, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(2106, "Bass Rotor Level", group: "Rotary & Amp", max: 255, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(2107, "Near Reflections (Horn)", group: "Rotary & Amp", max: 255, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(2108, "Room Reflections (Horn)", group: "Rotary & Amp", max: 255, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(2109, "Crossover Freq (50=800Hz)", group: "Rotary & Amp", max: 127, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(2111, "Room Initial Delay", group: "Rotary & Amp", max: 255, kind: .slider, scope: .rotaryModel),
            HX3ParamMeta(2128, "Horn FIR Cabinet Filter", group: "Rotary & Amp", max: 255, kind: .toggle, scope: .rotaryModel),
        ])

        // Percussion Setup
        list.append(contentsOf: [
            HX3ParamMeta(1480, "Percussion Normal Level", group: "Percussion Setup", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1481, "Percussion Soft Level", group: "Percussion Setup", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1482, "Percussion Slow Decay", group: "Percussion Setup", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1483, "Percussion Fast Decay", group: "Percussion Setup", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1484, "Drawbar Mute on Norm Perc", group: "Percussion Setup", max: 127, kind: .slider, scope: .organModel),
            HX3ParamMeta(1486, "Percussion Precharge Time", group: "Percussion Setup", max: 127, kind: .slider, scope: .organModel),
        ])

        // Hardware & System Inits
        list.append(contentsOf: [
            HX3ParamMeta(1491, "Organ Output Mix Level", group: "Console & Preamp", max: 127, kind: .slider, scope: .eepromDefault, help: "Overall organ engine output trim into DSP mixer (56 = clean B3 Match headroom, 100 = factory)"),
            HX3ParamMeta(1497, "Vibrato Knob Mode", group: "Hardware & System", max: 3, kind: .dropdown, scope: .systemInit, options: vibKnobModes),
            HX3ParamMeta(1498, "Common Preset Recall Mask", group: "Hardware & System", max: 255, kind: .bits, scope: .systemInit),
            HX3ParamMeta(1501, "System Config Bits 1", group: "Hardware & System", max: 255, kind: .bits, scope: .systemInit),
            HX3ParamMeta(1502, "System Config Bits 2", group: "Hardware & System", max: 255, kind: .bits, scope: .systemInit),
            HX3ParamMeta(1503, "ADC Drawbar Config", group: "Hardware & System", max: 5, kind: .dropdown, scope: .systemInit, options: adcConfigs),
            HX3ParamMeta(1504, "1st DB Set Voice #", group: "Hardware & System", max: 255, kind: .numeric, scope: .systemInit),
            HX3ParamMeta(1505, "2nd DB Set Voice #", group: "Hardware & System", max: 255, kind: .numeric, scope: .systemInit),
            HX3ParamMeta(1506, "Pedal Drawbar Setup", group: "Hardware & System", max: 2, kind: .dropdown, scope: .systemInit, options: pedalDBConfigs),
            HX3ParamMeta(1507, "ADC Scaling (%)", group: "Hardware & System", max: 127, kind: .slider, scope: .systemInit),
            HX3ParamMeta(1508, "ADC Hysteresis (Anti-Jitter)", group: "Hardware & System", max: 31, kind: .slider, scope: .systemInit),
            HX3ParamMeta(1509, "HX3 Device Type", group: "Hardware & System", max: 9, kind: .dropdown, scope: .systemInit, options: deviceTypes),
        ])

        // Onboard Panel16 switches (#5132..#5147) & Toggle/Momentary modes (#5232..#5247)
        for i in 0..<16 {
            list.append(HX3ParamMeta(5132 + i, "Panel16 Input \(i) Assign", group: "Hardware Panel16", max: 255, kind: .numeric, scope: .hardwareRemap, help: "Function assigned to onboard Panel16 switch \(i) (254=Disabled)"))
            list.append(HX3ParamMeta(5232 + i, "Panel16 Input \(i) Toggle Mode", group: "Hardware Panel16", max: 255, kind: .toggle, scope: .hardwareRemap, help: "ON = Latching Toggle Switch, OFF = Momentary Pushbutton"))
        }

        return list
    }()

    static let metaById: [Int: HX3ParamMeta] = {
        Dictionary(uniqueKeysWithValues: allParameters.map { ($0.id, $0) })
    }()

    /// Realistic B-3 v5.840 offline defaults so the UI looks alive even without an organ plugged in
    static let defaultOfflineValues: [Int: UInt8] = [
        // Upper 888000000
        1000: 127, 1001: 127, 1002: 127, 1003: 0, 1004: 0, 1005: 0, 1006: 0, 1007: 0, 1008: 0,
        // Lower 838000000
        1016: 127, 1017: 48, 1018: 127, 1019: 0, 1020: 0, 1021: 0, 1022: 0, 1023: 0, 1024: 0,
        // Pedal 80
        1032: 112, 1034: 48, 1072: 112, 1073: 0, 1074: 48, 1075: 0,
        // Volumes & AO-28
        1080: 115, 1081: 42, 1082: 100, 1083: 95, 1084: 95, 1085: 90, 1086: 48,
        1087: 64, 1088: 90, 1089: 14, 1090: 45, 1091: 64, 1095: 64,
        // 3-Band EQ (64 = flat)
        1112: 64, 1113: 32, 1114: 48,
        1115: 64, 1116: 54, 1117: 48,
        1118: 64, 1119: 84, 1120: 48,
        1121: 0, 1159: 0,
        // Tabs
        1128: 255, 1129: 0, 1130: 255, 1131: 255,
        1132: 255, 1133: 0, 1134: 255, 1135: 0,
        1136: 0, 1137: 0, 1140: 255, 1141: 0, 1142: 0, 1143: 0,
        // Knobs & Models
        1264: 5, // C3
        1265: 0, // B3 Standard
        1266: 0, // 122 Std Small
        1268: 0,
        // Scanner Vibrato
        1320: 76, 1321: 58, 1322: 32, 1323: 24, 1324: 80,
        1326: 64, 1327: 88, 1328: 96, 1329: 42, 1330: 72, 1331: 104, 1332: 64, 1333: 22,
        // Keybed & Split
        1353: 24, // C3 (24 keys from C1)
        1354: 1,  // Lower to Upper
        1355: 0, 1356: 255, 1357: 255, 1358: 2, 1359: 255,
        1360: 4, 1361: 7, 1362: 255, 1363: 20,
        // MIDI
        1368: 0, 1369: 0, 1370: 9, 1371: 11, 1372: 7, 1373: 7, 1374: 32, 1376: 0,
        // Tonewheel Generator
        1384: 0, 1385: 0, 1386: 91, 1387: 32, 1388: 1, 1389: 3, 1390: 4, 1391: 7, 1392: 1, 1393: 64, 1394: 64,
        // Reverb
        1400: 45, 1401: 78, 1402: 100,
        2001: 1, 2002: 2, 2003: 3,
        2005: 42, 2006: 74, 2007: 98,
        2009: 30, 2010: 32, 2011: 35,
        2013: 54, 2014: 60, 2015: 66,
        // Rotary Control
        1448: 44, 1449: 38, 1450: 88, 1451: 78,
        1452: 58, 1453: 82, 1454: 64, 1455: 90,
        1456: 72, 1457: 84, 1458: 64, 1460: 2, 1461: 2,
        2104: 180, 2105: 190, 2106: 185, 2107: 96, 2108: 72, 2109: 50, 2111: 64, 2128: 255,
        // Percussion Setup
        1480: 100, 1481: 75, 1482: 55, 1483: 36, 1484: 64, 1486: 63,
        // Hardware & System Inits
        1491: 100, 1497: 0, 1498: 127, 1501: 255, 1502: 255, 1503: 2, 1504: 0, 1505: 255, 1506: 0, 1507: 100, 1508: 4, 1509: 3,
        // Front-panel Analog Pots (#5009..#5011 UPR, #5021..#5023 LWR) + MPX Bus (#5024..#5031)
        5009: 80, 5010: 81, 5011: 254,
        5021: 72, 5022: 74, 5023: 254,
        5024: 255, 5025: 255, 5026: 255, 5027: 255, 5028: 255, 5029: 255, 5030: 255, 5031: 255,
        // Onboard Panel16 defaults (0..15)
        5132: 0, 5133: 1, 5134: 2, 5135: 3, 5136: 4, 5137: 5, 5138: 6, 5139: 7,
        5140: 8, 5141: 9, 5142: 10, 5143: 11, 5144: 12, 5145: 13, 5146: 14, 5147: 15,
        5232: 255, 5233: 255, 5234: 255, 5235: 255, 5236: 255, 5237: 255, 5238: 0, 5239: 0,
        5240: 0, 5241: 0, 5242: 0, 5243: 0, 5244: 0, 5245: 0, 5246: 0, 5247: 0
    ]

    /// Contiguous ranges to read via fast SysEx $09 block reads during Full Sync
    static let syncBlockRanges: [(start: Int, count: Int)] = [
        (1000, 32), // Upper + Lower Drawbars
        (1032, 16), // Pedal Drawbars
        (1072, 24), // Pedal AutoMix + Volumes + AO-28 Preamp (1072..1095)
        (1112, 32), // 3-Band EQ + Main Tabs + Split/Reverb (1112..1143)
        (1144, 24), // PhR Tabs + EQ Bypass (1144..1167)
        (1260, 16), // Knobs, Models, Presets (1260..1275)
        (1320, 16), // Scanner Vibrato (1320..1335)
        (1352, 28), // Keybed/Split + MIDI Setup (1352..1379)
        (1384, 24), // Tonewheel Generator + Reverb Levels (1384..1407)
        (1448, 16), // Rotary Live Control + Tubes (1448..1463)
        (1480, 32), // Percussion Setup + System Inits (1480..1511)
        (2000, 24), // Reverb DSP Setup (2000..2023)
        (2104, 26), // Rotary Speaker Inits (2104..2129)
        (5008, 4),  // Front-panel Analog Pots UPR (#5009..#5011)
        (5020, 12), // Front-panel Analog Pots LWR (#5021..#5023) + MPX Bus (#5024..#5031)
        (5132, 16), // Panel16 Onboard Assigns (5132..5147)
        (5232, 16)  // Panel16 Onboard Toggle/Momentary Modes (5232..5247)
    ]

    /// Safe sound-only parameter ranges when importing an HX3 Manager .ini file
    /// Deliberately excludes hardware remaps (5000..5295), System Inits (1496..1511),
    /// MIDI settings (1368..1377), Split (1143, 1353..1354), Master Vol (1080), and Rotary/Dry Bypasses (1137, 1142, 1158).
    static let soundOnlyINIRanges: [ClosedRange<Int>] = [
        1081...1095, // Tube Drive, Manual Levels, Reverb Master, AO-28 Preamp
        1112...1121, // 3-Band Parametric EQ
        1159...1159, // EQ Bypass
        1261...1261, // Gating Mode
        1272...1302, // Busbar Levels & Note Offsets
        1320...1351, // Scanner Vibrato & Active PHR
        1356...1365, // Early Action, Foldback, Key Click, Lubed Contacts
        1384...1394, // Tonewheel Generator / Organ Setup
        1397...1402, // Manual Audio Enables & Reverb Program Levels
        1416...1437, // Mixture Levels
        1448...1461, // Rotary Live Control & Power Tubes
        1480...1486, // Percussion Setup
        1490...1493, // GM & Organ Output Mix (#1491)
        2000...2023, // Reverb DSP Setup
        2104...2128, // Rotary Speaker Inits
        2148...2159, // Rotary LFO Phase Inits
        2500...2627, // PHR Programs
        3000...3311  // Pedal Drawbar Factors
    ]

    static let commonAnalogPotChoices: [(Int, String)] = [
        (80, "80: Master Volume (CC 7)"),
        (81, "81: Tube Amp Drive (CC 76)"),
        (86, "86: Overall Reverb (CC 91)"),
        (87, "87: AO-28 Tone Control"),
        (82, "82: Upper Manual Level"),
        (83, "83: Lower Manual Level"),
        (84, "84: Pedal Level"),
        (85, "85: Perc / Dry Level"),
        (88, "88: AO-28 Trim Cap (Output)"),
        (90, "90: AO-28 Tube Age (Triode k2)"),
        (72, "72: Pedal 16' AutoMix"),
        (73, "73: Pedal 16'H AutoMix"),
        (74, "74: Pedal 8' AutoMix"),
        (67, "67: Pedal Release"),
        (254, "254: Disabled (Not Assigned)"),
        (255, "255: Unused / End Marker")
    ]

    static func analogPotLabel(for code: Int) -> String {
        commonAnalogPotChoices.first(where: { $0.0 == code })?.1 ?? "Function #\(code)"
    }

    struct VibratoPreset: Identifiable {
        let id = UUID()
        let shortName: String
        let pairs: [(Int, UInt8)]
    }

    static let vibratoPresets: [VibratoPreset] = [
        VibratoPreset(shortName: "Abel B3 Match", pairs: [
            (1320, 0),  (1321, 60), (1322, 25), (1323, 5),
            (1324, 72), (1325, 40), (1326, 83), (1327, 121),
            (1328, 96), (1329, 30), (1330, 55), (1331, 66),
            (1332, 5),  (1333, 52), (1334, 95), (1335, 103)
        ]),
        VibratoPreset(shortName: "Vintage B3", pairs: [
            (1320, 68), (1321, 44), (1322, 36), (1323, 34),
            (1324, 66), (1325, 48), (1326, 82), (1327, 112),
            (1328, 98), (1329, 38), (1330, 58), (1331, 86),
            (1332, 12), (1333, 42), (1334, 76), (1335, 97)
        ]),
        VibratoPreset(shortName: "HX3 Factory", pairs: [
            (1320, 100), (1321, 33), (1322, 45), (1323, 67),
            (1324, 71),  (1325, 71), (1326, 66), (1327, 94),
            (1328, 65),  (1329, 30), (1330, 55), (1331, 77),
            (1332, 15),  (1333, 109),(1334, 40), (1335, 113)
        ])
    ]

    /// Ranges included in Full JSON Backup (includes Analog Remaps too!)
    static let backupBlockRanges: [(start: Int, count: Int)] = syncBlockRanges + [
        (5000, 32), // Analog Remap 0..31
        (5032, 32)  // Analog Remap 32..63
    ]
}
