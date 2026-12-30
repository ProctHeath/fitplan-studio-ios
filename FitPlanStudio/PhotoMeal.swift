import CoreGraphics
import Foundation
import Observation
import os

/// Repas en cours de vérification, tiré d'une photo. Rien n'est enregistré avant validation.
@MainActor @Observable
final class PhotoMeal {
    enum Phase: Equatable {
        case start, analyzing, review, failed
    }

    /// Un aliment proposé. Objet à part : régler son poids ne redessine que sa ligne et le total.
    @MainActor @Observable
    final class Line: Identifiable {
        let name: String
        /// Quantité habituelle, de départ.
        let portion: Double
        var food: Food?
        var grams: Double
        var isIncluded: Bool

        init(name: String, food: Food?, grams: Double, isIncluded: Bool) {
            self.name = name
            portion = grams
            self.food = food
            self.grams = grams
            self.isIncluded = isIncluded
        }

        var nutrients: Nutrients { food?.per100g.scaled(by: grams / 100) ?? Nutrients() }
    }

    private(set) var phase = Phase.start
    private(set) var image: CGImage?
    private(set) var lines: [Line] = []

    private var included: [Line] { lines.filter { $0.isIncluded && $0.food != nil } }
    var includedCount: Int { included.count }
    var total: Nutrients { included.reduce(Nutrients()) { $0 + $1.nutrients } }
    var items: [FoodItem] { included.compactMap { $0.food?.item(grams: $0.grams) } }

    /// `load` rend la photo, ou `nil` si elle est illisible.
    func analyze(_ load: @escaping @Sendable () async throws -> Data?) async {
        phase = .analyzing
        image = nil
        lines = []
        do {
            let photo = try await Task.detached(priority: .userInitiated) {
                guard let data = try await load() else { throw FoodRecognizer.Failure.unreadableImage }
                return try FoodRecognizer.image(from: data)
            }.value
            image = photo
            var found: [Line] = []
            for guess in await Self.recognize(photo) {
                let food = if let name = guess.entry.ciqual { await CiqualTable.shared.food(named: name) } else { Food?.none }
                found.append(Line(name: guess.entry.name, food: food, grams: guess.entry.grams, isIncluded: false))
            }
            lines = found
            phase = .review
        } catch {
            phase = .failed
        }
    }

    /// Si la reconnaissance échoue, la liste reste vide : on peut toujours ajouter les aliments à la main.
    private nonisolated static func recognize(_ image: CGImage) async -> [FoodRecognizer.Guess] {
        do {
            return try await FoodRecognizer.recognize(image)
        } catch {
            Logger(subsystem: "FitPlan", category: "photo").error("Reconnaissance impossible : \(error, privacy: .public)")
            return []
        }
    }

    func add(_ food: Food) {
        lines.append(Line(name: food.name, food: food, grams: food.servingGrams ?? 100, isIncluded: true))
    }

    func remove(_ line: Line) {
        lines.removeAll { $0 === line }
    }
}
