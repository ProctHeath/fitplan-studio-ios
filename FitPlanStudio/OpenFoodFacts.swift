import Foundation

/// Recherche dans Open Food Facts, base collaborative et gratuite (licence ODbL).
/// Seul le texte recherché est envoyé, jamais le profil.
actor OpenFoodFacts {
    static let shared = OpenFoodFacts()

    private let session: URLSession
    private var cache: [String: [Food]] = [:]

    private static let fields = "code,product_name,product_name_fr,brands,serving_quantity,nutriments"

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 12
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        configuration.httpAdditionalHeaders = ["User-Agent": "FitPlanStudio/\(version) (iOS)"]
        session = URLSession(configuration: configuration)
    }

    /// Texte libre, ou code-barres de 8 à 14 chiffres.
    func search(_ text: String) async throws -> [Food] {
        let words = text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        let query = words.joined(separator: " ")
        guard query.count >= 2 else { return [] }
        if let cached = cache[query] { return cached }

        let foods: [Food]
        if (8...14).contains(query.count), query.allSatisfy(\.isASCII), query.allSatisfy(\.isNumber) {
            foods = try await product(barcode: query)
        } else {
            let french = try await products(matching: "\(query) countries:\"en:france\"")
            let found = french.isEmpty ? try await products(matching: query) : french
            foods = Self.ranked(found, for: query.searchWords)
        }
        if cache.count > 100 { cache.removeAll() }
        cache[query] = foods
        return foods
    }

    private func products(matching query: String) async throws -> [Food] {
        var components = URLComponents(string: "https://search.openfoodfacts.org/search")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "langs", value: "fr"),
            URLQueryItem(name: "sort_by", value: "-unique_scans_n"),
            URLQueryItem(name: "page_size", value: "50"),
            URLQueryItem(name: "fields", value: Self.fields),
        ]
        let response: SearchResponse = try await get(components.url!)
        return response.hits.compactMap(\.value?.food)
    }

    private func product(barcode: String) async throws -> [Food] {
        var components = URLComponents(string: "https://world.openfoodfacts.org/api/v2/product/\(barcode).json")!
        components.queryItems = [URLQueryItem(name: "fields", value: Self.fields)]
        do {
            let response: ProductResponse = try await get(components.url!)
            return [response.product?.food].compactMap { $0 }
        } catch let error as URLError where error.code == .fileDoesNotExist {
            return []
        }
    }

    private func get<T: Decodable>(_ url: URL) async throws -> T {
        let (data, response) = try await session.data(from: url)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 404 { throw URLError(.fileDoesNotExist) }
        guard status == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self, from: data)
    }

    /// Les produits dont le nom contient tous les mots passent devant ;
    /// l'ordre de popularité est gardé dans chaque groupe.
    static func ranked(_ foods: [Food], for words: [String]) -> [Food] {
        var seen = Set<String>()
        var exact: [Food] = []
        var partial: [Food] = []
        for food in foods {
            let label = "\(food.name) \(food.brand ?? "")".searchKey
            guard seen.insert("\(label)|\(Int(food.per100g.calories))").inserted else { continue }
            if words.allSatisfy({ label.contains($0) }) { exact.append(food) } else { partial.append(food) }
        }
        return exact + partial
    }
}

// MARK: - Réponses

private struct SearchResponse: Decodable {
    let hits: [Lossy<OFFProduct>]
}

private struct ProductResponse: Decodable {
    let product: OFFProduct?
}

/// Une fiche mal remplie ne doit pas faire échouer toute la recherche.
private struct Lossy<Value: Decodable>: Decodable {
    let value: Value?
    init(from decoder: Decoder) throws { value = try? Value(from: decoder) }
}

/// Nombre fourni tantôt en nombre, tantôt en texte.
private struct FlexibleNumber: Decodable {
    let value: Double?
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        value = (try? c.decode(Double.self)) ?? (try? c.decode(String.self)).flatMap(Double.init)
    }
}

struct OFFProduct: Decodable {
    let food: Food?

    private enum Keys: String, CodingKey {
        case code, brands, nutriments
        case name = "product_name"
        case nameFr = "product_name_fr"
        case serving = "serving_quantity"
    }

    private enum NutrientKeys: String, CodingKey {
        case kcal = "energy-kcal_100g"
        case kilojoules = "energy-kj_100g"
        case protein = "proteins_100g"
        case carbs = "carbohydrates_100g"
        case fat = "fat_100g"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        let code = try c.decode(String.self, forKey: .code)
        let names = [try? c.decode(String.self, forKey: .nameFr), try? c.decode(String.self, forKey: .name)]
        let name = names.compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }.first { !$0.isEmpty }

        // La recherche renvoie un tableau, la fiche produit un texte séparé par des virgules.
        let brands = (try? c.decode([String].self, forKey: .brands))
            ?? (try? c.decode(String.self, forKey: .brands))?.components(separatedBy: ",")
        let brand = brands?.first?
            .replacingOccurrences(of: "xx:", with: "")
            .trimmingCharacters(in: .whitespaces)
            .capitalizedIfLowercase

        guard let name, let n = try? c.nestedContainer(keyedBy: NutrientKeys.self, forKey: .nutriments) else {
            food = nil
            return
        }
        func number(_ key: NutrientKeys) -> Double? { (try? n.decode(FlexibleNumber.self, forKey: key))?.value }

        // Sans valeurs complètes et plausibles, le produit fausserait les totaux.
        guard let calories = number(.kcal) ?? number(.kilojoules).map({ $0 / 4.184 }),
              let protein = number(.protein), let carbs = number(.carbs), let fat = number(.fat),
              (0...900).contains(calories),
              [protein, carbs, fat].allSatisfy({ (0...100).contains($0) }),
              protein + carbs + fat <= 105,
              calories > 0 || protein + carbs + fat < 1 else {
            food = nil
            return
        }
        let serving = (try? c.decode(FlexibleNumber.self, forKey: .serving))?.value
        food = Food(id: "off-\(code)", name: name, brand: brand?.isEmpty == false ? brand : nil,
                    per100g: Nutrients(calories: calories, protein: protein, carbs: carbs, fat: fat),
                    servingGrams: serving.flatMap { (1...1000).contains($0) ? $0 : nil })
    }
}

private extension String {
    /// « danone » devient « Danone » ; une marque déjà mise en forme ne change pas.
    var capitalizedIfLowercase: String { self == lowercased() ? capitalized : self }
}
