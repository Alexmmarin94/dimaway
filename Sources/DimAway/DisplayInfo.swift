import SwiftUI
import DimAwayCore

/// Explain the measurement on this connection, without inferring which
/// component of a monitor, adapter or KVM caused a transport failure.
struct DisplayInfo {
    let report: Report
    let mode: Mode

    private var recovery: Bool {
        report.brightnessRestored == false || report.gammaRestored == false
    }

    var warning: Bool {
        recovery || report.minimumVerified == false || (report.probe != nil && report.original == nil)
    }

    var headline: String {
        if report.checking || recovery || report.original != nil { return report.summary }
        return tr("Solo imagen · Brillo sin cambios", "Image only · Brightness unchanged")
    }

    var reason: String {
        if report.checking {
            return tr("DimAway está consultando el brillo en segundo plano.",
                      "DimAway is checking brightness in the background.")
        }
        if recovery {
            return tr("No se pudo confirmar la restauración de todos los ajustes.",
                      "DimAway could not confirm that all settings were restored.")
        }
        if let original = report.original {
            if report.minimumVerified == false {
                if original.matches(report.dimmed) {
                    return tr("Tras pedir el mínimo, el monitor devolvió el mismo brillo.",
                              "The monitor still reported its original brightness after the request.")
                }
                return tr("El monitor indicó el brillo inicial, pero no se pudo confirmar el mínimo.",
                          "The initial brightness was readable, but the minimum could not be verified.")
            }
            if report.minimumVerified == true {
                if original.matches(original.minimum) {
                    return tr("El monitor ya indicaba el mínimo. No hubo que cambiar el brillo.",
                              "The monitor was already at minimum. No brightness change was needed.")
                }
                if report.brightnessRestored == true {
                    return tr("El monitor confirmó el brillo inicial, el mínimo y la vuelta al valor original.",
                              "The monitor confirmed its starting brightness, the minimum and the return to its original level.")
                }
                return tr("El monitor confirmó que llegó al mínimo.", "The monitor confirmed minimum brightness.")
            }
            return tr("El Mac ha leído el brillo. La prueba comprueba si también puede cambiarlo y restaurarlo.",
                      "The Mac read the brightness. The test checks whether it can also change and restore it.")
        }
        switch report.probe {
        case .sendFailed:
            return tr("El Mac detectó la pantalla, pero no pudo enviarle la consulta de brillo por DDC/CI.",
                      "The Mac detected this display but could not send the DDC/CI brightness request.")
        case .readFailed:
            return tr("El Mac envió la consulta de brillo, pero falló la lectura de la respuesta.",
                      "The Mac sent the brightness request but could not read the reply.")
        case .noReply:
            return tr("La consulta de brillo devolvió una respuesta vacía.",
                      "The brightness request returned an empty reply.")
        case .noRoute:
            return tr("El Mac no pudo identificar un canal de brillo exclusivo para esta pantalla.",
                      "The Mac could not identify a unique brightness channel for this display.")
        case .unsupported:
            return tr("El monitor indicó que no admite este control de brillo.",
                      "The monitor reported that this brightness control is unsupported.")
        case .timeout:
            return tr("La consulta de brillo tardó más de tres segundos y se canceló.",
                      "The brightness request was stopped after three seconds.")
        case .unavailable:
            return tr("El proceso que consulta el brillo no pudo completar la lectura.",
                      "The brightness check could not finish reading the display.")
        case .invalidReply, .measured:
            return tr("La respuesta no contenía un nivel de brillo fiable.",
                      "The reply did not contain a reliable brightness level.")
        case nil:
            return tr("Has elegido un método que solo oscurece la imagen.",
                      "Your selected method only darkens the picture.")
        }
    }

