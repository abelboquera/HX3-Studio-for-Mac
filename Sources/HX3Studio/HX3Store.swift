import Foundation
import CoreMIDI
import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct HX3BackupDocument: Codable {
    var formatVersion: Int = 1
    var createdAt: String
    var deviceName: String
    var firmwareVersion: String
    var fpgaDate: String
    var serialNumber: String
    var organLicense: String
    var parameters: [String: Int]
}

@MainActor
final class HX3Store: ObservableObject {
    let engine = HX3MIDIEngine()

    @Published var isConnected: Bool = false
    @Published var isSyncing: Bool = false
    @Published var isSaving: Bool = false
    @Published var deviceInfo = HX3DeviceInfo()
    @Published var sources: [MIDIEndpointInfo] = []
    @Published var destinations: [MIDIEndpointInfo] = []
    @Published var selectedSourceID: MIDIUniqueID?
    @Published var selectedDestinationID: MIDIUniqueID?

    @Published var values: [Int: UInt8] = HX3Catalog.defaultOfflineValues
    @Published var baseline: [Int: UInt8] = HX3Catalog.defaultOfflineValues
    @Published var dirtyParams: Set<Int> = []
    @Published var presetNames: [Int: String] = [0: "Startup Preset 0"]

    @Published var midiLog: [LiveMIDIEvent] = []
    @Published var lastMIDISummary: String = "No MIDI activity yet"
    @Published var lastLatencyMs: Double?
    @Published var statusMessage: String = "Offline Demo Mode — connect HX3 USB to sync live"
    @Published var statusIsError: Bool = false

    // Coalesced live parameter write buffer (keeps slider drags ultra-smooth)
    private var pendingRAMWrites: [Int: UInt8] = [:]
    private var flushTask: Task<Void, Never>?

    init() {
        engine.onEndpointsChanged = { [weak self] in
            Task { @MainActor in
                self?.handleEndpointsChanged()
            }
        }
        engine.onLiveMIDIEvent = { [weak self] event in
            Task { @MainActor in
                self?.handleLiveMIDI(event)
            }
        }

        refreshEndpoints()
        if engine.autoConnectHX3() {
            syncSelectionFromEngine()
            Task { await performFullSync() }
        }
    }

    // MARK: - Connection Management

    func refreshEndpoints() {
        engine.refreshEndpoints()
        sources = engine.availableSources
        destinations = engine.availableDestinations
        syncSelectionFromEngine()
    }

    private func syncSelectionFromEngine() {
        isConnected = engine.isConnected
        selectedSourceID = engine.selectedSourceID
        selectedDestinationID = engine.selectedDestinationID
    }

    private func handleEndpointsChanged() {
        let wasConnected = isConnected
        refreshEndpoints()
        if !wasConnected && !isConnected {
            if engine.autoConnectHX3() {
                syncSelectionFromEngine()
                Task { await performFullSync() }
            }
        } else if wasConnected && !isConnected {
            setStatus("HX3 disconnected — switched to Offline mode", isError: false)
        }
    }

    func autoConnect() {
        if engine.autoConnectHX3() {
            syncSelectionFromEngine()
            Task { await performFullSync() }
        } else {
            refreshEndpoints()
            setStatus("HX3 USB not detected — check USB cable or pick MIDI ports manually", isError: true)
        }
    }

    func connectManual(sourceID: MIDIUniqueID?, destinationID: MIDIUniqueID?) {
        guard let s = sourceID, let d = destinationID else { return }
        if engine.connect(sourceID: s, destinationID: d) {
            syncSelectionFromEngine()
            Task { await performFullSync() }
        } else {
            setStatus("Could not open selected MIDI endpoints", isError: true)
        }
    }

    func disconnect() {
        engine.disconnect()
        syncSelectionFromEngine()
        setStatus("Disconnected — Offline mode", isError: false)
    }

    // MARK: - Reading / Syncing

