import Foundation

struct ExerciseSuggestion: Identifiable {
    let id = UUID()
    let name: String
    let emoji: String
    let description: String
    let defaultSets: Int
    let defaultReps: Int
    let defaultRest: Int
    let category: String
    let tag: String
}

struct ExerciseAdvice {
    static func getExercisesForProfile(_ profile: UserProfile) -> [ExerciseSuggestion] {
        switch profile.goal {
        case "weight_loss": return weightLossExercises
        case "muscle_gain": return muscleGainExercises
        case "cardio": return cardioExercises
        default: return generalExercises
        }
    }

    static let generalExercises: [ExerciseSuggestion] = [
        ExerciseSuggestion(name: "Pompes", emoji: "💪", description: "Renforcement pectoraux et triceps", defaultSets: 3, defaultReps: 12, defaultRest: 60, category: "strength", tag: "haut"),
        ExerciseSuggestion(name: "Squats", emoji: "🦵", description: "Musculation des jambes", defaultSets: 3, defaultReps: 15, defaultRest: 60, category: "strength", tag: "bas"),
        ExerciseSuggestion(name: "Gainage", emoji: "🏋️", description: "Renforcement du core", defaultSets: 3, defaultReps: 30, defaultRest: 45, category: "strength", tag: "core"),
    ]

    static let weightLossExercises: [ExerciseSuggestion] = [
        ExerciseSuggestion(name: "Burpees", emoji: "🔥", description: "Exercice cardio explosif", defaultSets: 4, defaultReps: 12, defaultRest: 30, category: "cardio", tag: "cardio"),
        ExerciseSuggestion(name: "Jump Squats", emoji: "🦘", description: "Squats sautés", defaultSets: 4, defaultReps: 10, defaultRest: 30, category: "cardio", tag: "bas"),
        ExerciseSuggestion(name: "Mountain Climbers", emoji: "⛰️", description: "Grimpeurs", defaultSets: 3, defaultReps: 30, defaultRest: 20, category: "cardio", tag: "cardio"),
    ]

    static let muscleGainExercises: [ExerciseSuggestion] = [
        ExerciseSuggestion(name: "Développé couché", emoji: "🏋️", description: "Pectoraux", defaultSets: 5, defaultReps: 8, defaultRest: 90, category: "strength", tag: "haut"),
        ExerciseSuggestion(name: "Soulevé de terre", emoji: "💪", description: "Dos et jambes", defaultSets: 4, defaultReps: 6, defaultRest: 120, category: "strength", tag: "bas"),
        ExerciseSuggestion(name: "Tractions", emoji: "⬆️", description: "Dos et biceps", defaultSets: 4, defaultReps: 8, defaultRest: 90, category: "strength", tag: "haut"),
    ]

    static let cardioExercises: [ExerciseSuggestion] = [
        ExerciseSuggestion(name: "Corde à sauter", emoji: "🎯", description: "Cardio intense", defaultSets: 5, defaultReps: 60, defaultRest: 30, category: "cardio", tag: "cardio"),
        ExerciseSuggestion(name: "Sprints", emoji: "🏃", description: "Intervalles", defaultSets: 8, defaultReps: 1, defaultRest: 60, category: "cardio", tag: "cardio"),
    ]
}
