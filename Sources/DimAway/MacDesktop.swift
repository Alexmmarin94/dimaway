import AppKit
import Carbon.HIToolbox
import IOKit.pwr_mgt
import DimAwayCore

extension NSScreen {
    var displayID: CGDirectDisplayID? {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }
}

/// Consume both clicks before removing the panel so the second mouse-up
/// cannot reach an app underneath. Each screen starts with fresh state.
final class WakeView: NSView {
    var onWake: (() -> Void)?
    private var detector = DoubleClick()
    private var press: NSPoint?

    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with event: NSEvent) {
        if event.keyCode != UInt16(kVK_Space) { super.keyDown(with: event) }
    }
    override func keyUp(with event: NSEvent) {
        guard event.keyCode == UInt16(kVK_Space),
              event.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty else {
            super.keyUp(with: event)
            return
        }
        onWake?()
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { press = event.locationInWindow }
    override func mouseUp(with event: NSEvent) {
        guard let start = press else { return }
        press = nil
        let point = event.locationInWindow
        guard hypot(point.x - start.x, point.y - start.y) <= 6 else {
            detector = DoubleClick()
            return
        }
        if detector.release(at: event.timestamp, x: point.x, y: point.y,
                            interval: NSEvent.doubleClickInterval) {
            onWake?()
        }
    }
}

private final class WakePanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
final class MacDesktop: Desktop {
    var onWake: (() -> Void)?
    private let space = SpaceShortcut()
    private var globalSpace = false
    private var panels = [NSPanel]()
    private var assertions = [IOPMAssertionID]()
    private var hiddenCursor: CGDirectDisplayID?

    var displays: [Display] {
        NSScreen.screens.compactMap { screen in
            guard let id = screen.displayID else { return nil }
            return Display(id: id, name: screen.localizedName, key: displayKey(id),
                           portrait: screen.frame.height > screen.frame.width)
        }
    }

    // Keep only successful framing hints. Always read live brightness and
    // resolve the current bus again before touching any display.
    private var profiles: [String: DDCProfile] = [:]

    private func hardware(_ display: Display, alternate: Bool, target: Brightness? = nil) async -> BrightnessProbe {
        guard let key = display.key else { return .noRoute }
        let result = await Hardware.run(display, target: target, preferred: profiles[key], alternate: alternate)
        if let profile = result.profile { profiles[key] = profile }
        return result.probe
    }

    func readBrightness(_ display: Display, alternate: Bool) async -> BrightnessProbe {
        await hardware(display, alternate: alternate)
    }

    func setBrightness(_ value: Brightness, on display: Display, alternate: Bool) async -> Brightness? {
        (await hardware(display, alternate: alternate, target: value)).value
    }

    func readGamma(_ display: Display) -> Gamma? {
        let capacity = CGDisplayGammaTableCapacity(display.id)
        guard (2...65536).contains(capacity) else { return nil }
        var red = [CGGammaValue](repeating: 0, count: Int(capacity))
        var green = red
        var blue = red
        var count: UInt32 = 0
        guard CGGetDisplayTransferByTable(display.id, capacity, &red, &green, &blue, &count) == .success,
              count >= 2, count <= capacity else { return nil }
        let length = Int(count)
        return Gamma(red: Array(red.prefix(length)), green: Array(green.prefix(length)),
                     blue: Array(blue.prefix(length)))
    }

    func setGamma(_ table: Gamma, on display: Display) -> Bool {
        guard table.valid, let key = display.key, displayKey(display.id) == key else { return false }
        let result = CGSetDisplayTransferByTable(display.id, UInt32(table.red.count),
                                                 table.red, table.green, table.blue)
        if !table.isBlack && readGamma(display)?.isBlack == true {
            // Last resort when a display is still black after its original
            // table was requested. The session keeps unverified backups.
            CGDisplayRestoreColorSyncSettings()
            return table.matches(readGamma(display))
        }
        return result == .success
    }

    func installPanel(_ display: Display, black: Bool) -> Bool {
        guard let screen = NSScreen.screens.first(where: { $0.displayID == display.id }) else { return false }
        let panel = WakePanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        let receiver = WakeView(frame: NSRect(origin: .zero, size: screen.frame.size))
        receiver.onWake = onWake
        panel.contentView = receiver
        // Fully transparent pixels may pass mouse events through on macOS.
        panel.isOpaque = black
        panel.backgroundColor = NSColor.black.withAlphaComponent(black ? 1 : 0.02)
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = false
        panel.animationBehavior = .none
        panel.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.setFrame(screen.frame, display: true)
        panel.orderFrontRegardless()
        if panels.isEmpty && !globalSpace {
            // If another app owns the shortcut, receive local key events here.
            panel.makeKey()
            panel.makeFirstResponder(receiver)
        }
        panels.append(panel)
        return panel.isVisible
    }

    func beginProtection() -> Bool {
        let types: [String] = [kIOPMAssertionTypePreventUserIdleSystemSleep,
                               kIOPMAssertionTypePreventUserIdleDisplaySleep]
        for type in types {
            var id: IOPMAssertionID = 0
            guard IOPMAssertionCreateWithName(type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                               "DimAway" as CFString, &id) == kIOReturnSuccess else {
                endProtection()
                return false
            }
            assertions.append(id)
        }
        space.onRelease = onWake
        globalSpace = space.register()
        let main = CGMainDisplayID()
        if CGDisplayHideCursor(main) == .success { hiddenCursor = main }
        return true
    }

    func endProtection() {
        space.unregister()
        globalSpace = false
        panels.forEach { $0.orderOut(nil) }
        panels.removeAll()
        if let hiddenCursor { CGDisplayShowCursor(hiddenCursor) }
        hiddenCursor = nil
        for id in assertions { IOPMAssertionRelease(id) }
        assertions.removeAll()
    }
}
