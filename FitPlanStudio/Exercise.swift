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
    var isCompleted: Bool
    var notes: String?

    init(id: String = UUID().uuidString, name: String, sets: Int, reps: Int, unit: Unit = .reps,
         restSeconds: Int, isCompleted: Bool = false, notes: String? = nil) {
        self.id = id
        self.name = name
        self.sets = sets
        self.reps = reps
        self.unit = unit
        self.restSeconds = restSeconds
        self.isCompleted = isCompleted
        self.notes = notes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        sets = try c.decode(Int.self, forKey: .sets)
        reps = try c.decode(Int.self, forKey: .reps)
        unit = (try? c.decode(Unit.self, forKey: .unit)) ?? .reps
        restSeconds = try c.decode(Int.self, forKey: .restSeconds)
        isCompleted = (try? c.decode(Bool.self, forKey: .isCompleted)) ?? false
        notes = try? c.decode(String.self, forKey: .notes)
    }

    /// Durée d'effort d'une série, ou `nil` pour un exercice compté en répétitions.
    var workSeconds: Int? {
        switch unit {
        case .reps: return nil
        case .seconds: return reps
        case .minutes: return reps * 60
        }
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
