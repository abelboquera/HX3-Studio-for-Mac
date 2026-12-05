import SwiftUI
import AppKit
import CoreMIDI

enum EditorTab: String, CaseIterable, Identifiable {
    case console = "Console & Drawbars"
    case organ = "Organ & Tonewheel"
    case rotary = "Rotary & Amp"
    case effects = "Effects & EQ"
    case splitMidi = "Split & MIDI"
    case hardware = "Hardware & Backup"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .console: return "slider.vertical.3"
        case .organ: return "tuningfork"
        case .rotary: return "speaker.wave.3.fill"
        case .effects: return "waveform.path.ecg"
        case .splitMidi: return "pianokeys"
        case .hardware: return "wrench.and.screwdriver"
        }
    }

    var subtitle: String {
        switch self {
        case .console: return "Drawbars, Perc, Vib, Leslie"
        case .organ: return "Generator, Click, AO-28"
        case .rotary: return "122/147 Speeds, Tubes, Room"
        case .effects: return "Reverb DSP & 3-Band EQ"
        case .splitMidi: return "Split Keys, CC Set, Monitor"
        case .hardware: return "Switches, ADC, Presets, Backup"
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct HX3StudioApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var store = HX3Store()

    var body: some Scene {
        WindowGroup("HX3 Studio") {
            MainEditorView(store: store)
                .frame(minWidth: 1060, minHeight: 700)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1220, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) { }
            CommandMenu("Organ") {
                Button("Sync All Parameters from HX3") {
                    Task { await store.performFullSync() }
                }
                .keyboardShortcut("r", modifiers: .command)

                Button("Save Startup State (Defaults + Preset 0)") {
                    Task { await store.saveStartupState() }
                }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(!store.isConnected || store.isSaving)

                Divider()

                Button("Export Full JSON Backup...") {
                    Task { await store.exportJSONBackup() }
                }
                .keyboardShortcut("b", modifiers: .command)

                Button("Restore JSON Backup to RAM...") {
                    Task { await store.importJSONBackup(commitToEEPROM: false) }
                }

                Divider()

                Button("Import HX3 .ini (Sound Only — Audition RAM)...") {
                    Task { await store.importHX3SoundINI(commitPermanently: false) }
                }
                .keyboardShortcut("i", modifiers: .command)

                Button("Import HX3 .ini (Sound Only — Save Permanently)...") {
                    Task { await store.importHX3SoundINI(commitPermanently: true) }
                }
                .disabled(!store.isConnected || store.isSaving)

                Divider()

                Button("Ensure Normal Live MIDI Mode") {
                    Task { await store.ensureNormalMIDIMode() }
                }
            }
        }
    }
}

struct MainEditorView: View {
    @ObservedObject var store: HX3Store
    @State private var selectedTab: EditorTab = .console
    @State private var showMIDIPopover: Bool = false
    @State private var showSaveConfirm: Bool = false
    @State private var manualSrc: MIDIUniqueID?
    @State private var manualDst: MIDIUniqueID?

