import Foundation

struct Exercise: Identifiable, Codable, Equatable {
    enum Unit: String, Codable, CaseIterable, Identifiable {
        case reps, seconds, minutes
        var id: Self { self }
        var label: String {
            switch self {
            case .reps: return "Répétitions"
            case .seconds: return "Secondes"
            case .minutes: return "Minutes"
            }
        }
    }

    let id: String
    var name: String
    var sets: Int
    /// Quantité par série, exprimée dans `unit`.
    var reps: Int
    var unit: Unit
    var restSeconds: Int
    var completedSets: Int
    var notes: String?

    init(id: String = UUID().uuidString, name: String, sets: Int, reps: Int, unit: Unit = .reps,
         restSeconds: Int, completedSets: Int = 0, notes: String? = nil) {
        self.id = id
        self.name = name
        self.sets = sets
        self.reps = reps
        self.unit = unit
        self.restSeconds = restSeconds
        self.completedSets = completedSets
        self.notes = notes
    }

    /// Les anciennes versions cochaient l'exercice entier.
    private enum LegacyKeys: String, CodingKey { case isCompleted }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        sets = try c.decode(Int.self, forKey: .sets)
        reps = try c.decode(Int.self, forKey: .reps)
        unit = (try? c.decode(Unit.self, forKey: .unit)) ?? .reps
        restSeconds = try c.decode(Int.self, forKey: .restSeconds)
        if let done = try? c.decode(Int.self, forKey: .completedSets) {
            completedSets = min(max(done, 0), sets)
        } else {
            let old = try decoder.container(keyedBy: LegacyKeys.self)
            completedSets = (try? old.decode(Bool.self, forKey: .isCompleted)) == true ? sets : 0
        }
        notes = try? c.decode(String.self, forKey: .notes)
    }

    var isCompleted: Bool { completedSets >= sets }

    /// Durée d'effort d'une série, ou `nil` pour un exercice compté en répétitions.
    var workSeconds: Int? {
        switch unit {
        case .reps: return nil
        case .seconds: return reps
        case .minutes: return reps * 60
        }
    }

    /// La prochaine série à faire.
    var setLabel: String {
        sets > 1 ? "Série \(min(completedSets + 1, sets)) sur \(sets)" : "Série unique"
    }

    var amountLabel: String {
        switch unit {
        case .reps: return "\(reps) rép."
        case .seconds: return "\(reps) s"
        case .minutes: return "\(reps) min"
        }
    }

    var summary: String {
        let amount = sets > 1 ? "\(sets) × \(amountLabel)" : amountLabel
        return restSeconds > 0 ? "\(amount) · repos \(restSeconds) s" : amount
    }

    /// Estimation effort + repos, à 3 s par répétition.
    var estimatedSeconds: Int {
        sets * (workSeconds ?? reps * 3) + max(0, sets - 1) * restSeconds
    }
}
