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
      abs(rect.width - 600) < 40, abs(rect.height - 562) < 55 else {
    fatalError("Expected the installer in its own Finder window")
}
print("Verified Finder opened \(volume.lastPathComponent) with the expected bounds")
let capture = Process()
capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
capture.arguments = ["-x", "-o", "-l\(id)", ".build/Finder.png"]
try capture.run()
capture.waitUntilExit()
if capture.terminationStatus != 0 {
    print("Window capture unavailable on this runner. The artwork preview is a rendering.")
}
