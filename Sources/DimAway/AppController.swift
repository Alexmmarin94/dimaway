import AppKit
import SwiftUI
import DimAwayCore

@MainActor
final class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate, ObservableObject {
    private let desktop = MacDesktop()
    let displaySleep = DisplaySleep(power: MacDisplayPower())
    @Published var maxSavings = false
    private var sleepScreens: [Display] = []
    private var knownLayout: [ScreenLayout]?
    private let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("DimAway", isDirectory: true)
    private var window: NSWindow!
    private var lockFD: Int32 = -1
    private var quitting = false
    private var rescanNeeded = false
    private var length = SessionLength.unlimited
    @Published private(set) var remoteGestureReceived: Bool?
    private var wokeManually = false
    private var running = false
    private static let restoreNotification = Notification.Name("org.dimaway.restore")

    lazy var session = Session(desktop: desktop, file: directory.appendingPathComponent("session.json"))
    @Published private(set) var unlocked = false
    @Published var settings = false
    @Published private var choices = UserDefaults.standard.dictionary(forKey: "modes") as? [String: String] ?? [:]
    private var modes: [String: Mode] { choices.compactMapValues(Mode.init(rawValue:)) }

    private var configuration: TrialConfiguration? {
        TrialConfiguration(session.reports.map(\.display), modes: modes)
    }

    private func resetTrial() {
        unlocked = false
        remoteGestureReceived = nil
        UserDefaults.standard.removeObject(forKey: "doubleClickSetup")
    }

    func configurable(_ display: Display) -> Bool {
        guard let key = display.key, !key.isEmpty else { return false }
        return session.reports.filter { $0.display.key == key }.count == 1
    }

