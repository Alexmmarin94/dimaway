// Render a preview from the mounted artwork and system icons without
// recording the desktop or automating Finder.
import AppKit

let mount = URL(fileURLWithPath: CommandLine.arguments[1])
let sky = NSImage(contentsOf: mount.appendingPathComponent(".background.tiff"))!
precondition(sky.size == NSSize(width: 600, height: 360))
let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 720,
                             bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                             isPlanar: false, colorSpaceName: .deviceRGB,
                             bytesPerRow: 0, bitsPerPixel: 0)!
image.size = sky.size
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)!
sky.draw(in: NSRect(origin: .zero, size: sky.size))
for (name, x) in [("DimAway", 150.0), ("Applications", 450.0)] {
    let path = mount.appendingPathComponent(name == "DimAway" ? "DimAway.app" : name)
    let icon = NSWorkspace.shared.icon(forFile: path.path)
    icon.draw(in: NSRect(x: x - 50, y: 160, width: 100, height: 100))
    let label = NSAttributedString(string: name, attributes: [
        .font: NSFont.systemFont(ofSize: 14, weight: .medium),
        .foregroundColor: NSColor.black
    ])
    label.draw(at: NSPoint(x: x - label.size().width / 2, y: 136))
}
NSGraphicsContext.restoreGraphicsState()
try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: ".build/Installer.png"))
