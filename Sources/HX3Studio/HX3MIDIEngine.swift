import Foundation
import CoreMIDI

struct MIDIEndpointInfo: Identifiable, Hashable {
    let id: MIDIUniqueID
    let ref: MIDIEndpointRef
    let name: String
}

struct LiveMIDIEvent: Identifiable {
    let id = UUID()
    let timestamp: Date
    let channel: Int
    let kind: String
    let data1: Int
    let data2: Int
    let summary: String
}

struct HX3DeviceInfo {
    var deviceName: String = "HX3.5 Sound Engine"
    var firmwareVersion: String = ""
    var fpgaDate: String = ""
    var serialNumber: String = ""
    var organLicense: String = ""
    var rawIdentity: String = ""
}

enum HX3MIDIError: LocalizedError {
    case notConnected
    case timeout
    case deviceError(UInt8)
    case malformedReply

    var errorDescription: String? {
        switch self {
        case .notConnected: return "HX3 not connected"
        case .timeout: return "No SysEx reply from HX3 (timeout)"
        case .deviceError(let code): return String(format: "HX3 returned error flags 0x%02X", code)
        case .malformedReply: return "Unexpected SysEx reply format"
        }
    }
}

private final class SysexSendBox {
    let bytes: [UInt8]
    let requestPtr: UnsafeMutablePointer<MIDISysexSendRequest>
    let dataPtr: UnsafeMutablePointer<UInt8>

    init(destination: MIDIEndpointRef, bytes: [UInt8]) {
        self.bytes = bytes
        self.dataPtr = UnsafeMutablePointer<UInt8>.allocate(capacity: bytes.count)
        self.dataPtr.initialize(from: bytes, count: bytes.count)
        self.requestPtr = UnsafeMutablePointer<MIDISysexSendRequest>.allocate(capacity: 1)
        self.requestPtr.initialize(to: MIDISysexSendRequest(
            destination: destination,
            data: UnsafePointer(dataPtr),
            bytesToSend: UInt32(bytes.count),
            complete: false,
            reserved: (0, 0, 0),
            completionProc: sysexCompletionProc,
            completionRefCon: nil
        ))
    }

    deinit {
        requestPtr.deinitialize(count: 1)
        requestPtr.deallocate()
        dataPtr.deinitialize(count: bytes.count)
        dataPtr.deallocate()
    }
}

private func sysexCompletionProc(_ request: UnsafeMutablePointer<MIDISysexSendRequest>) {
    if let refCon = request.pointee.completionRefCon {
        Unmanaged<SysexSendBox>.fromOpaque(refCon).release()
    }
}

final class HX3MIDIEngine: @unchecked Sendable {
    private var client: MIDIClientRef = 0
    private var inputPort: MIDIPortRef = 0
    private var connectedSource: MIDIEndpointRef = 0
    private var connectedDestination: MIDIEndpointRef = 0

    private let ioQueue = DispatchQueue(label: "com.boquera.hx3studio.sysex", qos: .userInitiated)
    private let stateLock = NSLock()

    // SysEx reassembly buffer (accessed from CoreMIDI high-priority callback)
    private var inSysex = false
    private var sysexBuffer: [UInt8] = []
    private var expectedPredicate: (([UInt8]) -> Bool)?
    private var receivedReply: [UInt8]?
    private var replySemaphore: DispatchSemaphore?

    // Callbacks delivered on main queue
    var onEndpointsChanged: (() -> Void)?
    var onLiveMIDIEvent: ((LiveMIDIEvent) -> Void)?

    private(set) var availableSources: [MIDIEndpointInfo] = []
    private(set) var availableDestinations: [MIDIEndpointInfo] = []
    private(set) var selectedSourceID: MIDIUniqueID?
    private(set) var selectedDestinationID: MIDIUniqueID?

    var isConnected: Bool {
        stateLock.lock()
        defer { stateLock.unlock() }
        return connectedSource != 0 && connectedDestination != 0
    }

    init() {
        setupCoreMIDI()
        refreshEndpoints()
    }

    deinit {
        disconnect()
        if inputPort != 0 { MIDIPortDispose(inputPort) }
        if client != 0 { MIDIClientDispose(client) }
    }

