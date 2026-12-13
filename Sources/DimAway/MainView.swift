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
        case .coverage: return tr("No se pudieron oscurecer todas las pantallas.", "Couldn’t darken every display.")
        case .recovery: return tr("Vuelve a conectar las pantallas a este Mac y pulsa Restaurar pantallas.", "Reconnect your displays to this Mac and click Restore displays.")
        case .changed: return tr("Han cambiado las pantallas. Vuelve a probar.", "Displays changed. Test again.")
        }
    }
}

private extension Mode {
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
        case .inspecting: return tr("Detectando pantallas…", "Detecting displays…")
        case .starting: return tr("Preparando descanso…", "Preparing displays…")
        case .active: return tr("Descanso activado", "Displays darkened")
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
            if restore {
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
            Button { model.settings.toggle(); model.maxSavings = false } label: {
                Image(systemName: model.settings ? "xmark.circle.fill" : "gearshape")
                    .font(.title3).foregroundStyle(muted).padding(13)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.settings ? tr("Cerrar ajustes", "Close settings") : tr("Ajustes", "Settings"))
            .disabled(state != .idle || model.displaySleep.busy)
        }
    }

    private var modeSelector: some View {
        HStack(spacing: 4) {
            modeButton(false, "desktopcomputer", tr("Acceso remoto", "Remote access"))
            modeButton(true, "leaf.fill", tr("Ahorro máximo", "Max savings"))
        }
        .padding(4)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 13))
        .disabled(state != .idle || model.displaySleep.busy)
    }

    private func modeButton(_ savings: Bool, _ icon: String, _ name: String) -> some View {
        let selected = savings == model.maxSavings
        return Button {
            model.maxSavings = savings
        } label: {
            Label(name, systemImage: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(selected ? .white : muted)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(selected ? accent.opacity(0.21) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var savings: some View {
        let sleep = model.displaySleep
        let label = sleep.busy ? tr("Reactivar pantallas", "Wake displays")
            : sleep.tested ? tr("Poner pantallas en reposo", "Sleep displays")
            : tr("Probar reposo · 20 s", "Test display sleep · 20 sec")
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

            Button {
                if sleep.busy { model.wake() }
                else { model.sleepDisplays(trial: !sleep.tested) }
            } label: {
                Label(label, systemImage: sleep.busy ? "sun.max.fill" : sleep.tested ? "leaf.fill" : "timer")
            }
            .buttonStyle(PrimaryButton())
            .disabled(!sleep.busy && (state != .idle || model.session.problem != nil))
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
        switch sleep.outcome {
        case .tested:
            return tr("macOS confirmó el reposo y la vuelta. La próxima vez, pulsa una tecla o mueve el ratón para volver.",
                      "macOS reported sleep and wake. Next time, press a key or move the mouse to return.")
        case .refused, .unconfirmed:
            return tr("macOS no confirmó el reposo. Cierra las apps que mantienen la pantalla encendida y vuelve a probar.",
                      "No sleep confirmation. Close apps keeping the displays awake and try again.")
        case .holdFailed: return Problem.protection.message
        case .wakeUnconfirmed:
            return tr("No se pudo confirmar la vuelta. Usa el teclado del Mac.", "Wake not confirmed. Use the Mac’s keyboard.")
        case .interrupted: return tr("Prueba interrumpida. Vuelve a probar.", "Interrupted. Please test again.")
        case .finished, nil:
            return tr("DimAway pedirá que se reactiven a los 20 segundos. También puedes pulsar una tecla o mover el ratón.",
                      "DimAway requests wake after 20 seconds. You can also press a key or move the mouse.")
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
            Text(model.maxSavings ? tr("Modo local · Experimental", "Local mode · Experimental") : title).font(.system(size: 14)).foregroundStyle(muted)
        }
    }

    private var displayList: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(reports, id: \.display.id) { report in
                    if report.display.id != reports.first?.display.id { Divider().padding(.horizontal, 15) }
                    HStack(spacing: 12) {
                        Image(systemName: report.display.portrait ? "rectangle.portrait" : "display")
                            .font(.system(size: 19, weight: .medium)).foregroundStyle(accent)
                            .frame(width: 36, height: 36)
                            .background(accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(report.display.name).lineLimit(1).font(.system(size: 14, weight: .semibold))
                            if model.settings {
                                Picker(tr("Método", "Method"), selection: model.choice(for: report.display)) {
                                    ForEach(Mode.allCases, id: \.self) { Text($0.label).tag($0) }
                                }.labelsHidden().disabled(state != .idle || !model.configurable(report.display))
                            }
                            Text(report.summary).font(.system(size: 12)).foregroundStyle(muted)
                                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 15)
                    .frame(minHeight: model.settings ? 95 : 65)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: min(228, CGFloat(reports.count) * (model.settings ? 96 : 66)))
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(.white.opacity(0.08)))
    }

    private var settings: some View {
        VStack(spacing: 17) {
            Text(tr("Si falla el envío DDC/CI, prueba HDMI alternativo solo en ese monitor. La señal de vídeo sigue activa.",
                    "If DDC/CI send fails, try Alternate HDMI on that display only. Video stays active."))
                .font(.system(size: 13)).foregroundStyle(muted).fixedSize(horizontal: false, vertical: true)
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

    private var actions: some View {
        let retry = !restore && reports.isEmpty
        let label = restore ? tr("Restaurar pantallas", "Restore displays")
            : retry ? tr("Detectar de nuevo", "Scan again")
            : model.unlocked ? tr("Activar descanso", "Darken displays") : tr("Probar 10 segundos", "Test for 10 seconds")
        return VStack(spacing: 17) {
            Button {
                if restore { model.wake() }
                else if retry { model.inspect() }
                else { model.activate(model.unlocked ? .unlimited : .quickTest) }
            } label: {
                Label(label, systemImage: restore ? "sun.max.fill" : retry ? "arrow.clockwise"
                      : model.unlocked ? "moon.fill" : "timer")
            }
            .buttonStyle(PrimaryButton()).disabled(!restore && state != .idle)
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
                    Text(model.unlocked || restore
                     ? tr("El Mac sigue trabajando. DimAway no bloquea la sesión.", "Your Mac stays awake. DimAway doesn’t lock it.")
                     : tr("Prueba cualquiera de las dos opciones. Si no haces nada, la imagen vuelve en 10 segundos.",
                          "Try either option. If you do nothing, the picture returns in 10 seconds."))
                    .font(.system(size: 12)).foregroundStyle(muted).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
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
