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

    static func run(_ display: Display, target: Brightness? = nil) async -> Brightness? {
        guard let key = display.key, let executable = Bundle.main.executableURL else { return nil }
        let job = Hardware(id: display.id, key: key, target: target)
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                continuation.resume(returning: job.runWorker(executable))
            }
        }
    }

    private func runWorker(_ executable: URL) -> Brightness? {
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
            if done.wait(timeout: .now() + 2) == .timedOut {
                if process.isRunning { kill(process.processIdentifier, SIGKILL) }
                return nil
            }
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return try JSONDecoder().decode(Brightness.self, from: data)
        } catch { return nil }
    }

    private var connected: Bool {
        CGDisplayIsOnline(id) != 0 && displayKey(id) == key
    }

    private func readNative() -> Brightness? {
        var value: Float = -1
        guard DAReadNative(id, &value), (0...1).contains(value) else { return nil }
        return .native(value)
    }

    private func readDDC() -> Brightness? {
        var bytes = [UInt8](repeating: 0, count: 12)
        for attempt in 0..<3 {
            if attempt > 0 { usleep(50000) }
            guard connected else { return nil }
            if DATransfer(id, Luminance.query, 4, &bytes), let reading = Luminance.decode(bytes) {
                return reading
            }
        }
        return nil
    }

    func perform() -> Brightness? {
        guard connected else { return nil }
        guard let target else { return readNative() ?? readDDC() }
        guard target.valid else { return nil }
        switch target {
        case .native(let value):
            guard let before = readNative(), connected else { return nil }
            if target.matches(before) { return before }
            _ = DAWriteNative(id, value)
            usleep(180000)
            return connected ? readNative() : nil
        case .ddc(let value, let maximum):
            guard case .ddc(let current, let limit) = readDDC(), maximum == limit, connected else { return nil }
            if value == current { return target }
            _ = DATransfer(id, Luminance.set(value), 6, nil)
            usleep(150000)
            return readDDC()
        }
    }
}
