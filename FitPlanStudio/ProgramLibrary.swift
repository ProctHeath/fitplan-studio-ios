import Foundation

struct ExerciseSuggestion: Identifiable {
    let name: String
    let detail: String
    let sets: Int
    let reps: Int
    var unit: Exercise.Unit = .reps
    let rest: Int
    var needsEquipment = false

    var id: String { name }

    var exercise: Exercise {
        Exercise(name: name, sets: sets, reps: reps, unit: unit, restSeconds: rest)
    }
}

/// Programmes intégrés et conseils selon le profil.
enum ProgramLibrary {
    /// Identifiant du programme personnel unique des anciennes versions.
    static let oldCustomID = "prog_custom"

    static let all = [beginner, weightLoss, muscleGain, cardio, fullBody]

    /// Programmes qui demandent des poids ou une barre.
    private static let needsEquipment: Set<String> = [muscleGain.id, fullBody.id]

    static func requiresEquipment(_ program: WorkoutProgram) -> Bool {
        needsEquipment.contains(program.id)
    }

    /// Programme conseillé selon le niveau, l'objectif et le matériel.
    static func recommended(for profile: UserProfile) -> WorkoutProgram {
        if profile.level == .beginner { return beginner }
        let ranking: [WorkoutProgram]
        switch profile.goal {
        case .weightLoss: ranking = [weightLoss]
        case .muscleGain: ranking = [muscleGain, beginner]
        case .cardio: ranking = [cardio]
        case .general: ranking = [fullBody, beginner]
        }
        return ranking.first { profile.hasEquipment || !requiresEquipment($0) } ?? beginner
    }

    static func suggestions(for profile: UserProfile) -> [ExerciseSuggestion] {
        let list: [ExerciseSuggestion]
        switch profile.goal {
        case .weightLoss:
            list = [
                .init(name: "Burpees", detail: "Cardio explosif, tout le corps", sets: 4, reps: 12, rest: 30),
                .init(name: "Squats sautés", detail: "Jambes et cardio", sets: 4, reps: 10, rest: 30),
                .init(name: "Mountain climbers", detail: "Abdos et cardio", sets: 3, reps: 30, rest: 20),
            ]
        case .muscleGain:
            list = [
                .init(name: "Développé couché", detail: "Pectoraux et triceps", sets: 5, reps: 8, rest: 90, needsEquipment: true),
                .init(name: "Soulevé de terre", detail: "Dos et jambes", sets: 4, reps: 6, rest: 120, needsEquipment: true),
                .init(name: "Tractions", detail: "Dos et biceps", sets: 4, reps: 8, rest: 90, needsEquipment: true),
                .init(name: "Pompes déclinées", detail: "Haut des pectoraux", sets: 4, reps: 12, rest: 75),
                .init(name: "Squats bulgares", detail: "Cuisses et fessiers", sets: 4, reps: 10, rest: 75),
            ]
        case .cardio:
            list = [
                .init(name: "Corde à sauter", detail: "Endurance et coordination", sets: 5, reps: 60, unit: .seconds, rest: 30),
                .init(name: "Sprints", detail: "Intervalles à fond", sets: 8, reps: 30, unit: .seconds, rest: 60),
                .init(name: "Montées de genoux", detail: "Cardio sur place", sets: 4, reps: 45, unit: .seconds, rest: 30),
            ]
        case .general:
            list = [
                .init(name: "Pompes", detail: "Pectoraux et triceps", sets: 3, reps: 12, rest: 60),
                .init(name: "Squats", detail: "Cuisses et fessiers", sets: 3, reps: 15, rest: 60),
                .init(name: "Gainage", detail: "Sangle abdominale", sets: 3, reps: 30, unit: .seconds, rest: 45),
            ]
        }
        return list.filter { profile.hasEquipment || !$0.needsEquipment }
    }

    private static let beginner = WorkoutProgram(
        id: "prog_beginner", name: "Programme Débutant",
        description: "Les mouvements de base, sans matériel, pour bien démarrer.",
        category: .beginner, difficulty: "Facile",
        exercises: [
            Exercise(id: "e1", name: "Pompes", sets: 3, reps: 10, restSeconds: 60, notes: "Garde le dos droit"),
            Exercise(id: "e2", name: "Squats", sets: 3, reps: 15, restSeconds: 60),
            Exercise(id: "e3", name: "Planche", sets: 3, reps: 30, unit: .seconds, restSeconds: 45),
            Exercise(id: "e4", name: "Fentes alternées", sets: 3, reps: 12, restSeconds: 60),
            Exercise(id: "e5", name: "Mountain climbers", sets: 3, reps: 20, restSeconds: 45),
            Exercise(id: "e6", name: "Jumping jacks", sets: 3, reps: 30, restSeconds: 30),
        ],
        durationMinutes: 30
    )

