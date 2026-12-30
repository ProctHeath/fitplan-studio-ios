import Foundation

/// Table Ciqual 2025 de l'Anses, embarquée dans l'app : elle marche sans internet.
/// `ciqual.json` est tiré tel quel du fichier officiel : un aliment auquel il manque
/// les calories, les protéines, les glucides ou les lipides n'y figure pas.
actor CiqualTable {
    static let shared = CiqualTable()

    /// Mention demandée par la licence de la table.
    static let source = "Anses. 2025. Table de composition nutritionnelle des aliments Ciqual"

    private struct Row: Decodable {
        let nom: String
        let kcal, p, g, l: Double
    }

    private struct Entry {
        let food: Food
        /// Mots du nom avant la première virgule ou parenthèse, qui dit de quel aliment il s'agit.
        let head: [String]
        let rest: [String]
        /// Nom avec ses pluriels : « pâtes » vise les pâtes avant la pâte à tarte.
        let exact: Set<String>
        /// Fait passer ce qu'on mange avant l'aliment cru, séché ou en poudre.
        let rank: Int
    }

    private lazy var entries = Self.load()
    private lazy var byName = Dictionary(entries.map { ($0.food.name, $0.food) }, uniquingKeysWith: { first, _ in first })

    func food(named name: String) -> Food? { byName[name] }

    /// Aliments dont le nom contient tous les mots cherchés, du plus proche au plus éloigné.
    func search(_ text: String, limit: Int = 60) -> [Food] {
        let words = Self.words(in: text)
        guard !words.isEmpty else { return [] }
        let exact = Set(text.searchWords)
        return entries.enumerated()
            .compactMap { index, entry in
                Self.distance(from: words, to: entry)
                    .map { ($0 + entry.rank + (exact.isSubset(of: entry.exact) ? 0 : 4), index, entry.food) }
            }
            .sorted { ($0.0, $0.1) < ($1.0, $1.1) }
            .prefix(limit)
            .map(\.2)
    }

    private static func load() -> [Entry] {
        guard let url = Bundle.main.url(forResource: "ciqual", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rows = try? JSONDecoder().decode([Row].self, from: data) else {
            assertionFailure("ciqual.json est absent ou illisible")
            return []
        }
        return rows.map { row in
            let cut = row.nom.firstIndex { $0 == "," || $0 == "(" } ?? row.nom.endIndex
            return Entry(food: Food(id: "ciqual-\(row.nom)", name: row.nom,
                                    per100g: Nutrients(calories: row.kcal, protein: row.p, carbs: row.g, fat: row.l)),
                         head: words(in: String(row.nom[..<cut])), rest: words(in: String(row.nom[cut...])),
                         exact: Set(row.nom.searchWords), rank: rank(of: Set(words(in: row.nom))))
        }
    }

    private static func rank(of words: Set<String>) -> Int {
        var rank = 0
        if !words.isDisjoint(with: ["poudre", "sec", "seche", "sechee", "deshydrate", "deshydratee"]) { rank += 20 }
        if !words.isDisjoint(with: ["cru", "crue"]) { rank += 5 }
        if !words.isDisjoint(with: ["preemballe", "preemballee", "surgele", "surgelee", "appertise", "appertisee"]) { rank += 3 }
        if words.isSuperset(of: ["aliment", "moyen"]) { rank -= 5 }
        return rank
    }

    private static let ignored: Set = ["de", "du", "des", "d", "la", "le", "les", "l", "a", "au", "aux", "et", "ou", "en"]

    /// Mots sans accents, sans pluriel et sans articles.
    static func words(in text: String) -> [String] {
        text.searchWords.filter { !ignored.contains($0) }.map(singular)
    }

    private static func singular(_ word: String) -> String {
        guard word.count > 3, let last = word.last, last == "s" || last == "x" else { return word }
        return String(word.dropLast())
    }

    /// Plus c'est petit, plus l'aliment correspond ; `nil` s'il manque un mot.
    /// Seul le début d'un mot compte : « riz » ne trouve pas « chorizo ».
    private static func distance(from words: [String], to entry: Entry) -> Int? {
        var total = 0
        for word in words {
            if entry.head.contains(word) {
                total += entry.head.first == word ? 0 : 6
            } else if entry.head.contains(where: { $0.hasPrefix(word) }) {
                total += 12
            } else if entry.rest.contains(word) {
                total += 20
            } else if entry.rest.contains(where: { $0.hasPrefix(word) }) {
                total += 30
            } else {
                return nil
            }
        }
        // « Pomme de terre » passe après « Pomme », et un plat après l'aliment seul.
        return total + max(0, entry.head.count - words.count) * 10 + entry.rest.count
    }
}
