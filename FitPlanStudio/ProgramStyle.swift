import SwiftUI

/// Couleurs proposées. Les noms sont enregistrés, et identiques dans la version Android.
enum ProgramTint: String, Codable, CaseIterable, Sendable {
    case teal, blue, indigo, purple, pink, red, orange, green, brown, gray

    var color: Color {
        switch self {
        case .teal: return Color(red: 0, green: 0.58, blue: 0.66)
        case .blue: return .blue
        case .indigo: return .indigo
        case .purple: return .purple
        case .pink: return .pink
        case .red: return Color(red: 0.78, green: 0.16, blue: 0.16)
        case .orange: return .orange
        case .green: return .green
        case .brown: return .brown
        case .gray: return .gray
        }
    }

    var label: String {
        switch self {
        case .teal: return "Turquoise"
        case .blue: return "Bleu"
        case .indigo: return "Indigo"
        case .purple: return "Violet"
        case .pink: return "Rose"
        case .red: return "Rouge"
        case .orange: return "Orange"
        case .green: return "Vert"
        case .brown: return "Marron"
        case .gray: return "Gris"
        }
    }
}

/// Icônes proposées. Les noms sont enregistrés, et identiques dans la version Android.
enum ProgramIcon: String, Codable, CaseIterable, Sendable {
    case sliders, dumbbell, strength, core, yoga
    case run, walk, bike, swim, stairs
    case boxing, flame, bolt, heart, star
    case trophy, mountain, timer, up, down

    var symbol: String {
        switch self {
        case .sliders: return "slider.horizontal.3"
        case .dumbbell: return "dumbbell.fill"
        case .strength: return "figure.strengthtraining.functional"
        case .core: return "figure.core.training"
        case .yoga: return "figure.yoga"
        case .run: return "figure.run"
        case .walk: return "figure.walk"
        case .bike: return "figure.outdoor.cycle"
        case .swim: return "figure.pool.swim"
        case .stairs: return "figure.stairs"
        case .boxing: return "figure.boxing"
        case .flame: return "flame.fill"
        case .bolt: return "bolt.fill"
        case .heart: return "heart.fill"
        case .star: return "star.fill"
        case .trophy: return "trophy.fill"
        case .mountain: return "mountain.2.fill"
        case .timer: return "stopwatch.fill"
        case .up: return "arrow.up"
        case .down: return "arrow.down"
        }
    }

    var label: String {
        switch self {
        case .sliders: return "Réglages"
        case .dumbbell: return "Haltère"
        case .strength: return "Renforcement"
        case .core: return "Abdos"
        case .yoga: return "Yoga"
        case .run: return "Course"
        case .walk: return "Marche"
        case .bike: return "Vélo"
        case .swim: return "Natation"
        case .stairs: return "Escaliers"
        case .boxing: return "Boxe"
        case .flame: return "Flamme"
        case .bolt: return "Éclair"
        case .heart: return "Cœur"
        case .star: return "Étoile"
        case .trophy: return "Trophée"
        case .mountain: return "Montagne"
        case .timer: return "Chrono"
        case .up: return "Flèche vers le haut"
        case .down: return "Flèche vers le bas"
        }
    }
}

struct ProgramStyle: Codable, Hashable, Sendable {
    var icon = ProgramIcon.sliders
    var tint = ProgramTint.teal

    var symbol: String { icon.symbol }
    var color: Color { tint.color }
}

extension ProgramStyle {
    /// Un choix inconnu reprend l'apparence par défaut au lieu de rendre la sauvegarde illisible.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        icon = (try? c.decode(ProgramIcon.self, forKey: .icon)) ?? .sliders
        tint = (try? c.decode(ProgramTint.self, forKey: .tint)) ?? .teal
    }
}

extension WorkoutStage {
    func tint(_ style: ProgramStyle) -> Color {
        switch kind {
        // Le repos doit toujours se distinguer de l'effort.
        case .rest: return style.tint == .orange ? .blue : .orange
        case .done: return .green
        case .intro, .ready, .work: return style.color
        }
    }
}
