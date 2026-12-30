import Foundation

/// Ce qui a vraiment été fait pendant une série.
struct SetLog: Codable, Hashable, Sendable {
    /// Quantité faite, dans l'unité de l'exercice.
    var reps: Int
    /// Charge en kilos, ou `nil` sans poids.
    var weight: Double?

    static let weightStep = 2.5

    var weightLabel: String? {
        weight.map { "\($0.formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "fr_FR")))) kg" }
    }

    func label(_ unit: Exercise.Unit) -> String {
        [unit.label(reps), weightLabel].compactMap { $0 }.joined(separator: " · ")
    }
}

/// Un exercice dans une séance enregistrée : ce qui était prévu et chaque série faite.
struct ExerciseLog: Codable, Hashable, Identifiable, Sendable {
    let id: String
    var name: String
    var unit: Exercise.Unit
    var target: Int
    var plannedSets: Int
    var sets: [SetLog]

    /// Retrouve le même exercice d'une séance à l'autre.
    var key: String {
        name.trimmingCharacters(in: .whitespaces).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) + unit.rawValue
    }

    /// « 4 × 10 rép. · 60 kg », « 10, 10, 8 rép. · 60 kg », ou « 8, 8 rép. à 62,5 kg, puis 10 rép. à 60 kg ».
    var summary: String {
        guard let first = sets.first else { return "Pas fait" }
        if sets.count > 1, sets.allSatisfy({ $0 == first }) { return "\(sets.count) × \(first.label(unit))" }
        // Les séries qui se suivent au même poids sont regroupées.
        var groups: [(weight: String?, amounts: [Int])] = []
        for set in sets {
            if let last = groups.last, last.weight == set.weightLabel {
                groups[groups.count - 1].amounts.append(set.reps)
            } else {
                groups.append((set.weightLabel, [set.reps]))
            }
        }
        func amounts(_ list: [Int]) -> String { (list.dropLast().map(String.init) + [unit.label(list[list.count - 1])]).joined(separator: ", ") }
        if groups.count == 1 { return [amounts(groups[0].amounts), groups[0].weight].compactMap { $0 }.joined(separator: " · ") }
        return groups.map { amounts($0.amounts) + ($0.weight.map { " à \($0)" } ?? " sans poids") }.joined(separator: ", puis ")
    }
}
