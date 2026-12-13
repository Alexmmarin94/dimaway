import AppKit
import IOKit.pwr_mgt
import DimAwayCore

@MainActor
final class MacDisplayPower: DisplayPower {
    private var assertion: IOPMAssertionID?
    private var activity = IOPMAssertionID(0)
    private var command: Process?

    func holdSystemAwake() -> Bool {
        guard assertion == nil else { return false }
        var id = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn), "DimAway display sleep" as CFString, &id)
        guard result == kIOReturnSuccess else { return false }
        assertion = id
        return true
    }

    // Only the display-only, one-shot operation. No settings changes or shell.
    static func sleepCommand() -> Process {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["displaysleepnow"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        return process
    }

    func requestDisplaySleep() -> Bool {
        guard assertion != nil else { return false }
        let task = Self.sleepCommand()
        do {
            try task.run()
            command = task
            // NSWorkspace notifications confirm sleep and wake, not exit status.
            return true
        } catch { return false }
    }

    func requestWake() {
        if let command, command.isRunning { command.terminate() }
        _ = IOPMAssertionDeclareUserActivity("DimAway restore displays" as CFString,
                                             kIOPMUserActiveLocal, &activity)
    }

    func releaseSystem() {
        if let command, command.isRunning { command.terminate() }
        command = nil
        if let assertion { IOPMAssertionRelease(assertion) }
        assertion = nil
    }
}
