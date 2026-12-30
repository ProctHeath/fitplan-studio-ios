import Foundation

struct Exercise: Identifiable, Codable, Equatable {
    enum Unit: String, Codable, CaseIterable, Identifiable, Sendable {
        case reps, seconds, minutes
        var id: Self { self }
        var label: String {
            switch self {
            case .reps: return "Répétitions"
            case .seconds: return "Secondes"
            case .minutes: return "Minutes"
            }
        }

        func label(_ amount: Int) -> String {
            switch self {
            case .reps: return "\(amount) rép."
            case .seconds: return "\(amount) s"
            case .minutes: return "\(amount) min"
            }
        }

        /// Durée d'effort, à 3 s par répétition.
        func seconds(_ amount: Int) -> Int {
            switch self {
            case .reps: return amount * 3
            case .seconds: return amount
            case .minutes: return amount * 60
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
    private(set) var completedSets: Int
    /// Une entrée par série faite.
    private(set) var logs: [SetLog]
    var notes: String?

    init(id: String = UUID().uuidString, name: String, sets: Int, reps: Int, unit: Unit = .reps,
         restSeconds: Int, completedSets: Int = 0, logs: [SetLog] = [], notes: String? = nil) {
        self.id = id
        self.name = name
        self.sets = sets
        self.reps = reps
        self.unit = unit
        self.restSeconds = restSeconds
        self.completedSets = completedSets
        self.logs = logs
        self.notes = notes
        complete(completedSets, with: SetLog(reps: reps))
    }

    /// Les séries ajoutées reçoivent `log`, celles retirées perdent leur résultat.
    mutating func complete(_ count: Int, with log: SetLog) {
        completedSets = min(max(count, 0), sets)
        logs = Array(logs.prefix(completedSets))
        logs += Array(repeating: log, count: completedSets - logs.count)
    }

    mutating func setLog(_ log: SetLog, at index: Int) {
        if logs.indices.contains(index) { logs[index] = log }
    }

    /// Retrouve le même exercice d'une séance à l'autre.
    var key: String { log.key }

    var log: ExerciseLog {
        ExerciseLog(id: id, name: name, unit: unit, target: reps, plannedSets: sets, sets: logs)
    }

    /// Part d'effort et de repos prévu d'une série.
    func setSeconds(_ amount: Int) -> Double {
        Double(unit.seconds(amount)) + Double((sets - 1) * restSeconds) / Double(max(sets, 1))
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
        logs = (try? c.decode([SetLog].self, forKey: .logs)) ?? []
        if let done = try? c.decode(Int.self, forKey: .completedSets) {
            completedSets = done
        } else {
            let old = try decoder.container(keyedBy: LegacyKeys.self)
            completedSets = (try? old.decode(Bool.self, forKey: .isCompleted)) == true ? sets : 0
        }
        notes = try? c.decode(String.self, forKey: .notes)
        complete(completedSets, with: SetLog(reps: reps))
    }

    var isCompleted: Bool { completedSets >= sets }

    /// Durée d'effort d'une série, ou `nil` pour un exercice compté en répétitions.
    var workSeconds: Int? { unit == .reps ? nil : unit.seconds(reps) }

    /// La prochaine série à faire.
    var setLabel: String {
        sets > 1 ? "Série \(min(completedSets + 1, sets)) sur \(sets)" : "Série unique"
    }

    var amountLabel: String { unit.label(reps) }

    var summary: String {
        let amount = sets > 1 ? "\(sets) × \(amountLabel)" : amountLabel
        return restSeconds > 0 ? "\(amount) · repos \(restSeconds) s" : amount
    }

    /// Estimation effort + repos, à 3 s par répétition.
    var estimatedSeconds: Int {
        sets * unit.seconds(reps) + max(0, sets - 1) * restSeconds
    }
}
