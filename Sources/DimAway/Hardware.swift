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

    static func run(_ display: Display, target: Brightness? = nil) async -> BrightnessProbe {
        guard let key = display.key, let executable = Bundle.main.executableURL else { return .noRoute }
        let job = Hardware(id: display.id, key: key, target: target)
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                continuation.resume(returning: job.runWorker(executable))
            }
        }
    }

    private func runWorker(_ executable: URL) -> BrightnessProbe {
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
                return .timeout
            }
            guard process.terminationStatus == 0 else { return .unavailable }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return try JSONDecoder().decode(BrightnessProbe.self, from: data)
        } catch { return .unavailable }
    }

    private var connected: Bool {
        CGDisplayIsOnline(id) != 0 && displayKey(id) == key
    }

    private func readNative() -> Brightness? {
        var value: Float = -1
        guard DAReadNative(id, &value), (0...1).contains(value) else { return nil }
        return .native(value)
    }

    private func readDDC(_ bus: OpaquePointer) -> BrightnessProbe {
        var failure = BrightnessProbe.noReply
        for attempt in 0..<3 {
            if attempt > 0 { usleep(50000) }
            guard connected else { return .noRoute }
            var bytes = [UInt8](repeating: 0, count: 12)
            if DATransfer(bus, Luminance.query, 4, &bytes, Int32(attempt)) {
                let result = Luminance.probe(bytes)
                if result.value != nil || result == .unsupported { return result }
                if result == .invalidReply { failure = result }
            }
        }
        return failure
    }

    func perform() -> BrightnessProbe {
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

        guard let bus = DAOpenBus(id) else { return .noRoute }
        defer { DACloseBus(bus) }
        let before = readDDC(bus)
        guard case .ddc(let value, let maximum) = target else { return before }
        guard case .ddc(let current, let limit) = before.value else { return before }
        guard maximum == limit else { return .invalidReply }
        if value == current { return before }
        guard connected else { return .noRoute }
        _ = DATransfer(bus, Luminance.set(value), 6, nil, 0)
        usleep(150000)
        let actual = readDDC(bus)
        // Retry only when a valid reply confirms the previous setting.
        guard actual == before, connected else { return actual }
        _ = DATransfer(bus, Luminance.set(value), 6, nil, 0)
        usleep(250000)
        return readDDC(bus)
    }
}
