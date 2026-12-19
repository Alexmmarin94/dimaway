import SwiftUI
import DimAwayCore

private let spanish = Locale.preferredLanguages.first?.hasPrefix("es") == true
func tr(_ es: String, _ en: String) -> String { spanish ? es : en }

extension Problem {
    var message: String {
        switch self {
        case .storage: return tr("No se pudo leer o guardar la copia de recuperación.", "Couldn’t read or save the recovery file.")
        case .noDisplays: return tr("No hay pantallas disponibles.", "No displays available.")
        case .protection: return tr("No se pudo evitar el reposo del Mac.", "Couldn’t keep the Mac awake.")
        case .agentProtection: return tr("No se pudo reservar el atajo de salida o mantener el Mac despierto. Comprueba los atajos del teclado.",
                                         "Couldn’t reserve the exit shortcut or keep your Mac awake. Check your keyboard shortcuts.")
        case .agentOutput: return tr("No se pudo mantener el negro en todas las salidas. Se detuvo el modo agente. Puedes probar Acceso remoto.",
                                     "Black output could not be maintained on every display. Agent mode stopped. You can try Remote access.")
        case .coverage: return tr("No se pudieron oscurecer todas las pantallas.", "Couldn’t darken every display.")
        case .recovery: return tr("Vuelve a conectar las pantallas a este Mac y pulsa Restaurar pantallas.", "Reconnect your displays to this Mac and click Restore displays.")
        case .changed: return tr("Han cambiado las pantallas. Vuelve a probar.", "Displays changed. Test again.")
        }
    }
}

extension Mode {
    var label: String {
        switch self {
        case .automatic: return tr("Brillo mínimo + negro (auto)", "Minimum brightness + black (auto)")
        case .hdmi: return tr("HDMI alternativo (experimental)", "Alternate HDMI (experimental)")
        case .visual: return tr("Solo imagen", "Image only")
        case .overlay: return tr("Capa negra", "Black overlay")
        }
    }
}

private extension Brightness {
    var percentage: String {
        let fraction: Double
        switch self {
        case .native(let value): fraction = Double(value)
        case .ddc(let value, let limit): fraction = Double(value) / Double(limit)
        }
        let number = Int((fraction * 100).rounded())
        if number == 0 && fraction > 0 { return "<1%" }
        return "\(number)%"
    }
}

extension Report {
    var summary: String {
        if checking { return tr("Comprobando brillo…", "Checking brightness…") }
        if brightnessRestored == false || gammaRestored == false {
            return tr("Pendiente de restaurar", "Restore pending")
        }
        if let original {
            if minimumVerified == false {
                if let dimmed, dimmed.valid, original.matches(dimmed) {
                    return tr("Brillo sin cambios", "Brightness unchanged") + " · " + dimmed.percentage
                }
                return tr("Brillo mínimo sin confirmar", "Minimum brightness unconfirmed")
            }
            if minimumVerified == true {
                if original.matches(original.minimum) {
                    return tr("Ya estaba al mínimo", "Already at minimum")
                }
                if brightnessRestored == true, let dimmed, dimmed.valid {
                    return tr("Brillo ", "Brightness ") + [original, dimmed, original]
                        .map(\.percentage).joined(separator: " → ")
                }
                return tr("Brillo mínimo verificado", "Minimum brightness verified")
            }
            return tr("Brillo al ", "Brightness at ") + original.percentage
        }
        let prefix = tr("Solo imagen · ", "Image only · ")
        switch probe {
        case .noRoute: return prefix + tr("Sin canal de brillo", "No brightness channel")
        case .sendFailed: return prefix + tr("Falló el envío DDC/CI", "DDC/CI send failed")
        case .readFailed: return prefix + tr("Falló la lectura DDC/CI", "DDC/CI read failed")
        case .noReply: return prefix + tr("DDC/CI sin respuesta", "No DDC/CI reply")
        case .unsupported: return prefix + tr("Brillo no compatible", "Brightness unsupported")
        case .timeout: return prefix + tr("Tiempo agotado", "Request timed out")
        case .unavailable: return prefix + tr("Fallo de lectura", "Read failed")
        case .invalidReply, .measured: return prefix + tr("Lectura inválida", "Invalid reading")
        case nil: return prefix + tr("Brillo sin cambios", "Brightness unchanged")
        }
    }
}

