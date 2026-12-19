// Only inspect the Finder window opened by this test on a disposable runner.
import AppKit

guard ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted" else { exit(1) }
let volume = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first!
func finderWindows() -> [Int: CGRect] {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
    var bounds = [Int: CGRect]()
    for row in list where row[kCGWindowOwnerPID as String] as? Int32 == finder.processIdentifier &&
        row[kCGWindowLayer as String] as? Int == 0 {
        let id = row[kCGWindowNumber as String] as! Int
        bounds[id] = CGRect(dictionaryRepresentation: row[kCGWindowBounds as String] as! CFDictionary)
    }
    return bounds
}

let before = finderWindows()
precondition(NSWorkspace.shared.open(volume))
Thread.sleep(forTimeInterval: 3)
let added = finderWindows().filter { before[$0.key] == nil }
print("New Finder windows: \(added)")
guard added.count == 1, let (id, rect) = added.first,
      rect.width == 600, rect.height == 584 else {
    fatalError("Expected the installer in its own Finder window")
}
print("Verified Finder opened \(volume.lastPathComponent) with the expected bounds")
let capture = Process()
capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
capture.arguments = ["-x", "-o", "-l\(id)", ".build/Finder.png"]
try capture.run()
capture.waitUntilExit()
guard capture.terminationStatus == 0,
      let shot = NSBitmapImageRep(data: try Data(contentsOf: URL(fileURLWithPath: ".build/Finder.png"))) else {
    fatalError("Could not verify the actual Finder window")
}
// Reject the old landscape-only image, a plain white strip or clipped guide.
// Check foreground and background contrast in both languages on screen.
let scale = shot.pixelsWide / Int(rect.width)
precondition(scale >= 1 && shot.pixelsHigh >= Int(rect.height) * scale)
for y in [350, 462] {
    var light = 0
    var dark = 0
    for row in y..<(y + 96) {
        for col in stride(from: 28, to: 398, by: 3) {
            let red = shot.colorAt(x: col * scale, y: row * scale)!.usingColorSpace(.deviceRGB)!.redComponent
            if red > 0.6 { light += 1 }
            if red < 0.35 { dark += 1 }
        }
    }
    precondition(light > 300 && dark > 6500, "Finder did not display the full installer guide")
}
print("Verified guide contrast in the actual Finder window")