    func performFullSync() async {
        guard isConnected else {
            setStatus("Connect HX3 USB to sync parameters", isError: true)
            return
        }
        isSyncing = true
        defer { isSyncing = false }

        do {
            let (info, idMs) = try await engine.requestDeviceInfo()
            deviceInfo = info
            lastLatencyMs = idMs

            let (fetched, avgMs) = try await engine.readBlocks(HX3Catalog.syncBlockRanges)
            for (k, v) in fetched {
                values[k] = v
                baseline[k] = v
            }
            dirtyParams.removeAll()
            lastLatencyMs = avgMs

            // Fetch first 16 preset names cleanly in background
            await loadPresetNames(range: 0..<16)

            let serPart = info.serialNumber.isEmpty ? "" : " · S/N #\(info.serialNumber)"
            setStatus("Synced \(fetched.count) params from \(info.deviceName) \(info.firmwareVersion)\(serPart) (\(Int(avgMs.rounded())) ms)", isError: false)
        } catch {
            setStatus("Sync failed: \(error.localizedDescription)", isError: true)
        }
    }

    func loadPresetNames(range: Range<Int>) async {
        guard isConnected else { return }
        for slot in range {
            if slot == 0 {
                presetNames[0] = "Startup Preset 0"
                continue
            }
            if let raw = try? await engine.readTextParam(9800 + slot) {
                let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty && !cleaned.hasPrefix("-1") {
                    presetNames[slot] = cleaned
                } else {
                    presetNames[slot] = "Preset \(slot)"
                }
            }
        }
    }

    /// Re-sync only Organ Model or Rotary Model sub-blocks after user switches #1265 or #1266
    private func syncAfterModelSwitch() async {
        guard isConnected else { return }
        try? await Task.sleep(nanoseconds: 120_000_000)
        let modelRanges: [(start: Int, count: Int)] = [
            (1082, 14), // Manual levels & AO-28
            (1320, 16), // Scanner Vibrato
            (1353, 12), // Keybed & Split
            (1384, 12), // Generator
            (1448, 16), // Rotary live control & tubes
            (1480, 8),  // Percussion setup
            (2104, 26)  // Rotary speaker inits
        ]
        if let (fetched, ms) = try? await engine.readBlocks(modelRanges) {
            for (k, v) in fetched {
                values[k] = v
                baseline[k] = v
                dirtyParams.remove(k)
            }
            lastLatencyMs = ms
        }
    }

    func readSingleArbitraryParam(_ param: Int) async -> UInt8? {
        guard isConnected else { return values[param] }
        do {
            let (val, ms) = try await engine.readSingleParam(param)
            values[param] = val
            if baseline[param] == nil { baseline[param] = val }
            lastLatencyMs = ms
            setStatus("Read #\(param) = \(val) (\(Int(ms.rounded())) ms)", isError: false)
            return val
        } catch {
            setStatus("Read #\(param) failed: \(error.localizedDescription)", isError: true)
            return nil
        }
    }

    // MARK: - Live Value Getters & Setters

    func byte(_ param: Int, default fallback: UInt8 = 0) -> UInt8 {
        values[param] ?? fallback
    }

    func intVal(_ param: Int, default fallback: Int = 0) -> Int {
        Int(values[param] ?? UInt8(clamping: fallback))
    }

    func boolVal(_ param: Int) -> Bool {
        (values[param] ?? 0) != 0
    }

    func bitVal(_ param: Int, bit: Int) -> Bool {
        let mask = UInt8(1 << bit)
        return (byte(param) & mask) != 0
    }

    func setBit(_ param: Int, bit: Int, enabled: Bool) {
        let mask = UInt8(1 << bit)
        let current = byte(param)
        let updated = enabled ? (current | mask) : (current & ~mask)
        setParam(param, value: updated, immediate: true)
    }

    func setBool(_ param: Int, _ enabled: Bool) {
        setParam(param, value: enabled ? 255 : 0, immediate: true)
    }

    func setParam(_ param: Int, value: UInt8, immediate: Bool = false) {
        if values[param] == value && !immediate { return }
        values[param] = value
        if baseline[param] != value {
            dirtyParams.insert(param)
        } else {
            dirtyParams.remove(param)
        }

        guard isConnected else { return }

        pendingRAMWrites[param] = value
        if immediate {
            flushTask?.cancel()
            flushTask = Task { await flushPendingWrites(triggerModelRefresh: param == 1265 || param == 1266 || param == 1268) }
        } else {
            if flushTask == nil || flushTask!.isCancelled {
                flushTask = Task {
                    try? await Task.sleep(nanoseconds: 30_000_000) // ~30 ms coalescing during smooth drag
                    await flushPendingWrites(triggerModelRefresh: false)
                }
            }
        }
    }

