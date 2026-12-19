import SwiftUI
import DimAwayCore

extension Report {
    var agentStatus: String {
        if brightnessRestored == false || gammaRestored == false { return summary }
        switch output {
        case .unavailable: return tr("Sin ajuste de color recuperable", "No restorable color setting")
        case .rejected: return tr("El Mac no confirmó el negro", "Mac could not confirm black output")
        case .lost: return tr("Cambió la salida de color", "Color output changed")
        case .verified:
            if gammaRestored == true {
                let color = tr("Color restaurado", "Color restored")
                if original == nil {
                    return color + tr(" · Brillo sin cambios", " · Brightness unchanged")
                }
                return color + " · " + summary
            }
            let color = tr("Salida de color a cero", "Color output set to zero")
            if probe != nil && original == nil {
                return color + tr(" · Brillo sin cambios", " · Brightness unchanged")
            }
            return color
        case nil:
            if checking { return summary }
            if original != nil { return summary }
            return tr("Solo color · Brillo sin cambios", "Color only · Brightness unchanged")
        }
    }

    var agentWarning: Bool {
        (probe != nil && original == nil) || output == .rejected || output == .unavailable || output == .lost ||
        brightnessRestored == false || gammaRestored == false || minimumVerified == false
    }
}

struct AgentHelp: View {
    var report: Report? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(report?.display.name ?? AppMode.agent.title).font(.headline)
            if let report {
                Text(report.agentStatus).fontWeight(.medium)
                if report.probe != nil { Text(report.summary).foregroundStyle(.secondary) }
                Divider()
            }
            Text(tr("DimAway intenta poner a negro la salida de color de todos los monitores sin cubrir el escritorio. Comprueba el resultado en persona y desde tu cliente remoto.",
                    "DimAway tries to turn every display’s color output black without covering the desktop. Check both the physical displays and your remote client."))
            Text(tr("El ajuste de Acceso remoto decide si se intenta bajar el brillo. Solo imagen y Capa negra omiten el brillo. En este modo siempre se usa el color, sin capas.",
                    "Remote access settings control brightness attempts. Image only and Black overlay skip brightness. Agent mode always adjusts color without an overlay."))
                .foregroundStyle(.secondary)
            Text(tr("El teclado y el ratón locales siguen funcionando. No protege la privacidad ni desbloquea el Mac.",
                    "Local input stays active. This does not guarantee privacy or unlock your Mac."))
                .foregroundStyle(.orange)
            Text(tr("Para salir, pulsa y suelta Esc cinco veces en tres segundos. Esc queda reservado mientras el modo está activo. También puedes pulsar Control + Mayúsculas + Espacio o Restaurar pantallas.",
                    "To exit, press and release Esc five times in three seconds. Esc is reserved while active. You can also use Control + Shift + Space or Restore displays."))
        }
        .font(.system(size: 13))
        .padding(18).frame(width: 326, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct AgentInfoButton: View {
    var report: Report? = nil
    @State private var show = false

    var body: some View {
        Button { show.toggle() } label: {
            Image(systemName: report == nil ? "questionmark.circle" : "info.circle")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(report?.agentWarning == true ? Color.orange : Color(red: 0.71, green: 0.80, blue: 1))
                .frame(width: 26, height: 32).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr("Cómo funciona el modo agente", "How agent mode works"))
        .help(report?.summary ?? tr("Cómo funciona el modo agente", "How agent mode works"))
        .popover(isPresented: $show) { AgentHelp(report: report) }
    }
}

struct AgentActivity: View {
    let start: Date?
    @State private var clicks = 0

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Label(tr("Modo agente", "Agent mode"), systemImage: "cursorarrow.rays").fontWeight(.medium)
                Spacer()
                if let start { Text(start, style: .timer).monospacedDigit().fixedSize() }
            }
            Text(tr("Comprueba desde el escritorio remoto que el contador avanza y pulsa el botón de prueba.",
                    "Check that the timer advances on the remote desktop, then try the button below."))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button { clicks += 1 } label: {
                Label(tr("Probar clic", "Test click") + " · \(clicks)", systemImage: "hand.tap")
                    .fontWeight(.medium).frame(maxWidth: .infinity, minHeight: 34)
                    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("agentTestClick")
        }
        .padding(14).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct EmergencyExit: View {
    var body: some View {
        HStack(spacing: 12) {
            Text("Esc × \(EscapeSequence.count)")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(red: 1, green: 0.83, blue: 0.56))
                .padding(.horizontal, 10).frame(height: 37)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(.orange.opacity(0.32)))
            VStack(alignment: .leading, spacing: 4) {
                Text(tr("Salida de emergencia", "Emergency exit")).fontWeight(.semibold)
                Text(tr("Pulsa Esc 5 veces en 3 segundos.", "Press Esc 5 times in 3 seconds."))
                    .foregroundStyle(.secondary)
                Text(tr("O Control + Mayúsculas + Espacio", "Or Control + Shift + Space"))
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 13))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.orange.opacity(0.055), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
        .help(tr("Solo durante el modo agente, Esc se reserva para salir. Suelta la tecla entre pulsaciones.",
                 "Only in Agent mode, Esc is reserved for recovery. Release the key between presses."))
    }
}