    private func setupCoreMIDI() {
        let status = MIDIClientCreateWithBlock("HX3StudioClient" as CFString, &client) { [weak self] notificationPtr in
            let msgID = notificationPtr.pointee.messageID
            if msgID == .msgSetupChanged || msgID == .msgObjectAdded || msgID == .msgObjectRemoved {
                DispatchQueue.main.async {
                    self?.refreshEndpoints()
                    self?.onEndpointsChanged?()
                }
            }
        }
        guard status == noErr else { return }

        MIDIInputPortCreateWithBlock(client, "HX3StudioInput" as CFString, &inputPort) { [weak self] packetListPtr, _ in
            self?.handleMIDIPacketList(packetListPtr)
        }
    }

    private static func endpointName(_ endpoint: MIDIEndpointRef) -> String {
        var nameRef: Unmanaged<CFString>?
        if MIDIObjectGetStringProperty(endpoint, kMIDIPropertyDisplayName, &nameRef) == noErr,
           let s = nameRef?.takeRetainedValue() as String?, !s.isEmpty {
            return s
        }
        if MIDIObjectGetStringProperty(endpoint, kMIDIPropertyName, &nameRef) == noErr,
           let s = nameRef?.takeRetainedValue() as String?, !s.isEmpty {
            return s
        }
        return "MIDI Device"
    }

    private static func endpointUniqueID(_ endpoint: MIDIEndpointRef, fallback: Int) -> MIDIUniqueID {
        var uid: MIDIUniqueID = 0
        if MIDIObjectGetIntegerProperty(endpoint, kMIDIPropertyUniqueID, &uid) == noErr, uid != 0 {
            return uid
        }
        return MIDIUniqueID(fallback)
    }

    func refreshEndpoints() {
        var srcs: [MIDIEndpointInfo] = []
        let srcCount = MIDIGetNumberOfSources()
        for i in 0..<srcCount {
            let ref = MIDIGetSource(i)
            let name = Self.endpointName(ref)
            let uid = Self.endpointUniqueID(ref, fallback: i + 1)
            srcs.append(MIDIEndpointInfo(id: uid, ref: ref, name: name))
        }

        var dsts: [MIDIEndpointInfo] = []
        let dstCount = MIDIGetNumberOfDestinations()
        for i in 0..<dstCount {
            let ref = MIDIGetDestination(i)
            let name = Self.endpointName(ref)
            let uid = Self.endpointUniqueID(ref, fallback: i + 1000)
            dsts.append(MIDIEndpointInfo(id: uid, ref: ref, name: name))
        }

        availableSources = srcs
        availableDestinations = dsts

        // Verify current connection still exists
        if let sID = selectedSourceID, !srcs.contains(where: { $0.id == sID }) {
            disconnect()
        }
        if let dID = selectedDestinationID, !dsts.contains(where: { $0.id == dID }) {
            disconnect()
        }
    }

    @discardableResult
    func autoConnectHX3() -> Bool {
        refreshEndpoints()
        let matcher: (MIDIEndpointInfo) -> Bool = { info in
            let upper = info.name.uppercased()
            return upper.contains("HX3")
        }
        guard let src = availableSources.first(where: matcher),
              let dst = availableDestinations.first(where: matcher) else {
            return false
        }
        return connect(sourceID: src.id, destinationID: dst.id)
    }

    @discardableResult
    func connect(sourceID: MIDIUniqueID, destinationID: MIDIUniqueID) -> Bool {
        disconnect()
        guard let src = availableSources.first(where: { $0.id == sourceID }),
              let dst = availableDestinations.first(where: { $0.id == destinationID }) else {
            return false
        }
        let status = MIDIPortConnectSource(inputPort, src.ref, nil)
        guard status == noErr else { return false }

        stateLock.lock()
        connectedSource = src.ref
        connectedDestination = dst.ref
        selectedSourceID = src.id
        selectedDestinationID = dst.id
        inSysex = false
        sysexBuffer.removeAll(keepingCapacity: true)
        stateLock.unlock()
        return true
    }

    func disconnect() {
        stateLock.lock()
        let oldSrc = connectedSource
        connectedSource = 0
        connectedDestination = 0
        selectedSourceID = nil
        selectedDestinationID = nil
        inSysex = false
        sysexBuffer.removeAll(keepingCapacity: true)
        stateLock.unlock()

        if oldSrc != 0 && inputPort != 0 {
            MIDIPortDisconnectSource(inputPort, oldSrc)
        }
    }

    // MARK: - Incoming MIDI Parsing

