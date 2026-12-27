import Foundation

enum DemoData {
    static var programs: [WorkoutProgram] {
        [_beginner, _weightLoss, _muscleGain, _cardio, _fullBody, _custom]
    }

    static func getProgramsForProfile(_ profile: UserProfile) -> [WorkoutProgram] {
        let all = programs
        switch profile.goal {
        case "weight_loss":
            return [all.first { $0.id == "prog_weight_loss" }, all.first { $0.id == "prog_cardio" }, all.first { $0.id == "prog_fullbody" }, all.first { $0.id == "prog_beginner" }, all.first { $0.id == "prog_muscle" }, all.first { $0.id == "prog_custom" }].compactMap { $0 }
        case "muscle_gain":
            return [all.first { $0.id == "prog_muscle" }, all.first { $0.id == "prog_fullbody" }, all.first { $0.id == "prog_beginner" }, all.first { $0.id == "prog_weight_loss" }, all.first { $0.id == "prog_cardio" }, all.first { $0.id == "prog_custom" }].compactMap { $0 }
        case "cardio":
            return [all.first { $0.id == "prog_cardio" }, all.first { $0.id == "prog_weight_loss" }, all.first { $0.id == "prog_fullbody" }, all.first { $0.id == "prog_beginner" }, all.first { $0.id == "prog_muscle" }, all.first { $0.id == "prog_custom" }].compactMap { $0 }
        default:
            return all
        }
    }

    static func getTodayMeals() -> [Meal] {
        let today = Date()
        return [
            Meal(id: "meal_breakfast_demo", type: .breakfast, date: today, items: [
                FoodItem(id: "f1", name: "Flocons d'avoine", calories: 300, protein: 10, carbs: 54, fat: 6, grams: 80),
                FoodItem(id: "f2", name: "Banane", calories: 90, protein: 1, carbs: 23, fat: 0.3, grams: 120),
                FoodItem(id: "f3", name: "Lait d'amande", calories: 60, protein: 1, carbs: 8, fat: 2.5, grams: 200),
            ]),
            Meal(id: "meal_lunch_demo", type: .lunch, date: today, items: [
                FoodItem(id: "f4", name: "Blanc de poulet grillé", calories: 165, protein: 31, carbs: 0, fat: 3.6, grams: 150),
                FoodItem(id: "f5", name: "Riz complet", calories: 220, protein: 5, carbs: 45, fat: 2, grams: 150),
                FoodItem(id: "f6", name: "Salade verte", calories: 20, protein: 1.5, carbs: 3, fat: 0.2, grams: 100),
            ]),
            Meal(id: "meal_snack_demo", type: .snack, date: today, items: [
                FoodItem(id: "f7", name: "Yaourt grec", calories: 130, protein: 17, carbs: 7, fat: 4, grams: 170),
                FoodItem(id: "f8", name: "Amandes", calories: 160, protein: 6, carbs: 6, fat: 14, grams: 28),
            ]),
        ]
    }

    static func getDemoSessions() -> [WorkoutSession] {
        let now = Date()
        return [
            WorkoutSession(id: "s1", date: now.addingTimeInterval(-86400 * 6), programId: "prog_beginner", programName: "Programme Débutant", completedExercises: 6, totalExercises: 6, caloriesBurned: 210, durationMinutes: 32),
            WorkoutSession(id: "s2", date: now.addingTimeInterval(-86400 * 5), programId: "prog_cardio", programName: "Cardio Intensif", completedExercises: 7, totalExercises: 7, caloriesBurned: 480, durationMinutes: 52),
            WorkoutSession(id: "s3", date: now.addingTimeInterval(-86400 * 4), programId: "prog_muscle", programName: "Prise de Masse", completedExercises: 8, totalExercises: 8, caloriesBurned: 390, durationMinutes: 62),
            WorkoutSession(id: "s4", date: now.addingTimeInterval(-86400 * 2), programId: "prog_fullbody", programName: "Full Body", completedExercises: 9, totalExercises: 9, caloriesBurned: 430, durationMinutes: 57),
            WorkoutSession(id: "s5", date: now.addingTimeInterval(-86400 * 1), programId: "prog_weight_loss", programName: "Perte de Poids", completedExercises: 8, totalExercises: 8, caloriesBurned: 460, durationMinutes: 47),
        ]
    }

    static func getDemoStats() -> [DailyStats] {
        let now = Date()
        return (0..<30).map { i in
            let date = now.addingTimeInterval(-86400 * Double(i))
            let hasWorkout = i % 2 != 0 || i % 7 == 0
            return DailyStats(
                date: date,
                caloriesConsumed: 1800 + Double(i * 37 % 400),
                caloriesBurned: hasWorkout ? 350 + Double(i * 23 % 200) : 0,
                workoutCount: hasWorkout ? 1 : 0,
                streakDay: i < 5 ? 5 - i : 0
            )
        }
    }

    static let _beginner = WorkoutProgram(
        id: "prog_beginner", name: "Programme Débutant",
        description: "Parfait pour commencer votre parcours fitness avec des mouvements fondamentaux.",
        category: .beginner, difficulty: "Facile",
        exercises: [
            Exercise(id: "e1", name: "Pompes", sets: 3, reps: 10, restSeconds: 60, notes: "Gardez le dos droit", category: "strength"),
            Exercise(id: "e2", name: "Squats poids du corps", sets: 3, reps: 15, restSeconds: 60, category: "strength"),
            Exercise(id: "e3", name: "Planche", sets: 3, reps: 30, restSeconds: 45, notes: "30 secondes par série", category: "strength"),
            Exercise(id: "e4", name: "Fentes alternées", sets: 3, reps: 12, restSeconds: 60, category: "strength"),
            Exercise(id: "e5", name: "Mountain Climbers", sets: 3, reps: 20, restSeconds: 45, category: "cardio"),
            Exercise(id: "e6", name: "Jumping Jacks", sets: 3, reps: 30, restSeconds: 30, category: "cardio"),
        ],
        estimatedCalories: 200, durationMinutes: 30
    )

