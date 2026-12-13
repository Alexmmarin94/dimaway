import AppKit
import DimAwayCore
import DisplayBridge

func displayKey(_ id: CGDirectDisplayID) -> String? {
    guard let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return nil }
    let identity = CFUUIDCreateString(nil, uuid) as String
    return "\(identity):\(CGDisplayVendorNumber(id)):\(CGDisplayModelNumber(id)):\(CGDisplaySerialNumber(id))"
}

/// Keep private APIs and potentially stalled I²C calls out of the UI process.
/// The subprocess reads back the same channel, even after a failed send.
struct Hardware: Codable {
    let id: UInt32
    let key: String
    let target: Brightness?

    let preferred: DDCProfile?
    let alternate: Bool

    struct Result: Codable {
        let probe: BrightnessProbe
        let profile: DDCProfile?

        init(_ probe: BrightnessProbe, profile: DDCProfile? = nil) {
            self.probe = probe
            self.profile = profile
        }
    }

    static func run(_ display: Display, target: Brightness?, preferred: DDCProfile?, alternate: Bool) async -> Result {
        guard let key = display.key, let executable = Bundle.main.executableURL else { return Result(.noRoute) }
        let job = Hardware(id: display.id, key: key, target: target, preferred: preferred, alternate: alternate)
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                continuation.resume(returning: job.runWorker(executable))
            }
        }
    }

    private func runWorker(_ executable: URL) -> Result {
        let process = Process()
        process.executableURL = executable
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        let done = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in done.signal() }
        do {
            process.arguments = ["--hardware", try JSONEncoder().encode(self).base64EncodedString()]
            try process.run()
            if done.wait(timeout: .now() + 3) == .timedOut {
                if process.isRunning { kill(process.processIdentifier, SIGKILL) }
                return Result(.timeout)
            }
            guard process.terminationStatus == 0 else { return Result(.unavailable) }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return try JSONDecoder().decode(Result.self, from: data)
        } catch { return Result(.unavailable) }
    }

    private var connected: Bool {
        CGDisplayIsOnline(id) != 0 && displayKey(id) == key
    }

    private func readNative() -> Brightness? {
        var value: Float = -1
        guard DAReadNative(id, &value), (0...1).contains(value) else { return nil }
        return .native(value)
    }

    private func readDDC(_ bus: OpaquePointer, reader: inout DDCReader) -> BrightnessProbe {
        var first = true
        return reader.read { profile in
            if !first { usleep(50000) }
            first = false
            guard connected else { return .disconnected }
            for _ in 0..<(profile.repeatQuery ? 2 : 1) {
                guard DASendLuminance(bus, profile.query, 4) else { return .sendFailed }
            }
            usleep(profile.delayMS * 1000)
            var reply = [UInt8](repeating: 0, count: profile.length)
            guard DAReadReply(bus, profile.offset, &reply, UInt32(profile.length)) else { return .readFailed }
            guard connected else { return .disconnected }
            return .received(reply)
        }
    }

    func perform() -> Result {
        var reader = DDCReader(preferred: preferred)
        let probe = perform(reader: &reader)
        return Result(probe, profile: probe.value == nil ? nil : reader.preferred)
    }

    private func perform(reader: inout DDCReader) -> BrightnessProbe {
        guard connected else { return .noRoute }
        if let target, !target.valid { return .invalidReply }
        if target == nil, let level = readNative() { return .measured(level) }
        if case .native(let value) = target {
            guard let before = readNative(), connected else { return .unavailable }
            if before.matches(target) { return .measured(before) }
            _ = DAWriteNative(id, value)
            usleep(180000)
            guard connected, let actual = readNative() else { return .unavailable }
            return .measured(actual)
        }

        guard let bus = DAOpenBus(id, alternate) else { return .noRoute }
        defer { DACloseBus(bus) }
        let before = readDDC(bus, reader: &reader)
        // An explicit alternate HDMI route needs two matching measurements
        // before it is trusted. No speculative brightness writes.
        if alternate, before.value != nil {
            usleep(50000)
            let confirmation = readDDC(bus, reader: &reader)
            guard confirmation == before else {
                return confirmation.value == nil ? confirmation : .invalidReply
            }
        }
        guard case .ddc(let value, let maximum) = target else { return before }
        guard case .ddc(let current, let limit) = before.value else { return before }
        guard maximum == limit else { return .invalidReply }
        if value == current { return before }
        guard connected else { return .noRoute }
        _ = DASendLuminance(bus, Luminance.set(value), 6)
        usleep(150000)
        let actual = readDDC(bus, reader: &reader)
        // Retry only when a valid reply confirms the previous setting.
        guard actual == before, connected else { return actual }
        _ = DASendLuminance(bus, Luminance.set(value), 6)
        usleep(250000)
        return readDDC(bus, reader: &reader)
    }
}
