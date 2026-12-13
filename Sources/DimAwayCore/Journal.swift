import Foundation

struct Backup: Codable {
    var gamma: Gamma?
    var brightness: Brightness?
    var alternate: Bool? // Preserve the selected transport for interrupted restores.

    var empty: Bool { gamma == nil && brightness == nil }
    var valid: Bool {
        !empty && (gamma.map { $0.valid && !$0.isBlack } ?? true) && (brightness?.valid ?? true)
    }
}

/// A missing file means there is no outstanding change. A damaged file must never
/// be treated as missing, or activation could replace the only recovery data.
struct Journal {
    let url: URL

    func load() throws -> [String: Backup] {
        do {
            let entries = try JSONDecoder().decode([String: Backup].self, from: Data(contentsOf: url))
            guard entries.allSatisfy({ !$0.key.isEmpty && $0.value.valid }) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return entries
        } catch CocoaError.fileReadNoSuchFile {
            return [:]
        }
    }

    func save(_ entries: [String: Backup]) throws {
        if entries.isEmpty {
            do { try FileManager.default.removeItem(at: url) }
            catch CocoaError.fileNoSuchFile {}
        } else {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try JSONEncoder().encode(entries).write(to: url, options: .atomic)
        }
    }
}