    private func handleMIDIPacketList(_ packetListPtr: UnsafePointer<MIDIPacketList>) {
        var packet = packetListPtr.pointee.packet
        let numPackets = packetListPtr.pointee.numPackets

        for _ in 0..<numPackets {
            let length = Int(packet.length)
            if length > 0 {
                withUnsafeBytes(of: &packet.data) { raw in
                    let bytes = raw.bindMemory(to: UInt8.self)
                    processIncomingBytes(bytes, count: min(length, bytes.count))
                }
            }
            packet = MIDIPacketNext(&packet).pointee
        }
    }

    private func processIncomingBytes(_ bytes: UnsafeBufferPointer<UInt8>, count: Int) {
        var i = 0
        while i < count {
            let b = bytes[i]

            if b == 0xF0 {
                stateLock.lock()
                inSysex = true
                sysexBuffer.removeAll(keepingCapacity: true)
                sysexBuffer.append(0xF0)
                stateLock.unlock()
                i += 1
                continue
            }

            stateLock.lock()
            let currentlyInSysex = inSysex
            stateLock.unlock()

            if currentlyInSysex {
                if b >= 0xF8 {
                    // Real-time byte inside SysEx: ignore
                    i += 1
                    continue
                }
                stateLock.lock()
                sysexBuffer.append(b)
                if b == 0xF7 {
                    let completed = sysexBuffer
                    sysexBuffer.removeAll(keepingCapacity: true)
                    inSysex = false
                    if let pred = expectedPredicate, pred(completed) {
                        receivedReply = completed
                        expectedPredicate = nil
                        replySemaphore?.signal()
                    }
                } else if b >= 0x80 {
                    // Aborted SysEx by another status byte
                    inSysex = false
                    sysexBuffer.removeAll(keepingCapacity: true)
                }
                stateLock.unlock()
                i += 1
                continue
            }

            // Standard Channel MIDI messages (for Live MIDI Monitor)
            let statusType = b & 0xF0
            let ch = Int(b & 0x0F) + 1
            if (statusType == 0xB0 || statusType == 0x90 || statusType == 0x80) && i + 2 < count {
                let d1 = Int(bytes[i + 1])
                let d2 = Int(bytes[i + 2])
                let event: LiveMIDIEvent
                if statusType == 0xB0 {
                    event = LiveMIDIEvent(
                        timestamp: Date(),
                        channel: ch,
                        kind: "CC",
                        data1: d1,
                        data2: d2,
                        summary: "Ch\(ch)  CC \(d1) = \(d2)"
                    )
                } else if statusType == 0x90 && d2 > 0 {
                    event = LiveMIDIEvent(
                        timestamp: Date(),
                        channel: ch,
                        kind: "NoteOn",
                        data1: d1,
                        data2: d2,
                        summary: "Ch\(ch)  Note \(Self.midiNoteName(d1)) vel \(d2)"
                    )
                } else {
                    event = LiveMIDIEvent(
                        timestamp: Date(),
                        channel: ch,
                        kind: "NoteOff",
                        data1: d1,
                        data2: d2,
                        summary: "Ch\(ch)  NoteOff \(Self.midiNoteName(d1))"
                    )
                }
                DispatchQueue.main.async { [weak self] in
                    self?.onLiveMIDIEvent?(event)
                }
                i += 3
                continue
            } else if statusType == 0xC0 && i + 1 < count {
                let d1 = Int(bytes[i + 1])
                let event = LiveMIDIEvent(
                    timestamp: Date(),
                    channel: ch,
                    kind: "PC",
                    data1: d1,
                    data2: 0,
                    summary: "Ch\(ch)  Program Change #\(d1)"
                )
                DispatchQueue.main.async { [weak self] in
                    self?.onLiveMIDIEvent?(event)
                }
                i += 2
                continue
            }

            i += 1
        }
    }

    private static func midiNoteName(_ note: Int) -> String {
        let names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        let n = max(0, min(127, note))
        return "\(names[n % 12])\((n / 12) - 1)"
    }

    // MARK: - Low-Level SysEx Transaction

    private static func encode14(_ value: Int) -> (UInt8, UInt8) {
        let clamped = max(0, min(16383, value))
        return (UInt8((clamped >> 7) & 0x7F), UInt8(clamped & 0x7F))
    }

    private static func decode14(_ msb: UInt8, _ lsb: UInt8) -> Int {
        (Int(msb & 0x7F) << 7) | Int(lsb & 0x7F)
    }

