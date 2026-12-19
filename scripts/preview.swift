// Build-time only. Finder displays the instructions even if the app can't launch.
import AppKit

let build = URL(fileURLWithPath: ".build", isDirectory: true)
let shortcut = "Privacy.inetloc"
let panel = "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension"
let window = NSSize(width: 600, height: 562)
let icons = [
    ("DimAway.app", "DimAway", 150, 150),
    ("Applications", "Applications", 450, 150),
    (shortcut, "Privacy", 489, 404)
]

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func bitmap(size: NSSize, scale: Int, draw: () -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale,
        pixelsHigh: Int(size.height) * scale, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
    draw()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

// Finder positions are measured from the top left.
func rect(_ x: CGFloat, _ top: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect {
    NSRect(x: x, y: window.height - top - h, width: w, height: h)
}

func line(_ text: String, x: CGFloat, top: CGFloat, size: CGFloat,
          weight: NSFont.Weight, ink: Int, width: CGFloat, center: Bool = false) {
    let label = NSMutableAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: color(ink)
    ])
    for phrase in ["Privacy", "“Open”", "«Abrir»", "«Abrir igualmente»", "“Open Anyway”", "«Listo»", "“Done”"] {
        let range = (text as NSString).range(of: phrase)
        if range.location != NSNotFound {
            label.addAttribute(.font, value: NSFont.systemFont(ofSize: size, weight: .semibold),
                               range: range)
        }
    }
    precondition(label.size().width <= width, "Installer text overflows: \(text)")
    let left = center ? x - label.size().width / 2 : x
    label.draw(at: NSPoint(x: left, y: window.height - top - label.size().height))
}

func guide(_ title: String, _ steps: [String], top: CGFloat) {
    line(title, x: 28, top: top, size: 16, weight: .bold, ink: 0xffffff, width: 376)
    for (index, step) in steps.enumerated() {
        line(step, x: 28, top: top + 25 + CGFloat(index) * 18,
             size: 13.5, weight: .regular, ink: 0xd5defe, width: 375)
    }
}

func drawInstaller(_ sky: NSImage) {
    let night = color(0x141b3f)
    night.setFill()
    NSRect(origin: .zero, size: window).fill()
    sky.draw(in: rect(0, 0, 600, 360))
    NSGradient(starting: night, ending: night.withAlphaComponent(0))!
        .draw(in: rect(0, 283, 600, 77), angle: 90)
    guide("Open DimAway from Applications", [
        "If Apple can’t verify the app, click “Done”.",
        "Double-click Privacy. If prompted, click “Open”.",
        "In Settings, find DimAway under Privacy & Security.",
        "If you trust the app, choose “Open Anyway”."
    ], top: 320)
    color(0x38416a).setFill()
    rect(28, 423, 369, 1).fill()
    guide("Abre DimAway desde Aplicaciones", [
        "Si Apple no puede verificarla, pulsa «Listo».",
        "Haz doble clic en Privacy. Si se te pide, pulsa «Abrir».",
        "Busca DimAway en Privacidad y seguridad.",
        "Si confías en la app, elige «Abrir igualmente»."
    ], top: 432)
    color(0xe4eaff).setFill()
    NSBezierPath(roundedRect: rect(409, 334, 160, 180), xRadius: 22, yRadius: 22).fill()
    line("Double-click  /  Doble clic", x: 489, top: 488, size: 11,
         weight: .medium, ink: 0x384472, width: 144, center: true)
}

func prepare() throws {
    for scale in [1, 2] {
        let suffix = scale == 1 ? "" : "@2x"
        let sky = NSImage(contentsOfFile: "Resources/Installer/Sky\(suffix).png")!
        let background = bitmap(size: window, scale: scale) { drawInstaller(sky) }
        try background.representation(using: .tiff, properties: [:])!
            .write(to: build.appendingPathComponent("Guide\(suffix).tiff"))
    }
    // A standard Finder location document, with a URL as its only content.
    let link = build.appendingPathComponent(shortcut)
    let data = try PropertyListSerialization.data(fromPropertyList: ["URL": panel], format: .xml, options: 0)
    try data.write(to: link, options: .atomic)
    let fm = FileManager.default
    try fm.setAttributes([.extensionHidden: true, .posixPermissions: 0o644], ofItemAtPath: link.path)
    let icon = NSImage(size: NSSize(width: 128, height: 128))
    let rep = bitmap(size: icon.size, scale: 4) {
        let tile = NSBezierPath(roundedRect: NSRect(x: 15, y: 15, width: 98, height: 98),
                                xRadius: 25, yRadius: 25)
        NSGradient(starting: color(0x344cba), ending: color(0x607feb))!.draw(in: tile, angle: 90)
        let symbol = NSImage(systemSymbolName: "gearshape.fill", accessibilityDescription: nil)!
        let area = NSRect(x: 34, y: 34, width: 60, height: 60)
        symbol.withSymbolConfiguration(.init(paletteColors: [.white]))!.draw(in: area)
    }
    icon.addRepresentation(rep)
    precondition(NSWorkspace.shared.setIcon(icon, forFile: link.path, options: []))
    let layout: [String: Any] = [
        "width": Int(window.width), "height": Int(window.height), "link": shortcut,
        "positions": Dictionary(uniqueKeysWithValues: icons.map { ($0.0, [$0.2, $0.3]) })
    ]
    try JSONSerialization.data(withJSONObject: layout).write(to: build.appendingPathComponent("layout.json"))
}

func preview(_ mount: URL) throws {
    let artwork = NSImage(contentsOf: mount.appendingPathComponent(".background.tif"))!
    precondition(artwork.size == window)
    // Validate the actual two image representations, not just a composite.
    for scale in [1, 2] {
        let w = Int(window.width) * scale
        let h = Int(window.height) * scale
        let rep = artwork.representations.compactMap { $0 as? NSBitmapImageRep }
            .first { $0.pixelsWide == w && $0.pixelsHigh == h }!
        for top in [320, 432] {
            var light = 0
            var dark = 0
            for y in (top * scale)..<((top + 98) * scale) {
                for x in stride(from: 28 * scale, to: 398 * scale, by: 3) {
                    let red = rep.colorAt(x: x, y: y)!.usingColorSpace(.deviceRGB)!.redComponent
                    if red > 0.65 { light += 1 }
                    if red < 0.3 { dark += 1 }
                }
            }
            precondition(light > 400 * scale * scale && dark > 6500 * scale * scale,
                         "Missing installer text or background")
        }
        print("Verified both guide blocks at \(scale)x")
    }
    let link = mount.appendingPathComponent(shortcut)
    let data = try Data(contentsOf: link)
    let values = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String]
    precondition(values == ["URL": panel])
    let output = bitmap(size: window, scale: 2) {
        artwork.draw(in: NSRect(origin: .zero, size: window))
        for (file, label, left, top) in icons {
            let item = mount.appendingPathComponent(file)
            let icon = NSWorkspace.shared.icon(forFile: item.path)
            icon.draw(in: rect(CGFloat(left - 50), CGFloat(top - 50), 100, 100))
            line(label, x: CGFloat(left), top: CGFloat(top + 57), size: 14, weight: .medium,
                 ink: 0x101329, width: 150, center: true)
        }
    }
    try output.representation(using: .png, properties: [:])!.write(to: build.appendingPathComponent("Installer.png"))
}

if CommandLine.arguments[1] == "--prepare" {
    try prepare()
} else {
    try preview(URL(fileURLWithPath: CommandLine.arguments[1]))
}
