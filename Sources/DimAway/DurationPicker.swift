import SwiftUI
import DimAwayCore

struct SessionTime: Equatable {
    let seconds: Int

    init(seconds: Int) {
        self.seconds = (0...35_999_999).contains(seconds) ? seconds : 0
    }

    init?(hours: String, minutes: String, seconds: String) {
        func parse(_ text: String) -> Int? {
            text.isEmpty ? 0 : (text.allSatisfy(\.isNumber) ? Int(text) : nil)
        }
        guard let h = parse(hours), let m = parse(minutes), let s = parse(seconds),
              (0...9999).contains(h), (0...59).contains(m), (0...59).contains(s),
              h + m + s > 0 else { return nil }
        self.init(seconds: h * 3600 + m * 60 + s)
    }

    var length: SessionLength { seconds == 0 ? .unlimited : .timed(seconds: seconds) }
    var title: String {
        if seconds == 0 { return tr("Hasta que vuelva", "Until I return") }
        let parts = [(seconds / 3600, "h"), (seconds / 60 % 60, "min"), (seconds % 60, "s")]
        return parts.filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: " ")
    }
}

struct DurationPicker: View {
    @Binding var seconds: Int
    let savings: Bool
    @State private var editing = false

    var body: some View {
        Button { editing = true } label: {
            HStack(spacing: 7) {
                Image(systemName: "clock")
                Text(tr("Duración", "Duration"))
                Spacer()
                Text(SessionTime(seconds: seconds).title).fontWeight(.medium)
                Image(systemName: "chevron.up.chevron.down").font(.caption)
            }
            .font(.system(size: 13))
            .padding(.horizontal, 12).frame(height: 34)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(tr("Cambiar la duración de Activar descanso. La prueba dura siempre 10 segundos.",
                 "Set how long Darken displays lasts. The test always lasts 10 seconds."))
        .popover(isPresented: $editing) {
            DurationEditor(seconds: seconds, savings: savings) { value in
                seconds = value
                editing = false
            }
        }
    }
}

struct DurationEditor: View {
    let savings: Bool
    let apply: (Int) -> Void
    @State private var hours: String
    @State private var minutes: String
    @State private var seconds: String

    init(seconds: Int, savings: Bool, apply: @escaping (Int) -> Void) {
        self.savings = savings
        self.apply = apply
        let value = seconds > 0 ? seconds : 1800
        _hours = State(initialValue: String(value / 3600))
        _minutes = State(initialValue: String(value / 60 % 60))
        _seconds = State(initialValue: String(value % 60))
    }

    private func field(_ label: String, _ text: Binding<String>) -> some View {
        VStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            TextField(label, text: text).multilineTextAlignment(.center)
                .textFieldStyle(.roundedBorder).labelsHidden()
        }
    }

    var body: some View {
        let custom = SessionTime(hours: hours, minutes: minutes, seconds: seconds)
        VStack(alignment: .leading, spacing: 12) {
            Text(savings ? tr("Ahorro máximo", "Max savings") : tr("Acceso remoto", "Remote access")).font(.headline)
            Text(tr("Se aplica a Activar descanso. La prueba siempre dura 10 segundos.",
                    "Applies to Darken displays. The test always lasts 10 seconds."))
                .foregroundStyle(.secondary)
            Button { apply(0) } label: {
                Label(tr("Hasta que vuelva", "Until I return"), systemImage: "infinity").frame(maxWidth: .infinity)
            }
            HStack {
                ForEach([900, 3600, 28800], id: \.self) { value in
                    Button { apply(value) } label: {
                        Text(SessionTime(seconds: value).title).frame(maxWidth: .infinity)
                    }
                }
            }
            Divider()
            HStack {
                field(tr("Horas", "Hours"), $hours)
                field(tr("Minutos", "Minutes"), $minutes)
                field(tr("Segundos", "Seconds"), $seconds)
            }
            if custom == nil {
                Text(tr("Usa de 1 segundo a 9999 horas, con minutos y segundos entre 0 y 59.",
                        "Enter at least 1 second. Use 0–9999 hours and 0–59 minutes and seconds."))
                    .foregroundStyle(.orange).font(.caption)
            }
            Button {
                if let custom { apply(custom.seconds) }
            } label: {
                Text(tr("Aplicar", "Apply")).frame(maxWidth: .infinity)
            }.disabled(custom == nil).keyboardShortcut(.defaultAction)
        }
        .padding(18).frame(width: 310).fixedSize(horizontal: false, vertical: true)
    }
}