    private static let weightLoss = WorkoutProgram(
        id: "prog_weight_loss", name: "Perte de Poids",
        description: "Un circuit intense, sans matériel, pour dépenser un maximum.",
        category: .weightLoss, difficulty: "Moyen",
        exercises: [
            Exercise(id: "wl1", name: "Burpees", sets: 4, reps: 15, restSeconds: 30),
            Exercise(id: "wl2", name: "Sprint sur place", sets: 4, reps: 30, unit: .seconds, restSeconds: 20, notes: "Effort maximum"),
            Exercise(id: "wl3", name: "Squats sautés", sets: 4, reps: 12, restSeconds: 30),
            Exercise(id: "wl5", name: "Crunchs vélo", sets: 3, reps: 20, restSeconds: 30),
            Exercise(id: "wl6", name: "Pompes explosives", sets: 3, reps: 12, restSeconds: 45),
            Exercise(id: "wl7", name: "Planche dynamique", sets: 3, reps: 15, restSeconds: 30),
            Exercise(id: "wl8", name: "Corde à sauter", sets: 4, reps: 60, unit: .seconds, restSeconds: 20),
        ],
        durationMinutes: 45
    )

    private static let muscleGain = WorkoutProgram(
        id: "prog_muscle", name: "Prise de Masse",
        description: "Des charges lourdes pour développer la masse musculaire.",
        category: .muscleGain, difficulty: "Difficile",
        exercises: [
            Exercise(id: "mg1", name: "Développé couché", sets: 5, reps: 8, restSeconds: 90),
            Exercise(id: "mg2", name: "Squats avec barre", sets: 5, reps: 6, restSeconds: 120),
            Exercise(id: "mg3", name: "Soulevé de terre", sets: 4, reps: 6, restSeconds: 120, notes: "La technique avant tout"),
            Exercise(id: "mg4", name: "Tractions", sets: 4, reps: 8, restSeconds: 90),
            Exercise(id: "mg5", name: "Développé militaire", sets: 4, reps: 10, restSeconds: 90),
            Exercise(id: "mg6", name: "Curl biceps", sets: 3, reps: 12, restSeconds: 60),
            Exercise(id: "mg7", name: "Extension triceps", sets: 3, reps: 12, restSeconds: 60),
            Exercise(id: "mg8", name: "Rowing barre", sets: 4, reps: 8, restSeconds: 90),
        ],
        durationMinutes: 60
    )

    private static let cardio = WorkoutProgram(
        id: "prog_cardio", name: "Cardio Intensif",
        description: "Pour améliorer ton souffle et ton endurance.",
        category: .cardio, difficulty: "Moyen",
        exercises: [
            Exercise(id: "c1", name: "Jogging d'échauffement", sets: 1, reps: 5, unit: .minutes, restSeconds: 0, notes: "Allure modérée"),
            Exercise(id: "c2", name: "Sprints", sets: 8, reps: 30, unit: .seconds, restSeconds: 60),
            Exercise(id: "c3", name: "Corde à sauter", sets: 5, reps: 60, unit: .seconds, restSeconds: 30),
            Exercise(id: "c6", name: "Montée d'escaliers", sets: 4, reps: 3, unit: .minutes, restSeconds: 45),
            Exercise(id: "c7", name: "Retour au calme", sets: 1, reps: 5, unit: .minutes, restSeconds: 0, notes: "Étirements doux"),
        ],
        durationMinutes: 50
    )

    private static let fullBody = WorkoutProgram(
        id: "prog_fullbody", name: "Full Body",
        description: "Tout le corps en une seule séance, avec des poids.",
        category: .fullBody, difficulty: "Moyen",
        exercises: [
            Exercise(id: "fb1", name: "Échauffement dynamique", sets: 1, reps: 10, unit: .minutes, restSeconds: 0),
            Exercise(id: "fb2", name: "Soulevé de terre roumain", sets: 4, reps: 10, restSeconds: 75),
            Exercise(id: "fb3", name: "Pompes diamant", sets: 3, reps: 12, restSeconds: 60),
            Exercise(id: "fb4", name: "Goblet squat", sets: 4, reps: 12, restSeconds: 60),
            Exercise(id: "fb6", name: "Hip thrust", sets: 4, reps: 15, restSeconds: 60),
            Exercise(id: "fb8", name: "Gainage latéral", sets: 3, reps: 30, unit: .seconds, restSeconds: 45, notes: "De chaque côté"),
            Exercise(id: "fb9", name: "Étirements", sets: 1, reps: 10, unit: .minutes, restSeconds: 0),
        ],
        durationMinutes: 55
    )

    static func custom(named name: String, style: ProgramStyle) -> WorkoutProgram {
        WorkoutProgram(
            id: UUID().uuidString, name: name,
            description: "Ta séance, avec tes exercices.",
            category: .custom, difficulty: "Libre",
            exercises: [], durationMinutes: 0, isCustom: true, customStyle: style
        )
    }
}
