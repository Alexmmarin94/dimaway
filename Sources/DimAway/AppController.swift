import AppKit
import SwiftUI
import DimAwayCore

enum AppMode: CaseIterable {
    case remote, agent, savings

    var title: String {
        switch self {
        case .remote: return tr("Acceso remoto", "Remote access")
        case .agent: return tr("Modo agente", "Agent mode")
        case .savings: return tr("Ahorro máximo", "Max savings")
        }
    }

    var symbol: String {
        switch self {
        case .remote: return "desktopcomputer"
        case .agent: return "cursorarrow.rays"
        case .savings: return "leaf.fill"
        }
    }
}

@MainActor
final class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate, ObservableObject {
    private let desktop = MacDesktop()
    let displaySleep = DisplaySleep(power: MacDisplayPower())
    @Published var mode: AppMode = .remote
    var maxSavings: Bool { mode == .savings }
    var agent: Bool { mode == .agent }
    private(set) var agentStart: Date?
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
    @Published var settings = false
    @Published private var choices = UserDefaults.standard.dictionary(forKey: "modes") as? [String: String] ?? [:]
    private var modes: [String: Mode] { choices.compactMapValues(Mode.init(rawValue:)) }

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
            self.inspect(only: display.id)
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
        displaySleep.changed = { [weak self] in
            guard let self else { return }
            if !self.displaySleep.busy { self.session.resumeChecks(modes: self.modes) }
            self.objectWillChange.send()
        }
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(displaysSlept),
            name: NSWorkspace.screensDidSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(displaysWoke),
            name: NSWorkspace.screensDidWakeNotification, object: nil)
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            workspace.addObserver(self, selector: #selector(endAgentSession), name: name, object: nil)
        }
        // Best effort on macOS versions posting this notification. A lock
        // may only end a session. Never attempt to unlock or resume it.
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(endAgentSession),
            name: Notification.Name("com.apple.screenIsLocked"), object: nil)
        desktop.onWake = { [weak self] in self?.wake(manual: true) }
        session.scanChanged = { [weak self] in self?.objectWillChange.send() }
        session.changed = { [weak self] in self?.sessionChanged() }
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(remoteRestore),
            name: Self.restoreNotification, object: nil)
        knownLayout = desktop.layout
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        Task {
            await session.restore()
            if session.phase == .idle { session.refresh(modes: modes) }
        }
    }

    private func show() {
        window.deminiaturize(nil)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func displaysSlept(_ notification: Notification) {
        displaySleep.didSleep()
        endAgentSession(notification)
    }

    @objc private func endAgentSession(_ notification: Notification) {
        if running && agent { wake() }
    }

    @objc private func displaysWoke(_ notification: Notification) {
        displaySleep.didWake()
    }

    func inspect(only displayID: UInt32? = nil) {
        guard !displaySleep.busy, !running else { return }
        remoteGestureReceived = nil
        session.refresh(modes: modes, only: displayID)
    }

    var canStart: Bool {
        !running && !displaySleep.busy && session.phase == .idle && !session.reports.isEmpty
    }

    func activate(_ length: SessionLength) {
        guard canStart else { return }
        let screens = desktop.displays
        guard !screens.isEmpty, screens == session.reports.map(\.display) else { inspect(); return }
        remoteGestureReceived = nil
        if maxSavings {
            sleepScreens = screens
            settings = false
            session.interruptChecks()
            displaySleep.start(length: length)
            return
        }
        self.length = length
        running = true
        wokeManually = false
        settings = false
        knownLayout = desktop.layout
        let behavior: Blackout = agent ? .agent : .remote
        Task { await session.start(modes: modes, length: length, behavior: behavior) }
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
        if running && !agent { wake() }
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
        remoteGestureReceived = nil
        rescanNeeded = true
        switch session.phase {
        case .starting, .active: wake()
        case .idle, .pending: rescan()
        case .restoring: break
        }
    }

    private func rescan() {
        rescanNeeded = false
        Task {
            if session.phase == .pending { await session.restore() }
            if session.phase == .idle { session.refresh(modes: modes) }
        }
    }

    private func sessionChanged() {
        if running && agent && agentStart == nil && session.reports.allSatisfy({ $0.output == .verified && $0.gammaRestored == nil }),
           session.phase == .starting || session.phase == .active {
            agentStart = Date()
        }
        objectWillChange.send()
        guard session.phase == .idle || session.phase == .pending else { return }
        if running {
            running = false
            agentStart = nil
            if !quitting && !rescanNeeded { session.resumeChecks(modes: modes) }
            let timed = length.limit != nil
            let recovered = session.phase == .idle && session.problem == nil && !rescanNeeded
            if !agent && length == .remoteTest && recovered {
                // AppKit can't tell a remote event from local input.
                remoteGestureReceived = wokeManually
            }
            if !quitting && ((timed && !agent) || session.problem != nil) { show() }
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