    private func sendAndWait(
        payload: [UInt8],
        timeoutMs: Int = 350,
        matcher: @escaping ([UInt8]) -> Bool
    ) throws -> ([UInt8], Double) {
        stateLock.lock()
        let dst = connectedDestination
        stateLock.unlock()

        guard dst != 0 else { throw HX3MIDIError.notConnected }

        let sem = DispatchSemaphore(value: 0)
        stateLock.lock()
        receivedReply = nil
        expectedPredicate = matcher
        replySemaphore = sem
        stateLock.unlock()

        let box = SysexSendBox(destination: dst, bytes: payload)
        let retained = Unmanaged.passRetained(box)
        box.requestPtr.pointee.completionRefCon = retained.toOpaque()
        box.requestPtr.pointee.completionProc = sysexCompletionProc

        let t0 = CFAbsoluteTimeGetCurrent()
        let sendStatus = MIDISendSysex(box.requestPtr)
        if sendStatus != noErr {
            retained.release()
            stateLock.lock()
            expectedPredicate = nil
            replySemaphore = nil
            stateLock.unlock()
            throw HX3MIDIError.notConnected
        }

        let waitResult = sem.wait(timeout: .now() + .milliseconds(timeoutMs))
        let elapsedMs = (CFAbsoluteTimeGetCurrent() - t0) * 1000.0

        stateLock.lock()
        let reply = receivedReply
        expectedPredicate = nil
        replySemaphore = nil
        receivedReply = nil
        stateLock.unlock()

        if waitResult == .timedOut || reply == nil {
            throw HX3MIDIError.timeout
        }
        return (reply!, elapsedMs)
    }

    // MARK: - High-Level HX3.5 v5.840 SysEx Commands (Async)

