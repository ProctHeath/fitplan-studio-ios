import Foundation

/// Sauvegarde locale en JSON, écrite hors du fil principal.
/// Les données des anciennes versions (UserDefaults) sont relues si aucun fichier n'existe.
final class FileStorage: @unchecked Sendable {
    private let directory: URL
    private let legacy: UserDefaults?
    private let queue = DispatchQueue(label: "fitplan.storage", qos: .userInitiated)

    init(directory: URL = .applicationSupportDirectory.appending(path: "FitPlan"), legacy: UserDefaults? = .standard) {
        self.directory = directory
        self.legacy = legacy
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private func url(_ name: String) -> URL { directory.appending(path: "\(name).json") }

    func load<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        queue.sync {
            if let data = try? Data(contentsOf: url(name)) {
                if let value = try? JSONDecoder().decode(T.self, from: data) { return value }
                // Fichier illisible : on le met de côté au lieu de l'écraser.
                let backup = directory.appending(path: "\(name)-illisible.json")
                try? FileManager.default.removeItem(at: backup)
                try? FileManager.default.moveItem(at: url(name), to: backup)
                return nil
            }
            guard let data = legacy?.data(forKey: name) else { return nil }
            return try? JSONDecoder().decode(T.self, from: data)
        }
    }

    func save<T: Encodable & Sendable>(_ value: T, _ name: String) {
        queue.async { [self] in
            guard let data = try? JSONEncoder().encode(value) else { return }
            try? data.write(to: url(name), options: .atomic)
        }
    }

    func delete(_ name: String) {
        queue.async { [self] in
            try? FileManager.default.removeItem(at: url(name))
            legacy?.removeObject(forKey: name)
        }
    }

    /// Lit puis retire un ancien réglage.
    func takeLegacyInteger(_ name: String) -> Int? {
        guard let legacy, legacy.object(forKey: name) != nil else { return nil }
        defer { legacy.removeObject(forKey: name) }
        return legacy.integer(forKey: name)
    }

    /// Attend la fin des écritures en cours.
    func flush() { queue.sync {} }
}
