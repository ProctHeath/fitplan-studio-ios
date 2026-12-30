import CoreGraphics
import Foundation
import ImageIO
import Vision

/// Reconnaît les aliments d'une photo avec le modèle intégré à iOS :
/// gratuit, sans internet, et la photo ne quitte pas l'iPhone.
/// Il dit ce qu'il voit, pas combien il y en a. À essayer sur un vrai iPhone :
/// dans le simulateur, le modèle échoue.
enum FoodRecognizer {
    struct Guess {
        let entry: PhotoFoods.Entry
        let confidence: Float
    }

    enum Failure: Error { case unreadableImage }

    /// En dessous, les propositions sont plus souvent fausses que justes.
    static let minimumConfidence: Float = 0.1
    /// Un coin de l'assiette trompe plus facilement le modèle que la photo entière.
    static let minimumPartConfidence: Float = 0.3

    static func recognize(_ image: CGImage) async throws -> [Guess] {
        var scores: [String: Float] = [:]
        for (index, region) in regions.enumerated() {
            try Task.checkCancellation()
            var request = ClassifyImageRequest()
            request.regionOfInterest = region
            let minimum = index == 0 ? minimumConfidence : minimumPartConfidence
            for result in try await request.perform(on: image)
            where result.confidence >= minimum && PhotoFoods.byLabel[result.identifier] != nil {
                scores[result.identifier] = max(scores[result.identifier] ?? 0, result.confidence)
            }
        }
        return guesses(from: scores)
    }

    /// Le modèle décrit une image d'un seul tenant : regarder aussi chaque coin
    /// fait ressortir les différents aliments d'une assiette.
    private static let regions: [NormalizedRect] = [
        NormalizedRect(x: 0, y: 0, width: 1, height: 1),
        NormalizedRect(x: 0, y: 0, width: 0.6, height: 0.6),
        NormalizedRect(x: 0.4, y: 0, width: 0.6, height: 0.6),
        NormalizedRect(x: 0, y: 0.4, width: 0.6, height: 0.6),
        NormalizedRect(x: 0.4, y: 0.4, width: 0.6, height: 0.6),
    ]

    /// Garde le plus précis : « saumon » remplace « poisson ».
    static func guesses(from scores: [String: Float], limit: Int = 8) -> [Guess] {
        let found = scores.filter { $0.value >= minimumConfidence }
            .compactMap { label, score in PhotoFoods.byLabel[label].map { Guess(entry: $0, confidence: score) } }
        let covered = Set(found.flatMap(\.entry.families))
        var names = Set<String>()
        return found.filter { !covered.contains($0.entry.label) }
            .sorted { ($1.confidence, $0.entry.label) < ($0.confidence, $1.entry.label) }
            .filter { names.insert($0.entry.name).inserted }
            .prefix(limit).map { $0 }
    }

    /// Réduit la photo dès la lecture : l'original de 12 à 48 Mpx n'est jamais déplié en mémoire.
    static func image(from data: Data, maxSide: Int = 1280) throws -> CGImage {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                       kCGImageSourceCreateThumbnailWithTransform: true,
                       kCGImageSourceThumbnailMaxPixelSize: maxSide] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { throw Failure.unreadableImage }
        return image
    }
}
