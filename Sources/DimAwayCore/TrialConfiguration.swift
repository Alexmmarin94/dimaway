import Foundation

/// A verified manual restore can be reused only for the same unambiguous desktop.
/// Display order and temporary CoreGraphics IDs can change across launches.
public struct TrialConfiguration: Codable, Equatable {
    private struct Screen: Codable, Equatable {
        let portrait: Bool
        let mode: Mode
    }

    private let screens: [String: Screen]

    public init?(_ displays: [Display], modes: [String: Mode]) {
        guard !displays.isEmpty else { return nil }
        var entries = [String: Screen]()
        for display in displays {
            guard let key = display.key, !key.isEmpty, entries[key] == nil else { return nil }
            entries[key] = Screen(portrait: display.portrait, mode: modes[key] ?? .automatic)
        }
        screens = entries
    }
}
