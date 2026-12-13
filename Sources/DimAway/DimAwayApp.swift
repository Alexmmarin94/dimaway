import AppKit
import DimAwayCore
import SwiftUI

@main
enum DimAwayApp {
    @MainActor
    static func main() {
        if CommandLine.arguments.count == 3, CommandLine.arguments[1] == "--hardware" {
            guard let data = Data(base64Encoded: CommandLine.arguments[2]),
                  let job = try? JSONDecoder().decode(Hardware.self, from: data),
                  let actual = job.perform(), let output = try? JSONEncoder().encode(actual) else { exit(1) }
            FileHandle.standardOutput.write(output)
            exit(0)
        }

        let application = NSApplication.shared
        let controller = AppController()
        application.delegate = controller
        application.setActivationPolicy(.regular)
        withExtendedLifetime(controller) { application.run() }
    }
}
