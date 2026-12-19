import SwiftUI
import DimAwayCore

extension Mode {
    var explanation: String {
        switch self {
        case .automatic:
            return tr("Cubre la pantalla de negro e intenta bajar y restaurar el brillo físico. Si no puede leerlo, lo deja intacto.",
                      "Covers the screen in black and tries to lower and restore hardware brightness. If it can’t read the level, it leaves it alone.")
        case .hdmi:
            return tr("Prueba otra vía de control por el mismo cable cuando falla el modo automático. Exige dos lecturas iguales antes de cambiar el brillo.",
                      "Tries another control address on the same cable if automatic mode fails. Requires two matching readings before changing brightness.")
        case .visual:
            return tr("Añade a la capa negra un ajuste temporal de color, si es compatible. Mantiene el brillo físico y omite las consultas al monitor.",
                      "Adds a temporary color adjustment to the black overlay where supported. Skips brightness checks and leaves the backlight alone.")
        case .overlay:
            return tr("Solo coloca una capa negra. Evita las consultas de brillo y los cambios de color. En un LCD puede quedar luz visible.",
                      "Only covers the screen in black. Skips brightness checks and color changes. An LCD may still glow.")
        }
    }
}

struct MethodGuide: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text(tr("Métodos por pantalla", "Display methods")).font(.headline)
            ForEach(Mode.allCases, id: \.self) { mode in
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text(mode.label).fontWeight(.semibold)
                    Text(mode.explanation).foregroundStyle(.secondary)
                }
            }
        }
        .font(.system(size: 13))
        .padding(18).frame(width: 342).fixedSize(horizontal: false, vertical: true)
    }
}