    static let _weightLoss = WorkoutProgram(
        id: "prog_weight_loss", name: "Perte de Poids",
        description: "Circuit HIIT intensif pour brûler un maximum de calories.",
        category: .weightLoss, difficulty: "Moyen",
        exercises: [
            Exercise(id: "wl1", name: "Burpees", sets: 4, reps: 15, restSeconds: 30, category: "cardio"),
            Exercise(id: "wl2", name: "Sprint sur place", sets: 4, reps: 30, restSeconds: 20, notes: "30 secondes d'effort maximum", category: "cardio"),
            Exercise(id: "wl3", name: "Jump Squats", sets: 4, reps: 12, restSeconds: 30, category: "strength"),
            Exercise(id: "wl5", name: "Crunches vélo", sets: 3, reps: 20, restSeconds: 30, category: "strength"),
            Exercise(id: "wl6", name: "Pompes explosives", sets: 3, reps: 12, restSeconds: 45, category: "strength"),
            Exercise(id: "wl7", name: "Planche dynamique", sets: 3, reps: 15, restSeconds: 30, category: "strength"),
            Exercise(id: "wl8", name: "Corde à sauter", sets: 4, reps: 60, restSeconds: 20, notes: "60 secondes de sauts", category: "cardio"),
        ],
        estimatedCalories: 450, durationMinutes: 45
    )

    static let _muscleGain = WorkoutProgram(
        id: "prog_muscle", name: "Prise de Masse",
        description: "Entraînement hypertrophie pour développer la masse musculaire.",
        category: .muscleGain, difficulty: "Difficile",
        exercises: [
            Exercise(id: "mg1", name: "Développé couché", sets: 5, reps: 8, restSeconds: 90, category: "strength"),
            Exercise(id: "mg2", name: "Squats avec barre", sets: 5, reps: 6, restSeconds: 120, category: "strength"),
            Exercise(id: "mg3", name: "Soulevé de terre", sets: 4, reps: 6, restSeconds: 120, notes: "Technique avant tout", category: "strength"),
            Exercise(id: "mg4", name: "Tractions", sets: 4, reps: 8, restSeconds: 90, category: "strength"),
            Exercise(id: "mg5", name: "Développé militaire", sets: 4, reps: 10, restSeconds: 90, category: "strength"),
            Exercise(id: "mg6", name: "Curl biceps", sets: 3, reps: 12, restSeconds: 60, category: "strength"),
            Exercise(id: "mg7", name: "Extension triceps", sets: 3, reps: 12, restSeconds: 60, category: "strength"),
            Exercise(id: "mg8", name: "Rowing barre", sets: 4, reps: 8, restSeconds: 90, category: "strength"),
        ],
        estimatedCalories: 380, durationMinutes: 60
    )

    static let _cardio = WorkoutProgram(
        id: "prog_cardio", name: "Cardio Intensif",
        description: "Entraînement cardio pour améliorer l'endurance et la condition physique.",
        category: .cardio, difficulty: "Moyen",
        exercises: [
            Exercise(id: "c1", name: "Échauffement jogging", sets: 1, reps: 5, restSeconds: 0, notes: "5 minutes à allure modérée", category: "cardio"),
            Exercise(id: "c2", name: "Intervalles sprint", sets: 8, reps: 1, restSeconds: 60, notes: "30 sec sprint + 60 sec récup", category: "cardio"),
            Exercise(id: "c3", name: "Jump Rope", sets: 5, reps: 60, restSeconds: 30, category: "cardio"),
            Exercise(id: "c6", name: "Stair climbing", sets: 4, reps: 3, restSeconds: 45, notes: "3 minutes par série", category: "cardio"),
            Exercise(id: "c7", name: "Retour au calme", sets: 1, reps: 5, restSeconds: 0, notes: "5 minutes d'étirements", category: "flexibility"),
        ],
        estimatedCalories: 500, durationMinutes: 50
    )

    static let _fullBody = WorkoutProgram(
        id: "prog_fullbody", name: "Full Body",
        description: "Travail complet du corps en une seule séance efficace.",
        category: .fullBody, difficulty: "Moyen",
        exercises: [
            Exercise(id: "fb1", name: "Échauffement dynamique", sets: 1, reps: 10, restSeconds: 0, category: "flexibility"),
            Exercise(id: "fb2", name: "Deadlift roumain", sets: 4, reps: 10, restSeconds: 75, category: "strength"),
            Exercise(id: "fb3", name: "Pompes diamant", sets: 3, reps: 12, restSeconds: 60, category: "strength"),
            Exercise(id: "fb4", name: "Goblet Squat", sets: 4, reps: 12, restSeconds: 60, category: "strength"),
            Exercise(id: "fb6", name: "Hip Thrust", sets: 4, reps: 15, restSeconds: 60, category: "strength"),
            Exercise(id: "fb8", name: "Gainage latéral", sets: 3, reps: 30, restSeconds: 45, notes: "30 sec chaque côté", category: "strength"),
            Exercise(id: "fb9", name: "Étirements finaux", sets: 1, reps: 10, restSeconds: 0, category: "flexibility"),
        ],
        estimatedCalories: 420, durationMinutes: 55
    )

    static let _custom = WorkoutProgram(
        id: "prog_custom", name: "Programme Personnalisé",
        description: "Créez votre propre programme d'entraînement sur-mesure.",
        category: .custom, difficulty: "Variable",
        exercises: [],
        estimatedCalories: 300, durationMinutes: 45,
        isCustom: true
    )
}
