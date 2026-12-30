import SwiftUI

/// Le détail d'une séance enregistrée : chaque série, comparée à ce qui était prévu.
struct SessionDetailView: View {
    let session: WorkoutSession

    var body: some View {
        List {
            Section {
                LabeledContent("Date") { Text(session.date, format: .dateTime.weekday(.wide).day().month(.wide).hour().minute()) }
                LabeledContent("Durée", value: Format.duration(session.durationMinutes))
                LabeledContent("Dépense", value: "\(session.caloriesBurned) kcal")
            }
            if let exercises = session.exercises {
                ForEach(exercises) { exercise in
                    Section {
                        ForEach(Array(exercise.sets.enumerated()), id: \.offset) { index, log in
                            SetResultRow(index: index, log: log, exercise: exercise)
                        }
                        if exercise.sets.isEmpty { Text("Pas fait").foregroundStyle(.secondary) }
                    } header: {
                        Text(exercise.name)
                    } footer: {
                        if !exercise.sets.isEmpty, exercise.sets.count < exercise.plannedSets {
                            Text("\(exercise.sets.count) séries sur \(exercise.plannedSets)")
                        }
                    }
                }
            } else {
                Text("Le détail des séries n'était pas encore enregistré pour cette séance.").foregroundStyle(.secondary)
            }
        }
        .navigationTitle(session.programName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SetResultRow: View {
    let index: Int
    let log: SetLog
    let exercise: ExerciseLog

    var body: some View {
        let isReached = log.reps >= exercise.target
        HStack(spacing: 14) {
            Image(systemName: isReached ? "checkmark.circle.fill" : "arrow.down.circle.fill")
                .font(.title3).foregroundStyle(isReached ? .green : .orange)
                .accessibilityLabel(isReached ? "Objectif atteint" : "Sous l'objectif")
            Text("Série \(index + 1)")
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                Text(log.label(exercise.unit)).fontWeight(.semibold).monospacedDigit()
                if log.reps != exercise.target {
                    Text("prévu : \(exercise.unit.label(exercise.target))").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
