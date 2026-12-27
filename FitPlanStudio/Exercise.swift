import Foundation

struct Exercise: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var sets: Int
    var reps: Int
    var restSeconds: Int
    var isCompleted: Bool
    var notes: String?
    var category: String

    init(
        id: String,
        name: String,
        sets: Int,
        reps: Int,
        restSeconds: Int,
        isCompleted: Bool = false,
        notes: String? = nil,
        category: String = "strength"
    ) {
        self.id = id
        self.name = name
        self.sets = sets
        self.reps = reps
        self.restSeconds = restSeconds
        self.isCompleted = isCompleted
        self.notes = notes
        self.category = category
    }

    mutating func toggleCompleted() {
        isCompleted.toggle()
    }
}