    var body: some View {
        VStack(spacing: 0) {
            topToolbar
            Divider().overlay(ConsoleTheme.borderStrong)

            HStack(spacing: 0) {
                sidebar
                Divider().overlay(ConsoleTheme.border)

                ZStack {
                    ConsoleTheme.bg.ignoresSafeArea()
                    switch selectedTab {
                    case .console: ConsoleDrawbarsView(store: store)
                    case .organ: OrganTonewheelView(store: store)
                    case .rotary: RotaryAmpView(store: store)
                    case .effects: EffectsEQView(store: store)
                    case .splitMidi: SplitMIDIView(store: store)
                    case .hardware: HardwareAdvancedView(store: store)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            Divider().overlay(ConsoleTheme.borderStrong)
            bottomStatusBar
        }
        .background(ConsoleTheme.bg)
        .alert("Save Startup State to HX3 EEPROM?", isPresented: $showSaveConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Save Permanently") {
                Task { await store.saveStartupState() }
            }
        } message: {
            Text("This writes your modified defaults, hardware/MIDI settings, and Startup Preset 0 permanently into HX3 EEPROM & DataFlash so your organ boots up with these exact settings.")
        }
    }

    // MARK: - Top Header Bar

    private var topToolbar: some View {
        HStack(spacing: 14) {
            // Left space for macOS traffic lights + Brand Title
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(LinearGradient(colors: [ConsoleTheme.amber, Color(red: 0.65, green: 0.40, blue: 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 28, height: 28)
                    Image(systemName: "slider.vertical.3")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.black)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text("HX3 STUDIO")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .tracking(1.2)
                        .foregroundColor(ConsoleTheme.ivory)
                    Text("Native macOS Tonewheel Editor")
                        .font(.system(size: 9.5))
                        .foregroundColor(ConsoleTheme.muted)
                }
            }
            .padding(.leading, 68) // Space for window buttons in hiddenTitleBar style

            // Connection Status Pill + Manual MIDI Port Popover
            Button {
                store.refreshEndpoints()
                manualSrc = store.selectedSourceID ?? store.sources.first?.id
                manualDst = store.selectedDestinationID ?? store.destinations.first?.id
                showMIDIPopover.toggle()
            } label: {
                HStack(spacing: 7) {
                    Circle()
                        .fill(store.isConnected ? ConsoleTheme.green : ConsoleTheme.amber)
                        .frame(width: 8, height: 8)
                        .shadow(color: (store.isConnected ? ConsoleTheme.green : ConsoleTheme.amber).opacity(0.7), radius: 4)
                    if store.isConnected {
                        Text("\(store.deviceInfo.deviceName) \(store.deviceInfo.firmwareVersion)")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(ConsoleTheme.ivory)
                    } else {
                        Text("Offline Demo · Connect HX3")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(ConsoleTheme.amber)
                    }
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(ConsoleTheme.muted)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(ConsoleTheme.elevated)
                .overlay(
                    Capsule().stroke(store.isConnected ? ConsoleTheme.green.opacity(0.45) : ConsoleTheme.amber.opacity(0.4), lineWidth: 1)
                )
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showMIDIPopover, arrowEdge: .bottom) {
                midiConnectionPopover
            }

            Spacer()

            // Quick Organ & Rotary Model selectors
            HStack(spacing: 10) {
                HStack(spacing: 5) {
                    Text("ORGAN")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundColor(ConsoleTheme.muted)
                    Picker("", selection: Binding(
                        get: { min(HX3Catalog.organModels.count - 1, store.intVal(1265)) },
                        set: { store.setParam(1265, value: UInt8($0), immediate: true) }
                    )) {
                        ForEach(0..<HX3Catalog.organModels.count, id: \.self) { idx in
                            Text(HX3Catalog.organModels[idx]).tag(idx)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 148)
                }

                HStack(spacing: 5) {
                    Text("LESLIE")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundColor(ConsoleTheme.muted)
                    Picker("", selection: Binding(
                        get: { min(HX3Catalog.rotaryModels.count - 1, store.intVal(1266)) },
                        set: { store.setParam(1266, value: UInt8($0), immediate: true) }
                    )) {
                        ForEach(0..<HX3Catalog.rotaryModels.count, id: \.self) { idx in
                            Text(HX3Catalog.rotaryModels[idx]).tag(idx)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 162)
                }
            }

            // Sync & Save Controls
            Button {
                Task { await store.performFullSync() }
            } label: {
                HStack(spacing: 5) {
                    if store.isSyncing {
                        ProgressView().controlSize(.small).scaleEffect(0.75)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    Text("Sync")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(ConsoleTheme.elevated)
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(ConsoleTheme.borderStrong, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 7))
            }
            .buttonStyle(.plain)
            .disabled(!store.isConnected || store.isSyncing)

            Menu {
                Button {
                    showSaveConfirm = true
                } label: {
                    Label("Save Startup State (Defaults + Preset 0)", systemImage: "internaldrive.fill")
                }
                .disabled(!store.isConnected || store.isSaving)

                Button {
                    Task { await store.saveActiveOrganModel() }
                } label: {
                    Label("Save Active Organ Model (#\(store.intVal(1265)))", systemImage: "tuningfork")
                }
                .disabled(!store.isConnected || store.isSaving)

                Button {
                    Task { await store.saveActiveRotaryModel() }
                } label: {
                    Label("Save Active Rotary Model (#\(store.intVal(1266)))", systemImage: "speaker.wave.3")
                }
                .disabled(!store.isConnected || store.isSaving)

                Divider()

                Button {
                    Task { await store.importHX3SoundINI(commitPermanently: false) }
                } label: {
                    Label("Import HX3 .ini (Sound Only — RAM)...", systemImage: "waveform")
                }

                Button {
                    Task { await store.importHX3SoundINI(commitPermanently: true) }
                } label: {
                    Label("Import HX3 .ini (Sound Only — Save)...", systemImage: "checkmark.seal.fill")
                }
                .disabled(!store.isConnected || store.isSaving)

                Divider()

                Button {
                    Task { await store.exportJSONBackup() }
                } label: {
                    Label("Export Full JSON Backup...", systemImage: "square.and.arrow.down")
                }

                Button {
                    Task { await store.importJSONBackup(commitToEEPROM: false) }
                } label: {
                    Label("Restore JSON Backup to RAM...", systemImage: "square.and.arrow.up")
                }

                if !store.dirtyParams.isEmpty {
                    Divider()
                    Button(role: .destructive) {
                        Task { await store.revertUnsavedChanges() }
                    } label: {
                        Label("Revert \(store.dirtyParams.count) Unsaved Changes", systemImage: "arrow.uturn.backward")
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    if store.isSaving {
                        ProgressView().controlSize(.small).scaleEffect(0.75)
                    } else {
                        Image(systemName: "square.and.arrow.down.on.square.fill")
                            .font(.system(size: 11))
                    }
                    Text("Save to Organ")
                        .font(.system(size: 11.5, weight: .bold))
                }
                .foregroundColor(.black)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(ConsoleTheme.amber)
                .clipShape(RoundedRectangle(cornerRadius: 7))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .padding(.trailing, 16)
        .padding(.vertical, 10)
        .background(ConsoleTheme.sidebar)
    }

    // MARK: - MIDI Connection Popover

    private var midiConnectionPopover: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("MIDI Connection")
                    .font(.system(size: 13, weight: .bold))
                Spacer()
                Button("Auto-Detect HX3") {
                    store.autoConnect()
                    showMIDIPopover = false
                }
                .buttonStyle(.borderedProminent)
                .tint(ConsoleTheme.amber)
                .controlSize(.small)
            }

            if store.isConnected {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Connected: \(store.deviceInfo.rawIdentity)")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(ConsoleTheme.green)
                    if !store.deviceInfo.serialNumber.isEmpty {
                        Text("Serial #\(store.deviceInfo.serialNumber)  ·  Organ License: \(store.deviceInfo.organLicense)")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(ConsoleTheme.muted)
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.black.opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("MIDI Input (from HX3)").font(.system(size: 11)).foregroundColor(ConsoleTheme.muted)
                Picker("Input", selection: $manualSrc) {
                    ForEach(store.sources) { src in
                        Text(src.name).tag(Optional(src.id))
                    }
                }
                .labelsHidden()

                Text("MIDI Output (to HX3)").font(.system(size: 11)).foregroundColor(ConsoleTheme.muted)
                Picker("Output", selection: $manualDst) {
                    ForEach(store.destinations) { dst in
                        Text(dst.name).tag(Optional(dst.id))
                    }
                }
                .labelsHidden()
            }

            HStack {
                if store.isConnected {
                    Button("Disconnect") {
                        store.disconnect()
                        showMIDIPopover = false
                    }
                    .buttonStyle(.bordered)
                }
                Spacer()
                Button("Connect Selected") {
                    store.connectManual(sourceID: manualSrc, destinationID: manualDst)
                    showMIDIPopover = false
                }
                .buttonStyle(.bordered)
                .disabled(manualSrc == nil || manualDst == nil)
            }
        }
        .padding(16)
        .frame(width: 340)
    }

    // MARK: - Left Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(EditorTab.allCases) { tab in
                let active = selectedTab == tab
                Button {
                    selectedTab = tab
                } label: {
                    HStack(spacing: 11) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(active ? ConsoleTheme.amber : ConsoleTheme.muted)
                            .frame(width: 22)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(tab.rawValue)
                                .font(.system(size: 12.5, weight: active ? .bold : .medium))
                                .foregroundColor(active ? ConsoleTheme.ivory : ConsoleTheme.ivory.opacity(0.75))
                            Text(tab.subtitle)
                                .font(.system(size: 10))
                                .foregroundColor(ConsoleTheme.muted)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(active ? ConsoleTheme.amberSoft : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9)
                            .stroke(active ? ConsoleTheme.amber.opacity(0.45) : Color.clear, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(.plain)
            }

            Spacer()

            // Helpful quick card at sidebar bottom
            VStack(alignment: .leading, spacing: 6) {
                Text("LIVE RAM MODE")
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .tracking(1)
                    .foregroundColor(ConsoleTheme.amber)
                Text("Edits audition instantly in RAM without wearing EEPROM. Use Save to Organ when happy.")
                    .font(.system(size: 10))
                    .foregroundColor(ConsoleTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .background(Color.black.opacity(0.25))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(ConsoleTheme.border, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 9))
        }
        .padding(12)
        .frame(width: 226)
        .background(ConsoleTheme.sidebar)
    }

    // MARK: - Bottom Status Strip

    private var bottomStatusBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Circle()
                    .fill(store.statusIsError ? ConsoleTheme.red : (store.isConnected ? ConsoleTheme.green : ConsoleTheme.amber))
                    .frame(width: 7, height: 7)
                Text(store.statusMessage)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(store.statusIsError ? ConsoleTheme.red : ConsoleTheme.ivory.opacity(0.85))
                    .lineLimit(1)
            }

            Spacer()

            // Live 1-line MIDI monitor pill
            HStack(spacing: 6) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.system(size: 10))
                    .foregroundColor(ConsoleTheme.teal)
                Text(store.lastMIDISummary)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundColor(ConsoleTheme.muted)
                    .lineLimit(1)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .background(Color.black.opacity(0.32))
            .clipShape(Capsule())

            // Unsaved changes indicator + quick Save/Revert
            if !store.dirtyParams.isEmpty {
                HStack(spacing: 6) {
                    Text("\(store.dirtyParams.count) unsaved")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ConsoleTheme.amber)
                    Button("Revert") {
                        Task { await store.revertUnsavedChanges() }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    if store.isConnected {
                        Button("Save Startup") {
                            showSaveConfirm = true
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ConsoleTheme.amber)
                        .controlSize(.mini)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(ConsoleTheme.sidebar)
    }
}
