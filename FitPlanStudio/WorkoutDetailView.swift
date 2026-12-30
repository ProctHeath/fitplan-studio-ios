import SwiftUI

struct WorkoutDetailView: View {
    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let programId: String

    @State private var expandedId: String?
    @State private var showAddExercise = false
    @State private var showFinish = false
    @State private var editedExercise: Exercise?
    @State private var showEdit = false
    @State private var isReordering = false
    @State private var toDelete: WorkoutProgram?

    var body: some View {
        if let program = store.program(programId) {
            content(program)
        }
    }

    private var isActive: Bool { store.workout?.programId == programId }

    private func content(_ program: WorkoutProgram) -> some View {
        List {
            Section {
                header(program)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            ForEach(program.exercises) { exercise in
                exerciseSection(exercise, in: program)
            }

            if program.isCustom {
                Section {
                    Button("Créer un exercice", systemImage: "plus.circle.fill") { showAddExercise = true }
                    if program.exercises.count > 1 {
                        Button("Changer l'ordre", systemImage: "arrow.up.arrow.down.circle.fill") { isReordering = true }
                    }
                } footer: {
                    if !program.exercises.isEmpty {
                        Text("Touche un exercice pour le modifier, balaye-le vers la gauche pour le retirer.")
                    }
                }
                if let profile = store.profile {
                    suggestions(for: profile, existing: Set(program.exercises.map(\.name)))
                }
            }
        }
        .listSectionSpacing(.compact)
        .navigationTitle(program.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .toolbar { toolbar(program) }
        .safeAreaBar(edge: .bottom) {
            if !program.exercises.isEmpty {
                Button { Router.shared.play(programId) } label: {
                    Label(isActive || program.completedSets > 0 ? "Reprendre la séance" : "Commencer la séance", systemImage: "play.fill")
                        .font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent).controlSize(.extraLarge).tint(program.style.color)
                .padding(.horizontal, 20).padding(.bottom, 8)
            }
        }
        .animation(.smooth, value: expandedId)
        .sheet(isPresented: $showAddExercise) { ExerciseEditor(programId: programId, template: store.exerciseTemplate(for: programId)) }
        .sheet(isPresented: $isReordering) { ReorderExercisesView(programId: programId) }
        .sheet(item: $editedExercise) { ExerciseEditor(programId: programId, exercise: $0) }
        .sheet(isPresented: $showFinish) {
            FinishWorkoutView(program: program, minutes: store.suggestedMinutes(for: program)) { Router.shared.showSummary() }
        }
        .sheet(isPresented: $showEdit) {
            ProgramEditor(program: program) { store.editProgram(programId, name: $0, style: $1) }
        }
        .deleteProgramAlert($toDelete) { id in
            dismiss()
            store.deleteProgram(id)
        }
    }

    @ToolbarContentBuilder
    private func toolbar(_ program: WorkoutProgram) -> some ToolbarContent {
        if program.completedSets > 0 || isActive {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Terminer") {
                    if program.completedSets > 0 { showFinish = true } else { store.discardWorkout(programId) }
                }
            }
        } else if program.isCustom {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Options", systemImage: "ellipsis") {
                    Button("Modifier", systemImage: "pencil") { showEdit = true }
                    Button("Supprimer", systemImage: "trash", role: .destructive) { toDelete = program }
                }
            }
        }
    }

    private func exerciseSection(_ exercise: Exercise, in program: WorkoutProgram) -> some View {
        let isOpen = exercise.id == expandedId
        let color = program.style.color
        return Section {
            Button { expandedId = isOpen ? nil : exercise.id } label: {
                ExerciseHeader(exercise: exercise, color: color, isOpen: isOpen)
            }
            .swipeActions {
                if program.isCustom {
                    Button("Retirer", systemImage: "trash", role: .destructive) {
                        store.removeExercise(exercise.id, from: programId)
                    }
                }
            }
            if isOpen {
                ForEach(0..<exercise.sets, id: \.self) { index in
                    SetRow(exercise: exercise, index: index, color: color, isNext: false)
                }
                if program.isCustom {
                    Button("Modifier l'exercice", systemImage: "pencil") { editedExercise = exercise }
                        .foregroundStyle(color)
                }
            }
        }
        .tint(.primary)
    }

    private func header(_ program: WorkoutProgram) -> some View {
        VStack(spacing: 14) {
            IconTile(symbol: program.style.symbol, color: program.style.color, size: 76)
            Text(program.description)
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if !program.exercises.isEmpty {
                HStack(alignment: .top) {
                    fact("Durée", Format.duration(program.plannedMinutes))
                    fact("Dépense", "\(program.plannedCalories(weight: store.weight)) kcal")
                    fact("Séries", program.completedSets > 0 ? "\(program.completedSets) / \(program.totalSets)" : "\(program.totalSets)")
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(.title3, design: .rounded, weight: .semibold)).contentTransition(.numericText())
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func suggestions(for profile: UserProfile, existing: Set<String>) -> some View {
        let list = ProgramLibrary.suggestions(for: profile).filter { !existing.contains($0.name) }
        if !list.isEmpty {
            Section("Idées selon ton objectif") {
                ForEach(list) { suggestion in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(suggestion.name)
                            Text("\(suggestion.detail) · \(suggestion.exercise.summary)")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Ajouter \(suggestion.name)", systemImage: "plus.circle.fill") {
                            withAnimation { store.addExercise(suggestion.exercise, to: programId) }
                        }
                        .labelStyle(.iconOnly).font(.title2).buttonStyle(.borderless)
                    }
                }
            }
        }
    }
}