    func setParamsBatch(_ pairs: [(Int, UInt8)]) {
        for (p, v) in pairs {
            values[p] = v
            if baseline[p] != v { dirtyParams.insert(p) } else { dirtyParams.remove(p) }
            if isConnected { pendingRAMWrites[p] = v }
        }
        guard isConnected else { return }
        flushTask?.cancel()
        flushTask = Task { await flushPendingWrites(triggerModelRefresh: false) }
    }

    private func flushPendingWrites(triggerModelRefresh: Bool) async {
        let batch = pendingRAMWrites.map { ($0.key, $0.value) }.sorted { $0.0 < $1.0 }
        pendingRAMWrites.removeAll()
        flushTask = nil
        guard !batch.isEmpty, isConnected else { return }

        do {
            let ms = try await engine.writeParamsRAM(batch)
            lastLatencyMs = ms
            if batch.count == 1 {
                let (p, v) = batch[0]
                let label = HX3Catalog.metaById[p]?.name ?? "#\(p)"
                setStatus("Live RAM: \(label) = \(v) (ACK OK · \(Int(ms.rounded())) ms)", isError: false)
            } else {
                setStatus("Live RAM: updated \(batch.count) params (ACK OK · \(Int(ms.rounded())) ms)", isError: false)
            }
            if triggerModelRefresh {
                await syncAfterModelSwitch()
            }
        } catch {
            setStatus("Live write error: \(error.localizedDescription)", isError: true)
        }
    }

    func revertUnsavedChanges() async {
        guard !dirtyParams.isEmpty else { return }
        let toRestore: [(Int, UInt8)] = dirtyParams.compactMap { p in
            guard let old = baseline[p] else { return nil }
            return (p, old)
        }.sorted { $0.0 < $1.0 }

        for (p, old) in toRestore {
            values[p] = old
        }
        dirtyParams.removeAll()

        if isConnected && !toRestore.isEmpty {
            do {
                let ms = try await engine.writeParamsRAM(toRestore)
                lastLatencyMs = ms
                setStatus("Reverted \(toRestore.count) unsaved changes in RAM (\(Int(ms.rounded())) ms)", isError: false)
            } catch {
                setStatus("Revert write error: \(error.localizedDescription)", isError: true)
            }
        } else {
            setStatus("Reverted \(toRestore.count) unsaved changes", isError: false)
        }
    }

    // MARK: - Permanent Save Workflows

    /// The musician's #1 save button: commits EEPROM defaults + DataFlash snapshot + Startup Preset 0!
    func saveStartupState() async {
        guard isConnected else {
            setStatus("Connect HX3 USB to save permanently to organ", isError: true)
            return
        }
        isSaving = true
        defer { isSaving = false }

        do {
            // Flush any queued RAM edits first
            await flushPendingWrites(triggerModelRefresh: false)

            // Collect every parameter that belongs in EEPROM / Defaults / System / Hardware Remaps
            var eepromPairs: [(Int, UInt8)] = []
            for p in dirtyParams.sorted() {
                if let v = values[p] {
                    let scope = HX3Catalog.metaById[p]?.scope ?? .eepromDefault
                    if scope == .eepromDefault || scope == .systemInit || scope == .hardwareRemap || (1320...1351).contains(p) || p == 1143 || p == 1353 || p == 1354 || p == 1265 || p == 1266 {
                        eepromPairs.append((p, v))
                    }
                }
            }

            // Write EEPROM defaults + DataFlash snapshot (WEN=1 -> write -> WEN=0 -> 906=1)
            var totalMs = try await engine.writeParamsEEPROM(eepromPairs, commitDataFlash: true)
            // Also persist active Organ Model if any organ-model params (e.g. Split Point/Mode, Generator, Vib, Perc) changed
            let hasDirtyOrgan = dirtyParams.contains { HX3Catalog.metaById[$0]?.scope == .organModel }
            if hasDirtyOrgan {
                totalMs += try await engine.saveOrganModel(slot: intVal(1265))
            }
            // Also persist active Rotary Model if any rotary-model params changed
            let hasDirtyRotary = dirtyParams.contains { HX3Catalog.metaById[$0]?.scope == .rotaryModel }
            if hasDirtyRotary {
                totalMs += try await engine.saveRotaryModel(slot: intVal(1266))
            }
            // Also save Startup Preset 0 so drawbars, tabs, split ON, reverb, vibrato & models boot identically
            totalMs += try await engine.saveCommonPreset(slot: 0)

            for (p, v) in values { baseline[p] = v }
            dirtyParams.removeAll()
            lastLatencyMs = totalMs
            setStatus("Saved Startup State (EEPROM + Models + Preset 0) in \(Int(totalMs.rounded())) ms", isError: false)
        } catch {
            setStatus("Save Startup State failed: \(error.localizedDescription)", isError: true)
        }
    }