    var impact: String {
        if report.checking {
            return tr("Puedes cambiar de método, pulsar Listo o comenzar el descanso sin esperar.",
                      "You can switch methods, click Done or start darkening without waiting.")
        }
        if recovery {
            return tr("Pulsa Restaurar pantallas antes de iniciar otro descanso.",
                      "Choose Restore displays before starting another session.")
        }
        if report.original == nil {
            return tr("La imagen se cubre de negro. La luz del panel sigue al mismo nivel y el negro puede verse gris.",
                      "The picture turns black. The backlight stays at its current level, so black may look grey.")
        }
        if report.minimumVerified == false {
            return tr("La imagen se cubre de negro. El panel puede seguir emitiendo luz. Comprueba el brillo en el monitor.",
                      "The picture turns black. The panel may still glow. Check brightness in the monitor menu.")
        }
        if report.minimumVerified == true {
            if report.brightnessRestored != true || report.original?.matches(report.original?.minimum) == true {
                return tr("El ajuste mínimo del monitor puede dejar algo de luz.",
                          "The lowest brightness setting can still leave some light.")
            }
            return tr("Las flechas indican los niveles antes, durante y después de la prueba. El 0 % es el ajuste mínimo del monitor y puede dejar algo de luz.",
                      "Arrows show levels before, during and after the test. 0% is the monitor’s lowest setting and can still leave some light.")
        }
        return tr("Pulsa Probar 10 segundos para comprobar el resultado sin apagar la señal.",
                  "Use Test for 10 seconds to check the result while keeping video active.")
    }

    var suggestion: String? {
        guard !report.checking, !recovery, report.original == nil else { return nil }
        switch report.probe {
        case .sendFailed, .readFailed, .noReply, .timeout, .invalidReply:
            if mode == .hdmi {
                return tr("HDMI alternativo no obtuvo una lectura. Puedes elegir Capa negra para omitir las consultas de brillo.",
                          "Alternate HDMI could not read brightness. Choose Black overlay to skip brightness checks.")
            }
            return tr("El monitor, el puerto o el KVM pueden limitar el control. Prueba HDMI alternativo solo en esta pantalla.",
                      "The monitor, port or KVM may limit control. Try Alternate HDMI on this display only.")
        case .unsupported, .noRoute, .unavailable, .measured:
            return tr("Puedes ajustar el brillo desde el propio monitor y usar Capa negra para conservar ese nivel.",
                      "Set brightness on the monitor itself and use Black overlay to keep that level.")
        case nil:
            return tr("Elige el modo automático para comprobar si se puede bajar el brillo físico.",
                      "Choose automatic mode to check whether hardware brightness can be lowered.")
        }
    }

    var hint: String { [reason, impact, suggestion].compactMap { $0 }.joined(separator: " ") }
}

struct DisplayInfoButton: View {
    let info: DisplayInfo
    let canConfigure: Bool
    let openSettings: () -> Void
    @State private var presented = false

    var body: some View {
        Button { presented.toggle() } label: {
            Image(systemName: "info.circle")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(info.warning ? Color.orange : Color(red: 0.71, green: 0.80, blue: 1))
                .frame(width: 26, height: 32).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(info.hint)
        .accessibilityLabel(tr("Información de ", "Information for ") + info.report.display.name)
        .accessibilityHint(info.hint)
        .popover(isPresented: $presented, arrowEdge: .trailing) {
            DisplayInfoCard(info: info, canConfigure: canConfigure) {
                presented = false
                openSettings()
            }
        }
    }
}

struct DisplayInfoCard: View {
    let info: DisplayInfo
    let canConfigure: Bool
    let openSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text(info.report.display.name).font(.headline)
            Text(info.report.summary).font(.system(size: 12, weight: .medium))
                .foregroundStyle(info.warning ? Color.orange : Color(red: 0.71, green: 0.80, blue: 1))
            Divider()
            Text(info.mode.label).fontWeight(.semibold)
            Text(info.mode.explanation).foregroundStyle(.secondary)
            Divider()
            Text(info.reason)
            Text(info.impact).foregroundStyle(.secondary)
            if let suggestion = info.suggestion { Text(suggestion) }
            if canConfigure {
                Button(action: openSettings) {
                    Label(tr("Ajustes de pantalla", "Display settings"), systemImage: "slider.horizontal.3")
                }.buttonStyle(.plain).foregroundStyle(Color(red: 0.71, green: 0.80, blue: 1))
            }
        }
        .font(.system(size: 13))
        .padding(18).frame(width: 306, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}