    func choice(for display: Display) -> Binding<Mode> {
        Binding(get: {
            guard self.configurable(display), let key = display.key else { return .overlay }
            return self.choices[key].flatMap(Mode.init(rawValue:)) ?? .automatic
        }, set: { mode in
            guard let key = display.key else { return }
            self.choices[key] = mode.rawValue
            UserDefaults.standard.set(self.choices, forKey: "modes")
            self.inspect()
        })
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        lockFD = open(directory.appendingPathComponent("owner.lock").path,
                      O_CREAT | O_RDWR | O_EXLOCK | O_NONBLOCK | O_CLOEXEC, 0o600)
        if lockFD < 0 {
            if errno == EWOULDBLOCK {
                DistributedNotificationCenter.default().postNotificationName(Self.restoreNotification,
                    object: nil, userInfo: nil, deliverImmediately: true)
            } else {
                let alert = NSAlert()
                alert.messageText = Problem.storage.message
                alert.runModal()
            }
            NSApp.terminate(nil)
            return
        }
        let menu = NSMenu()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: tr("Salir de DimAway", "Quit DimAway"),
                        action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(withTitle: "DimAway", action: nil, keyEquivalent: "").submenu = appMenu
        NSApp.mainMenu = menu

        let hosting = NSHostingView(rootView: MainView(model: self))
        window = NSWindow(contentRect: NSRect(origin: .zero, size: hosting.fittingSize),
                          styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        window.contentView = hosting
        window.title = "DimAway"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(srgbRed: 0.065, green: 0.074, blue: 0.125, alpha: 1)
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        show()
        displaySleep.changed = { [weak self] in self?.objectWillChange.send() }
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(displaysSlept),
            name: NSWorkspace.screensDidSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(displaysWoke),
            name: NSWorkspace.screensDidWakeNotification, object: nil)
        desktop.onWake = { [weak self] in self?.wake(manual: true) }
        session.changed = { [weak self] in self?.sessionChanged() }
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(remoteRestore),
            name: Self.restoreNotification, object: nil)
        knownLayout = desktop.layout
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        Task {
            if FileManager.default.fileExists(atPath: directory.appendingPathComponent("session.json").path) {
                resetTrial()
            }
            await session.restore()
            if session.phase == .idle { await session.inspect(modes: modes) }
            if session.phase == .idle, session.problem == nil, let configuration,
               let data = UserDefaults.standard.data(forKey: "doubleClickSetup"),
               let saved = try? JSONDecoder().decode(TrialConfiguration.self, from: data),
               saved == configuration {
                unlocked = true
            } else {
                resetTrial()
            }
        }
    }

    private func show() {
        window.deminiaturize(nil)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func displaysSlept(_ notification: Notification) {
        displaySleep.didSleep()
    }

    @objc private func displaysWoke(_ notification: Notification) {
        displaySleep.didWake()
    }

    func sleepDisplays(trial: Bool) {
        guard maxSavings, !running, !displaySleep.busy, session.phase == .idle else { return }
        let screens = desktop.displays
        guard !screens.isEmpty, screens == session.reports.map(\.display) else {
            displaySleep.reset()
            inspect()
            return
        }
        sleepScreens = screens
        settings = false
        displaySleep.start(trial: trial)
    }

    func inspect() {
        guard !displaySleep.busy else { return }
        resetTrial()
        Task { await session.inspect(modes: modes) }
    }

    func activate(_ length: SessionLength) {
        guard !maxSavings, !displaySleep.busy, session.phase == .idle, !running, length.limit != nil || unlocked else { return }
        guard desktop.displays == session.reports.map(\.display) else { inspect(); return }
        self.length = length
        remoteGestureReceived = nil
        // A previous local success cannot stand in for a failed remote trial.
        if length == .remoteTest { resetTrial() }
        running = true
        wokeManually = false
        settings = false
        knownLayout = desktop.layout
        Task { await session.start(modes: modes, length: length) }
    }

    func wake(manual: Bool = false) {
        if displaySleep.busy { displaySleep.cancel(); return }
        if manual, running, session.isCovered { wokeManually = true }
        Task { await session.restore() }
    }

    @objc private func remoteRestore(_ notification: Notification) {
        wake()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        guard window != nil else { return false }
        if running || displaySleep.busy || session.phase == .pending { wake() }
        else { show() }
        return false
    }

    func windowDidDeminiaturize(_ notification: Notification) {
        if running { wake() }
    }

    @objc private func screensChanged(_ notification: Notification) {
        if displaySleep.busy {
            // Display sleep itself may post a screen parameters notification.
            guard desktop.displays != sleepScreens else { return }
            displaySleep.cancel()
        }
        // Color changes can post this notification as well. Only a genuine
        // change to screen identity, geometry or scale should abort a blackout.
        let layout = desktop.layout
        if layout == knownLayout { return }
        knownLayout = layout
        if desktop.displays != sleepScreens { displaySleep.reset() }
        // A KVM switch can remove displays or recycle their display IDs. End
        // the session instead of applying old settings to a new topology.
        resetTrial()
        rescanNeeded = true
        switch session.phase {
        case .starting, .active: wake()
        case .idle, .pending: rescan()
        case .inspecting, .restoring: break
        }
    }

    private func rescan() {
        rescanNeeded = false
        Task {
            if session.phase == .pending { await session.restore() }
            if session.phase == .idle { await session.inspect(modes: modes) }
        }
    }

    private func sessionChanged() {
        objectWillChange.send()
        guard session.phase == .idle || session.phase == .pending else { return }
        if running {
            running = false
            let timed = length.limit != nil
            let recovered = session.phase == .idle && session.problem == nil && !rescanNeeded
            if length == .remoteTest && recovered {
                // AppKit can't tell a remote event from local input.
                remoteGestureReceived = wokeManually
            }
            if timed && wokeManually && recovered {
                unlocked = true
                if let configuration, let data = try? JSONEncoder().encode(configuration) {
                    UserDefaults.standard.set(data, forKey: "doubleClickSetup")
                }
            }
            if session.problem != nil { resetTrial() }
            if !quitting && (timed || session.problem != nil) { show() }
        }
        if quitting {
            NSApp.reply(toApplicationShouldTerminate: true)
        } else if rescanNeeded {
            rescan()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if displaySleep.busy { displaySleep.cancel() }
        guard running || session.phase == .restoring else { return .terminateNow }
        quitting = true
        wake()
        return .terminateLater
    }
}