@MainActor
struct MainView: View {
    @ObservedObject var model: AppController
    private var state: Phase { model.session.phase }
    private var reports: [Report] { model.session.reports }
    private let accent = Color(red: 0.71, green: 0.80, blue: 1)
    private let muted = Color(red: 0.71, green: 0.73, blue: 0.83)
    private var resting: Bool { state == .active || state == .starting }
    private var restore: Bool { resting || state == .pending }
    private var title: String {
        switch state {
        case .starting: return tr("Preparando descanso…", "Preparing displays…")
        case .active:
            return model.agent ? tr("Modo agente activo", "Agent mode active")
                               : tr("Descanso activado", "Displays darkened")
        case .restoring: return tr("Restaurando…", "Restoring…")
        case .pending: return tr("Recuperación pendiente", "Recovery pending")
        case .idle:
            if reports.count == 1 { return tr("1 pantalla detectada", "1 display detected") }
            return tr("\(reports.count) pantallas detectadas", "\(reports.count) displays detected")
        }
    }

    var body: some View {
        VStack(spacing: 20) {
            header
            if !restore { modeSelector }
            if !model.maxSavings && !reports.isEmpty { displayList }
            if let error = model.session.problem {
                Text(error.message).foregroundStyle(.orange).multilineTextAlignment(.center)
            }
            if model.agent {
                agentControls
            } else if restore {
                actions
            } else if model.maxSavings {
                savings
            } else if model.settings {
                settings
            } else {
                actions
            }
        }
        .padding(.horizontal, 24).padding(.top, 42).padding(.bottom, 24)
        .frame(width: 398)
        .fixedSize(horizontal: false, vertical: true)
        .background(RadialGradient(colors: [Color.indigo.opacity(0.44), .clear],
                                   center: UnitPoint(x: 0.5, y: 0.1), startRadius: 4, endRadius: 215))
        .overlay(alignment: .topTrailing) {
            if model.agent {
                AgentInfoButton().padding(7)
            } else {
                Button { selectedDisplay = nil; model.settings.toggle(); model.mode = .remote } label: {
                    Image(systemName: model.settings ? "xmark.circle.fill" : "gearshape")
                        .font(.title3).foregroundStyle(muted).padding(13)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(model.settings ? tr("Cerrar ajustes", "Close settings") : tr("Ajustes", "Settings"))
                .disabled(state != .idle || model.displaySleep.busy)
            }
        }
    }

    private var modeSelector: some View {
        HStack(spacing: 3) {
            ForEach(AppMode.allCases, id: \.self) { mode in
                let selected = mode == model.mode
                Button {
                    if model.settings { model.settings = false }
                    model.mode = mode
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: mode.symbol).font(.system(size: 16, weight: .medium))
                        Text(mode.title).font(.system(size: 12, weight: .semibold))
                            .lineLimit(1).minimumScaleFactor(0.85)
                    }
                    .foregroundStyle(selected ? .white : muted)
                    .frame(maxWidth: .infinity, minHeight: 49)
                    .background(selected ? accent.opacity(0.21) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 10))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 13))
        .disabled(state != .idle || model.displaySleep.busy)
    }

    private var agentControls: some View {
        VStack(spacing: 15) {
            if resting {
                AgentActivity(start: model.session.agentStart)
            } else if state == .idle {
                Text(tr("Prueba si el agente puede usar el escritorio con los monitores oscuros. Comprueba cada pantalla. El teclado y el ratón siguen activos.",
                        "Test whether your agent can use the desktop with displays darkened. Check each screen in person. Local input stays active."))
                    .font(.system(size: 13)).foregroundStyle(muted)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            if restore {
                Button { model.wake() } label: {
                    Label(tr("Restaurar pantallas", "Restore displays"), systemImage: "sun.max.fill")
                }
                .buttonStyle(PrimaryButton())
                .focusable(false)
            } else if state == .idle {
                sessionControls
            }
            if state != .pending && state != .restoring {
                Label(tr("Control + Mayúsculas + Espacio para volver", "Control + Shift + Space to return"),
                      systemImage: "keyboard")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(accent)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Text(tr("Espacio y doble clic siguen funcionando en tus apps.",
                        "Space and double-click still work in your apps."))
                    .font(.system(size: 12)).foregroundStyle(muted).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var savings: some View {
        let sleep = model.displaySleep
        return VStack(spacing: 17) {
            VStack(alignment: .leading, spacing: 13) {
                HStack(spacing: 12) {
                    Image(systemName: "display").foregroundStyle(accent).font(.title2)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tr("Reposo de todas las pantallas", "Sleep all displays"))
                            .font(.system(size: 14, weight: .semibold))
                        Text(tr("El Mac sigue trabajando. No requiere DDC/CI.",
                                "The Mac keeps working. No DDC/CI needed."))
                            .foregroundStyle(muted)
                    }
                }
                Divider()
                Label(tr("Solo con el Mac a mano", "Stay near your Mac"), systemImage: "exclamationmark.triangle")
                    .fontWeight(.semibold).foregroundStyle(Color.orange)
                Text(tr("Chrome Remote Desktop puede perder el acceso y macOS puede pedir la contraseña. Si vas a conectarte a distancia, usa Acceso remoto.",
                        "Chrome Remote Desktop may lose access and macOS may require your password. Choose Remote access if you’ll connect from elsewhere."))
                    .foregroundStyle(muted).fixedSize(horizontal: false, vertical: true)
            }
            .font(.system(size: 13))
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(.white.opacity(0.08)))

            if sleep.busy {
                Button { model.wake() } label: {
                    Label(tr("Reactivar pantallas", "Wake displays"), systemImage: "sun.max.fill")
                }.buttonStyle(PrimaryButton())
            } else {
                sessionControls
            }
            Text(sleepMessage).font(.system(size: 13)).foregroundStyle(accent)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var sleepMessage: String {
        let sleep = model.displaySleep
        switch sleep.phase {
        case .requesting: return tr("Esperando a macOS…", "Waiting for macOS…")
        case .sleeping: return tr("Pulsa una tecla o mueve el ratón.", "Press a key or move the mouse.")
        case .waking: return tr("Reactivando las pantallas…", "Waking displays…")
        case .idle: break
        }
        if sleep.wokeEarly {
            return tr("Las pantallas se reactivaron antes de tiempo. El teclado, el ratón o una app pueden despertarlas.",
                      "The displays woke early. A key, mouse movement or an app can wake them.")
        }
        switch sleep.outcome {
        case .tested, .finished:
            return tr("macOS confirmó el reposo y la vuelta.", "macOS confirmed display sleep and wake.")
        case .refused, .unconfirmed:
            return tr("macOS no confirmó el reposo. Cierra las apps que mantienen la pantalla encendida y vuelve a probar.",
                      "No sleep confirmation. Close apps keeping the displays awake and try again.")
        case .holdFailed: return Problem.protection.message
        case .wakeUnconfirmed:
            return tr("No se pudo confirmar la vuelta. Usa el teclado del Mac.", "Wake not confirmed. Use the Mac’s keyboard.")
        case .interrupted: return tr("Descanso interrumpido. Vuelve a probar.", "Interrupted. Please test again.")
        case nil:
            return tr("Para volver, pulsa una tecla o mueve el ratón. Si eliges una duración, DimAway pedirá la reactivación al terminar.",
                      "Press a key or move the mouse to return. With a timer, DimAway requests wake when time is up.")
        }
    }

    private var header: some View {
        VStack(spacing: 5) {
            if !model.settings {
                ZStack {
                    ForEach(0..<8, id: \.self) { i in
                        Circle().fill(accent.opacity(i.isMultiple(of: 3) ? 0.8 : 0.42))
                            .frame(width: i.isMultiple(of: 3) ? 3 : 2)
                            .offset(x: CGFloat([-61, -91, -45, 80, 52, 97, 44, -80][i]),
                                    y: CGFloat([-10, 4, 17, 7, -16, -9, 20, -23][i]))
                    }
                    Image(systemName: resting ? "sun.max.fill" : "moon.stars.fill")
                        .font(.system(size: 46, weight: .medium))
                        .foregroundStyle(.linearGradient(colors: [.white, accent], startPoint: .top, endPoint: .bottom))
                        .shadow(color: accent.opacity(0.45), radius: 16)
                }.frame(height: 52).padding(.bottom, 7).accessibilityHidden(true)
            }
            Text(model.settings ? tr("Ajustes", "Settings") : "DimAway")
                .font(.system(size: 27, weight: .semibold, design: .rounded))
            Text(model.agent && state == .idle ? tr("Modo agente · Experimental", "Agent mode · Experimental") :
                 model.maxSavings ? tr("Modo local · Experimental", "Local mode · Experimental") : title).font(.system(size: 14)).foregroundStyle(muted)
        }
    }

    @State private var showMethods = false
    @State private var selectedDisplay: UInt32?

    private var displayList: some View {
        Group {
            if reports.count <= 2 {
                rows
            } else {
                ScrollViewReader { reader in
                    ScrollView { rows }
                        .frame(height: model.agent ? 152 : 228)
                        .onChange(of: selectedDisplay) { _, id in
                            if let id { reader.scrollTo(id, anchor: .center) }
                        }
                }
            }
        }
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(.white.opacity(0.08)))
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(reports, id: \.display.id) { report in
                if report.display.id != reports.first?.display.id { Divider().padding(.horizontal, 15) }
                displayRow(report).id(report.display.id)
            }
        }
    }

    private func displayRow(_ report: Report) -> some View {
        let display = report.display
        let choice = model.choice(for: display)
        let info = DisplayInfo(report: report, mode: choice.wrappedValue)
        let selected = model.settings && selectedDisplay == display.id
        return HStack(spacing: 10) {
            Image(systemName: display.portrait ? "rectangle.portrait" : "display")
                .font(.system(size: 19, weight: .medium)).foregroundStyle(accent)
                .frame(width: 36, height: 36)
                .background(accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(display.name).lineLimit(1).font(.system(size: 14, weight: .semibold))
                if model.settings {
                    Picker(tr("Método", "Method"), selection: choice) {
                        ForEach(Mode.allCases, id: \.self) { Text($0.label).tag($0) }
                    }.labelsHidden().disabled(state != .idle || !model.configurable(display))
                        .help(choice.wrappedValue.explanation)
                }
                Text(model.agent ? report.agentStatus : info.headline).font(.system(size: 12))
                    .foregroundStyle(model.agent && report.agentWarning ? Color.orange : report.checking ? accent : muted)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if model.agent {
                AgentInfoButton(report: report)
            } else {
                DisplayInfoButton(info: info, canConfigure: !model.settings && model.configurable(display) && state == .idle) {
                    selectedDisplay = display.id
                    model.settings = true
                }
            }
        }
        .padding(.leading, 14).padding(.trailing, 10)
        .frame(minHeight: model.settings ? 96 : 67)
        .background(selected ? accent.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: 12))
    }

    private var settings: some View {
        VStack(spacing: 17) {
            Button { showMethods = true } label: {
                Label(tr("¿Qué hace cada método?", "Compare display methods"), systemImage: "questionmark.circle")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(accent)
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showMethods) { MethodGuide() }
            Text(tr("Los cambios se guardan al instante. Puedes pulsar Listo mientras se comprueba el brillo.",
                    "Changes save immediately. You can click Done while brightness is being checked."))
                .font(.system(size: 12)).foregroundStyle(muted).fixedSize(horizontal: false, vertical: true)
            Divider()
            HStack {
                Button(tr("Detectar de nuevo", "Scan again")) { model.inspect() }
                Spacer()
                Menu {
                    Button(tr("Prueba rápida · 10 s", "Quick test · 10 sec")) { model.activate(.quickTest) }
                    Button(tr("Prueba remota · 60 s", "Remote test · 60 sec")) { model.activate(.remoteTest) }
                } label: {
                    Label(tr("Probar", "Test"), systemImage: "timer")
                }.fixedSize().disabled(reports.isEmpty)
            }
            Button(tr("Listo", "Done")) { model.settings = false }
                .buttonStyle(PrimaryButton())
        }.disabled(state != .idle)
    }

    @AppStorage("remoteDuration") private var remoteSeconds = 0
    @AppStorage("agentDuration") private var agentSeconds = 60
    @AppStorage("savingsDuration") private var savingsSeconds = 0

    private var sessionControls: some View {
        let seconds = model.agent ? $agentSeconds : model.maxSavings ? $savingsSeconds : $remoteSeconds
        return VStack(spacing: 12) {
            DurationPicker(seconds: seconds, mode: model.mode)
            HStack(spacing: 10) {
                Button { model.activate(.quickTest) } label: {
                    Label(tr("Probar 10 segundos", "Test for 10 seconds"), systemImage: "timer")
                }
                .buttonStyle(SessionButton(primary: false))
                .accessibilityIdentifier("quickTest")
                Button { model.activate(SessionTime(seconds: seconds.wrappedValue).length) } label: {
                    Label(tr("Activar descanso", "Darken displays"),
                          systemImage: model.maxSavings ? "leaf.fill" : "moon.fill")
                }
                .buttonStyle(SessionButton(primary: true))
                .accessibilityIdentifier("darkenDisplays")
            }
        }
        .disabled(!model.canStart)
    }

    private var actions: some View {
        VStack(spacing: 17) {
            if restore {
                Button { model.wake() } label: {
                    Label(tr("Restaurar pantallas", "Restore displays"), systemImage: "sun.max.fill")
                }.buttonStyle(PrimaryButton())
            } else if reports.isEmpty {
                Button { model.inspect() } label: {
                    Label(tr("Detectar de nuevo", "Scan again"), systemImage: "arrow.clockwise")
                }.buttonStyle(PrimaryButton()).disabled(state != .idle)
            } else {
                sessionControls
            }
            VStack(spacing: 9) {
                Label(tr("Doble clic o Espacio para volver", "Double-click or press Space to return"), systemImage: "cursorarrow.click.2")
                    .foregroundStyle(accent).font(.system(size: 13, weight: .medium))
                if let received = model.remoteGestureReceived, state == .idle {
                    Text(received
                        ? tr("Gesto recibido. Comprueba que ves el escritorio remoto.", "Input received. Check that you can see the remote desktop.")
                        : tr("Sin gesto de vuelta. Repite la prueba remota en Ajustes antes de dejar el Mac solo.", "No wake input received. Retry the remote test in Settings before leaving your Mac."))
                        .font(.system(size: 12)).foregroundStyle(received ? accent : Color.orange)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(tr("El Mac sigue trabajando. DimAway no bloquea la sesión.",
                            "Your Mac stays awake. DimAway doesn’t lock it."))
                    .font(.system(size: 12)).foregroundStyle(muted).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct SessionButton: ButtonStyle {
    let primary: Bool
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        let accent = Color(red: 0.73, green: 0.82, blue: 1)
        return configuration.label
            .font(.system(size: 13, weight: .semibold))
            .lineLimit(1).minimumScaleFactor(0.85)
            .foregroundStyle(primary ? Color(red: 0.06, green: 0.09, blue: 0.19) : accent)
            .padding(.horizontal, 5)
            .frame(maxWidth: .infinity, minHeight: 45)
            .background(primary ? accent : accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(accent.opacity(primary ? 0 : 0.25)))
            .contentShape(Rectangle())
            .opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.5)
    }
}

private struct PrimaryButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 15, weight: .semibold))
            .frame(maxWidth: .infinity).frame(height: 45)
            .foregroundStyle(Color(red: 0.06, green: 0.09, blue: 0.19))
            .background(LinearGradient(colors: [Color(red: 0.77, green: 0.82, blue: 1),
                                                 Color(red: 0.63, green: 0.79, blue: 1)],
                                       startPoint: .leading, endPoint: .trailing),
                        in: RoundedRectangle(cornerRadius: 13))
            .opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.5)
    }
}