    /// Device ID inquiry: F0 00 20 04 00 00 F7 -> F0 00 20 04 00 01 33 <16B name><8B ver><8B fpga> F7
    func requestDeviceInfo() async throws -> (HX3DeviceInfo, Double) {
        try await withCheckedThrowingContinuation { cont in
            ioQueue.async {
                do {
                    let req: [UInt8] = [0xF0, 0x00, 0x20, 0x04, 0x00, 0x00, 0xF7]
                    let (rep, ms) = try self.sendAndWait(payload: req, timeoutMs: 450) { bytes in
                        bytes.count >= 12 &&
                        bytes[0] == 0xF0 && bytes[1] == 0x00 && bytes[2] == 0x20 &&
                        bytes[3] == 0x04 && bytes[4] == 0x00 && bytes[5] == 0x01 && bytes[6] == 0x33
                    }
                    let asciiBytes = Array(rep[7..<(rep.count - 1)])
                    let fullStr = String(bytes: asciiBytes.map { ($0 >= 32 && $0 < 127) ? $0 : 32 }, encoding: .ascii)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? "HX3.5"

                    var info = HX3DeviceInfo()
                    info.rawIdentity = fullStr
                    if asciiBytes.count >= 32 {
                        let namePart = String(bytes: asciiBytes[0..<16], encoding: .ascii)?.trimmingCharacters(in: .whitespaces) ?? "HX3.5"
                        let verPart = String(bytes: asciiBytes[16..<24], encoding: .ascii)?.trimmingCharacters(in: .whitespaces) ?? ""
                        let fpgaPart = String(bytes: asciiBytes[24..<32], encoding: .ascii)?.trimmingCharacters(in: .whitespaces) ?? ""
                        info.deviceName = namePart.isEmpty ? "HX3.5" : namePart
                        info.firmwareVersion = verPart
                        info.fpgaDate = fpgaPart
                    } else {
                        info.deviceName = fullStr
                    }

                    // Also read Serial (#9952) and Organ License (#9950) via $17 text query
                    if let ser = try? self.readTextParamSync(9952) {
                        info.serialNumber = ser.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
                    }
                    if let lic = try? self.readTextParamSync(9950) {
                        info.organLicense = lic.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
                    }
                    cont.resume(returning: (info, ms))
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }

    private func readTextParamSync(_ param: Int) throws -> String {
        let (pHi, pLo) = Self.encode14(param)
        let req: [UInt8] = [0xF0, 0x00, 0x20, 0x04, 0x33, 0x17, pHi, pLo, 0xF7]
        let (rep, _) = try sendAndWait(payload: req, timeoutMs: 300) { bytes in
            bytes.count >= 8 && bytes[0] == 0xF0 && bytes[1] == 0x00 &&
            bytes[2] == 0x20 && bytes[4] == 0x33 && bytes[5] == 0x18
        }
        var chars: [UInt8] = []
        for idx in 6..<(rep.count - 1) {
            let c = rep[idx]
            if c == 0 { break }
            if c >= 32 && c < 127 { chars.append(c) }
        }
        return String(bytes: chars, encoding: .ascii) ?? ""
    }

    func readTextParam(_ param: Int) async throws -> String {
        try await withCheckedThrowingContinuation { cont in
            ioQueue.async {
                do {
                    let str = try self.readTextParamSync(param)
                    cont.resume(returning: str)
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }

    /// Fast block read ($09 -> $0A): reads `count` consecutive parameters starting at `start`
    private func readBlockSync(start: Int, count: Int) throws -> ([Int: UInt8], Double) {
        let (pHi, pLo) = Self.encode14(start)
        let (nHi, nLo) = Self.encode14(count)
        let req: [UInt8] = [0xF0, 0x00, 0x20, 0x04, 0x33, 0x09, pHi, pLo, nHi, nLo, 0xF7]
        let (rep, ms) = try sendAndWait(payload: req, timeoutMs: 400) { bytes in
            bytes.count >= 10 &&
            bytes[0] == 0xF0 && bytes[1] == 0x00 && bytes[2] == 0x20 &&
            bytes[3] == 0x04 && bytes[4] == 0x33 && bytes[5] == 0x0A
        }

        let replyStart = Self.decode14(rep[6], rep[7])
        var result: [Int: UInt8] = [:]
        var idx = 8
        var offset = 0
        while idx + 1 < rep.count - 1 && offset < count {
            let val = Self.decode14(rep[idx], rep[idx + 1])
            result[replyStart + offset] = UInt8(val & 0xFF)
            idx += 2
            offset += 1
        }
        return (result, ms)
    }

    func readBlocks(_ ranges: [(start: Int, count: Int)]) async throws -> ([Int: UInt8], Double) {
        try await withCheckedThrowingContinuation { cont in
            ioQueue.async {
                var all: [Int: UInt8] = [:]
                var totalMs = 0.0
                do {
                    for r in ranges {
                        let (chunk, ms) = try self.readBlockSync(start: r.start, count: r.count)
                        for (k, v) in chunk { all[k] = v }
                        totalMs += ms
                    }
                    cont.resume(returning: (all, totalMs / Double(max(1, ranges.count))))
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }

    func readSingleParam(_ param: Int) async throws -> (UInt8, Double) {
        try await withCheckedThrowingContinuation { cont in
            ioQueue.async {
                do {
                    let (pHi, pLo) = Self.encode14(param)
                    let req: [UInt8] = [0xF0, 0x00, 0x20, 0x04, 0x33, 0x05, pHi, pLo, 0xF7]
                    let (rep, ms) = try self.sendAndWait(payload: req, timeoutMs: 300) { bytes in
                        bytes.count >= 11 &&
                        bytes[0] == 0xF0 && bytes[1] == 0x00 && bytes[2] == 0x20 &&
                        bytes[3] == 0x04 && bytes[4] == 0x33 && bytes[5] == 0x06
                    }
                    let val = Self.decode14(rep[8], rep[9])
                    cont.resume(returning: (UInt8(val & 0xFF), ms))
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }

    /// Write one or more (param, value) pairs via $07 -> waits for $02 ACK
    private func writePairsSync(_ pairs: [(Int, UInt8)], timeoutMs: Int = 450) throws -> Double {
        guard !pairs.isEmpty else { return 0 }
        var totalMs = 0.0
        let chunkSize = 12 // 12 * 4 + 7 = 55 bytes (well inside 256-byte SysExArray)
        var offset = 0
        while offset < pairs.count {
            let end = min(offset + chunkSize, pairs.count)
            var msg: [UInt8] = [0xF0, 0x00, 0x20, 0x04, 0x33, 0x07]
            for (p, v) in pairs[offset..<end] {
                let (pHi, pLo) = Self.encode14(p)
                let (vHi, vLo) = Self.encode14(Int(v))
                msg.append(contentsOf: [pHi, pLo, vHi, vLo])
            }
            msg.append(0xF7)
            let (rep, ms) = try sendAndWait(payload: msg, timeoutMs: timeoutMs) { bytes in
                bytes.count >= 8 &&
                bytes[0] == 0xF0 && bytes[1] == 0x00 && bytes[2] == 0x20 &&
                bytes[3] == 0x04 && bytes[4] == 0x33 && bytes[5] == 0x02
            }
            let errFlags = rep[6]
            if (errFlags & 0x3F) != 0 {
                throw HX3MIDIError.deviceError(errFlags)
            }
            totalMs += ms
            offset = end
        }
        return totalMs
    }

    /// Live RAM parameter write ($07 with EEunlocked = false)
    func writeParamsRAM(_ pairs: [(Int, UInt8)]) async throws -> Double {
        try await withCheckedThrowingContinuation { cont in
            ioQueue.async {
                do {
                    let ms = try self.writePairsSync(pairs)
                    cont.resume(returning: ms)
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }

    /// Permanent EEPROM store: 250=1 (WEN=1) -> write pairs -> 250=0 (WEN=0) -> optional 906=1 (DataFlash commit)
    func writeParamsEEPROM(_ pairs: [(Int, UInt8)], commitDataFlash: Bool = true) async throws -> Double {
        try await withCheckedThrowingContinuation { cont in
            ioQueue.async {
                do {
                    var totalMs = 0.0
                    totalMs += try self.writePairsSync([(250, 1)], timeoutMs: 500)
                    if !pairs.isEmpty {
                        totalMs += try self.writePairsSync(pairs, timeoutMs: 800)
                    }
                    totalMs += try self.writePairsSync([(250, 0)], timeoutMs: 500)
                    if commitDataFlash {
                        // 906=1 erases and writes 4KB EEPROM snapshot to DataFlash (~150-600ms)
                        totalMs += try self.writePairsSync([(906, 1)], timeoutMs: 2000)
                    }
                    cont.resume(returning: totalMs)
                } catch {
                    // Always attempt to re-lock EEPROM if anything failed mid-flight
                    _ = try? self.writePairsSync([(250, 0)], timeoutMs: 300)
                    cont.resume(throwing: error)
                }
            }
        }
    }

    /// Send ASCII Parser Command via $03 -> $02 ACK (e.g. preset rename 9801="Jazz B3")
    func sendASCIICommand(_ command: String, timeoutMs: Int = 800) async throws -> Double {
        try await withCheckedThrowingContinuation { cont in
            ioQueue.async {
                do {
                    var msg: [UInt8] = [0xF0, 0x00, 0x20, 0x04, 0x33, 0x03]
                    for b in command.utf8 where b >= 32 && b < 127 {
                        msg.append(b)
                    }
                    msg.append(0xF7)
                    let (rep, ms) = try self.sendAndWait(payload: msg, timeoutMs: timeoutMs) { bytes in
                        bytes.count >= 8 &&
                        bytes[0] == 0xF0 && bytes[1] == 0x00 && bytes[2] == 0x20 &&
                        bytes[3] == 0x04 && bytes[4] == 0x33 && bytes[5] == 0x02
                    }
                    let errFlags = rep[6]
                    if (errFlags & 0x3F) != 0 {
                        throw HX3MIDIError.deviceError(errFlags)
                    }
                    cont.resume(returning: ms)
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }

    /// Save Common Preset N (0..99, 0 = Startup Preset) via 900=N, optionally setting name (for N > 0)
    func saveCommonPreset(slot: Int, name: String? = nil) async throws -> Double {
        let clamped = max(0, min(99, slot))
        var ms = try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Double, Error>) in
            ioQueue.async {
                do {
                    let t = try self.writePairsSync([(900, UInt8(clamped))], timeoutMs: 1500)
                    cont.resume(returning: t)
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
        if clamped > 0, let rawName = name?.trimmingCharacters(in: .whitespacesAndNewlines), !rawName.isEmpty {
            let safeName = String(rawName.replacingOccurrences(of: "\"", with: "'").prefix(15))
            ms += try await sendASCIICommand("\(9800 + clamped)=\"\(safeName)\"", timeoutMs: 1000)
        }
        return ms
    }

    /// Save Organ Model M (0..15) via 908=M
    func saveOrganModel(slot: Int) async throws -> Double {
        let clamped = max(0, min(15, slot))
        return try await withCheckedThrowingContinuation { cont in
            ioQueue.async {
                do {
                    let t = try self.writePairsSync([(908, UInt8(clamped))], timeoutMs: 1500)
                    cont.resume(returning: t)
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }

    /// Save Rotary Speaker Model M (0..15) via 909=M
    func saveRotaryModel(slot: Int) async throws -> Double {
        let clamped = max(0, min(15, slot))
        return try await withCheckedThrowingContinuation { cont in
            ioQueue.async {
                do {
                    let t = try self.writePairsSync([(909, UInt8(clamped))], timeoutMs: 1500)
                    cont.resume(returning: t)
                } catch {
                    cont.resume(throwing: error)
                }
            }
        }
    }
}