    func saveActiveOrganModel() async {
        guard isConnected else {
            setStatus("Connect HX3 USB to save Organ Model", isError: true)
            return
        }
        isSaving = true
        defer { isSaving = false }
        let slot = intVal(1265)
        do {
            await flushPendingWrites(triggerModelRefresh: false)
            let ms = try await engine.saveOrganModel(slot: slot)
            // Clear dirty flags for organ-model params
            for p in dirtyParams where HX3Catalog.metaById[p]?.scope == .organModel {
                baseline[p] = values[p]
                dirtyParams.remove(p)
            }
            lastLatencyMs = ms
            let name = slot < HX3Catalog.organModels.count ? HX3Catalog.organModels[slot] : "Slot \(slot)"
            setStatus("Saved Organ Model \(name) (\(Int(ms.rounded())) ms)", isError: false)
        } catch {
            setStatus("Save Organ Model failed: \(error.localizedDescription)", isError: true)
        }
    }

    func saveActiveRotaryModel() async {
        guard isConnected else {
            setStatus("Connect HX3 USB to save Rotary Model", isError: true)
            return
        }
        isSaving = true
        defer { isSaving = false }
        let slot = intVal(1266)
        do {
            await flushPendingWrites(triggerModelRefresh: false)
            let ms = try await engine.saveRotaryModel(slot: slot)
            for p in dirtyParams where HX3Catalog.metaById[p]?.scope == .rotaryModel {
                baseline[p] = values[p]
                dirtyParams.remove(p)
            }
            lastLatencyMs = ms
            let name = slot < HX3Catalog.rotaryModels.count ? HX3Catalog.rotaryModels[slot] : "Slot \(slot)"
            setStatus("Saved Rotary Model \(name) (\(Int(ms.rounded())) ms)", isError: false)
        } catch {
            setStatus("Save Rotary Model failed: \(error.localizedDescription)", isError: true)
        }
    }

    func saveCommonPreset(slot: Int, name: String) async {
        guard isConnected else {
            setStatus("Connect HX3 USB to save preset", isError: true)
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            await flushPendingWrites(triggerModelRefresh: false)
            let ms = try await engine.saveCommonPreset(slot: slot, name: slot > 0 ? name : nil)
            if slot > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty {
                presetNames[slot] = name.trimmingCharacters(in: .whitespaces)
            }
            for p in dirtyParams where HX3Catalog.metaById[p]?.scope == .preset {
                baseline[p] = values[p]
                dirtyParams.remove(p)
            }
            lastLatencyMs = ms
            setStatus("Saved Common Preset #\(slot) (\(Int(ms.rounded())) ms)", isError: false)
        } catch {
            setStatus("Save Preset #\(slot) failed: \(error.localizedDescription)", isError: true)
        }
    }

    func recallCommonPreset(slot: Int) {
        setParam(1268, value: UInt8(clamping: slot), immediate: true)
    }

    /// Ensures HX3 stays in normal MIDI transmit mode (9902=0 -> t_connect_midi)
    func ensureNormalMIDIMode() async {
        guard isConnected else { return }
        do {
            let ms = try await engine.writeParamsRAM([(9902, 0)])
            lastLatencyMs = ms
            setStatus("Normal Live MIDI Mode active (9902=0 · \(Int(ms.rounded())) ms)", isError: false)
        } catch {
            setStatus("Could not reset MIDI mode: \(error.localizedDescription)", isError: true)
        }
    }

    // MARK: - Convenience Helpers

    var transposeSemitones: Int {
        get {
            let raw = intVal(1355)
            if raw == 0 { return 0 }
            if raw <= 12 { return raw }
            if raw >= 244 { return raw - 256 }
            return 0
        }
        set {
            let clamped = max(-12, min(12, newValue))
            let encoded: UInt8 = clamped >= 0 ? UInt8(clamped) : UInt8(256 + clamped)
            setParam(1355, value: encoded, immediate: true)
        }
    }

    var reverbSelection: Int {
        get {
            let r1 = boolVal(1140) ? 1 : 0
            let r2 = boolVal(1141) ? 2 : 0
            return r1 | r2
        }
        set {
            let r1: UInt8 = (newValue & 1) != 0 ? 255 : 0
            let r2: UInt8 = (newValue & 2) != 0 ? 255 : 0
            setParamsBatch([(1140, r1), (1141, r2)])
        }
    }

