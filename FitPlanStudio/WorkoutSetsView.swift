import SwiftUI

/// Toutes les séries de la séance en cours, pour changer d'exercice ou corriger une série.
struct WorkoutSetsView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let program: WorkoutProgram

    var body: some View {
        let color = program.style.color
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    ForEach(program.exercises) { exercise in
                        let isCurrent = exercise.id == store.workout?.exerciseId
                        Section {
                            ForEach(0..<exercise.sets, id: \.self) { index in
                                let isDone = index < exercise.completedSets
                                Button {
                                    store.setCompletedSets(isDone ? index : index + 1, exercise: exercise.id, in: program.id)
                                } label: {
                                    SetRow(exercise: exercise, index: index, color: color,
                                           isNext: isCurrent && index == exercise.completedSets)
                                }
                            }
                            if !isCurrent, !exercise.isCompleted {
                                Button("Passer à cet exercice", systemImage: "arrow.right.circle.fill") {
                                    store.selectExercise(exercise.id)
                                    dismiss()
                                }
                                .foregroundStyle(color)
                            }
                        } header: {
                            HStack {
                                Text(exercise.name)
                                Spacer()
                                if isCurrent { Text("En cours").foregroundStyle(color) }
                            }
                        }
                        .id(exercise.id)
                    }
                    .tint(.primary)
                }
                .onAppear { proxy.scrollTo(store.workout?.exerciseId, anchor: .center) }
            }
            .animation(.smooth, value: program)
            .sensoryFeedback(.selection, trigger: program.completedSets)
            .navigationTitle("Toutes les séries")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK", systemImage: "checkmark") { dismiss() }
                }
            }
        }
    }
}

struct ExerciseHeader: View {
    let exercise: Exercise
    let color: Color
    let isOpen: Bool

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).font(isOpen ? .headline : .body)
                    .foregroundStyle(exercise.isCompleted ? .secondary : .primary)
                Text(exercise.summary).font(.subheadline).foregroundStyle(.secondary)
                if isOpen, let notes = exercise.notes {
                    Text(notes).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if exercise.isCompleted {
                Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(color)
                    .accessibilityLabel("Terminé")
            } else {
                if exercise.completedSets > 0 {
                    Text("\(exercise.completedSets) / \(exercise.sets)")
                        .font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(color)
                }
                Image(systemName: "chevron.down").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
    }
}

struct SetRow: View {
    let exercise: Exercise
    let index: Int
    let color: Color
    let isNext: Bool

    var body: some View {
        let isDone = index < exercise.completedSets
        HStack(spacing: 14) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(isDone || isNext ? color : Color.secondary)
                .contentTransition(.symbolEffect(.replace))
            Text(exercise.sets > 1 ? "Série \(index + 1)" : "Série unique")
                .fontWeight(isNext ? .semibold : .regular)
            Spacer(minLength: 0)
            Text(exercise.amountLabel).monospacedDigit().foregroundStyle(.secondary)
        }
        .foregroundStyle(isDone ? .secondary : .primary)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isDone ? .isSelected : [])
    }
}