    func applyRegistration(_ reg: HX3Catalog.Registration, lower: Bool) {
        let base = lower ? 1016 : 1000
        let pairs: [(Int, UInt8)] = reg.digits.enumerated().map { idx, digit in
            (base + idx, HX3Catalog.digitToMIDI(digit))
        }
        setParamsBatch(pairs)
    }

    // MARK: - Full JSON Backup & Restore

    func exportJSONBackup() async {
        var snapshot: [Int: UInt8] = values
        if isConnected {
            isSyncing = true
            if let (fullDump, _) = try? await engine.readBlocks(HX3Catalog.backupBlockRanges) {
                for (k, v) in fullDump { snapshot[k] = v }
            }
            isSyncing = false
        }

        let fmt = ISO8601DateFormatter()
        let doc = HX3BackupDocument(
            createdAt: fmt.string(from: Date()),
            deviceName: deviceInfo.deviceName,
            firmwareVersion: deviceInfo.firmwareVersion,
            fpgaDate: deviceInfo.fpgaDate,
            serialNumber: deviceInfo.serialNumber,
            organLicense: deviceInfo.organLicense,
            parameters: Dictionary(uniqueKeysWithValues: snapshot.map { (String($0.key), Int($0.value)) })
        )

        let panel = NSSavePanel()
        panel.title = "Save HX3.5 Full Backup"
        panel.allowedContentTypes = [.json]
        let dateTag = DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .none)
            .replacingOccurrences(of: "/", with: "-")
        panel.nameFieldStringValue = "HX35_Backup_\(dateTag).json"

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(doc)
            try data.write(to: url)
            setStatus("Exported \(snapshot.count) parameters to \(url.lastPathComponent)", isError: false)
        } catch {
            setStatus("Backup export failed: \(error.localizedDescription)", isError: true)
        }
    }

    func importJSONBackup(commitToEEPROM: Bool = false) async {
        let panel = NSOpenPanel()
        panel.title = "Restore HX3.5 Backup (.json)"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url)
            let doc = try JSONDecoder().decode(HX3BackupDocument.self, from: data)
            var pairs: [(Int, UInt8)] = []
            for (kStr, val) in doc.parameters {
                if let p = Int(kStr), val >= 0 && val <= 255 {
                    // Never overwrite internal read-only magic/structure flags (#1510, #1511)
                    if p == 1510 || p == 1511 { continue }
                    pairs.append((p, UInt8(val)))
                }
            }
            pairs.sort { $0.0 < $1.0 }
            for (p, v) in pairs {
                values[p] = v
                if baseline[p] != v { dirtyParams.insert(p) }
            }

            if isConnected {
                isSaving = true
                defer { isSaving = false }
                if commitToEEPROM {
                    let ms = try await engine.writeParamsEEPROM(pairs, commitDataFlash: true)
                    for (p, v) in pairs { baseline[p] = v }
                    dirtyParams.removeAll()
                    setStatus("Restored & saved \(pairs.count) params from \(url.lastPathComponent) (\(Int(ms.rounded())) ms)", isError: false)
                } else {
                    let ms = try await engine.writeParamsRAM(pairs)
                    setStatus("Loaded \(pairs.count) params into RAM from \(url.lastPathComponent) — click Save to commit (\(Int(ms.rounded())) ms)", isError: false)
                }
            } else {
                setStatus("Loaded \(pairs.count) params into Offline view from \(url.lastPathComponent)", isError: false)
            }
        } catch {
            setStatus("Restore failed: \(error.localizedDescription)", isError: true)
        }
    }

    /// Safely imports an HX3 Manager .ini file (like Abel Boquera's B3 Match Project .ini)
    /// applying ONLY sound-engine parameters (Generator, Busbars, Vibrato, Percussion, AO-28,
    /// 3-Band EQ, Rotary, Reverb, Organ Output Mix) while preserving the user's own hardware
    /// drawbar/pot/switch remaps (5000..5295), System Inits, MIDI CC Set, Split, and internal Leslie routing.
    func importHX3SoundINI(commitPermanently: Bool) async {
        let panel = NSOpenPanel()
        panel.title = commitPermanently
            ? "Import HX3 .ini (Sound Only — Save Permanently)"
            : "Import HX3 .ini (Sound Only — Audition in RAM)"
        panel.message = "Applies tonewheel, vibrato, percussion, EQ, reverb & Leslie voicing while protecting your hardware switches, pots, MIDI CC Set & Split."
        if let iniType = UTType(filenameExtension: "ini") {
            panel.allowedContentTypes = [iniType, .plainText]
        } else {
            panel.allowedContentTypes = [.plainText]
        }
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let rawData = try Data(contentsOf: url)
            let text = String(data: rawData, encoding: .windowsCP1252) ?? String(decoding: rawData, as: UTF8.self)

            var soundPairs: [(Int, UInt8)] = []
            var targetOrganSlot: UInt8 = UInt8(clamping: intVal(1265))
            var targetRotarySlot: UInt8 = UInt8(clamping: intVal(1266))

            for line in text.split(whereSeparator: \.isNewline) {
                let s = line.trimmingCharacters(in: .whitespaces)
                if s.hasPrefix("/") || s.hasPrefix("#") || !s.contains("=") { continue }
                let parts = s.split(separator: "=", maxSplits: 1)
                guard parts.count == 2,
                      let k = Int(parts[0].trimmingCharacters(in: .whitespaces)),
                      let v = Int(parts[1].trimmingCharacters(in: .whitespaces)),
                      (0...255).contains(v) else { continue }
                if k == 1265 { targetOrganSlot = UInt8(v); continue }
                if k == 1266 { targetRotarySlot = UInt8(v); continue }
                if HX3Catalog.soundOnlyINIRanges.contains(where: { $0.contains(k) }) {
                    soundPairs.append((k, UInt8(v)))
                }
            }

            guard !soundPairs.isEmpty else {
                setStatus("No HX3 sound parameters found in \(url.lastPathComponent)", isError: true)
                return
            }

            // Update local model state
            values[1265] = targetOrganSlot
            values[1266] = targetRotarySlot
            for (p, v) in soundPairs {
                values[p] = v
                if baseline[p] != v { dirtyParams.insert(p) }
            }

            guard isConnected else {
                setStatus("Loaded \(soundPairs.count) sound params from \(url.lastPathComponent) (Offline Demo)", isError: false)
                return
            }

            isSaving = true
            defer { isSaving = false }

            // Select target Organ & Rotary model FIRST so model reload does not clobber our sound edits
            var totalMs = try await engine.writeParamsRAM([(1265, targetOrganSlot), (1266, targetRotarySlot)])
            try? await Task.sleep(nanoseconds: 120_000_000)

            // Preserve this organ's current Split Point & Split Mode explicitly inside the Organ Model!
            let preservedSplitPairs: [(Int, UInt8)] = [
                (1353, byte(1353, default: 24)),
                (1354, byte(1354, default: 1)),
                (1143, byte(1143, default: 0))
            ]
            let allWritePairs = soundPairs + preservedSplitPairs

            if commitPermanently {
                totalMs += try await engine.writeParamsEEPROM(allWritePairs, commitDataFlash: true)
                totalMs += try await engine.saveOrganModel(slot: Int(targetOrganSlot))
                totalMs += try await engine.saveRotaryModel(slot: Int(targetRotarySlot))
                totalMs += try await engine.saveCommonPreset(slot: 0)
                for (p, v) in values { baseline[p] = v }
                dirtyParams.removeAll()
                lastLatencyMs = totalMs
                setStatus("Imported & saved \(soundPairs.count) sound params from \(url.lastPathComponent) (hardware preserved · \(Int(totalMs.rounded())) ms)", isError: false)
            } else {
                totalMs += try await engine.writeParamsRAM(allWritePairs)
                lastLatencyMs = totalMs
                setStatus("Auditioning \(soundPairs.count) sound params from \(url.lastPathComponent) in RAM — Save to keep (\(Int(totalMs.rounded())) ms)", isError: false)
            }
        } catch {
            setStatus("INI import failed: \(error.localizedDescription)", isError: true)
        }
    }

    // MARK: - Live MIDI Log

    private func handleLiveMIDI(_ event: LiveMIDIEvent) {
        lastMIDISummary = event.summary
        midiLog.insert(event, at: 0)
        if midiLog.count > 24 {
            midiLog.removeLast(midiLog.count - 24)
        }
    }

    func setStatus(_ text: String, isError: Bool) {
        statusMessage = text
        statusIsError = isError
    }
}
