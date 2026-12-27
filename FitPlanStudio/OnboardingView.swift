import SwiftUI

struct OnboardingView: View {
    private enum Step: Int, CaseIterable {
        case welcome, identity, goal, habits, plan
    }

    @Environment(DataStore.self) private var store
    @State private var step = Step.welcome
    @State private var draft = ProfileDraft()

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .welcome: welcome
                case .identity: Form { IdentityFields(draft: $draft) }.navigationTitle("Toi")
                case .goal: goalForm.navigationTitle("Ton objectif")
                case .habits: Form { HabitFields(draft: $draft) }.navigationTitle("Tes habitudes")
                case .plan: planForm.navigationTitle("Ton plan")
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .keyboardDoneButton()
            .toolbar {
                if step != .welcome {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Retour", systemImage: "chevron.left") { move(-1) }
                    }
                    ToolbarItem(placement: .principal) {
                        ProgressView(value: Double(step.rawValue), total: Double(Step.allCases.count - 1))
                            .frame(width: 140)
                            .accessibilityLabel("Étape \(step.rawValue) sur \(Step.allCases.count - 1)")
                    }
                }
            }
            .safeAreaBar(edge: .bottom) {
                Button(action: next) {
                    Text(step == .welcome ? "Commencer" : step == .plan ? "C'est parti" : "Continuer")
                        .font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.extraLarge)
                .disabled(step == .identity && draft.profile == nil)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
        }
    }

    private var welcome: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(spacing: 18) {
                    Image(.logo).accessibilityHidden(true)
                    Text("Bienvenue dans\nFitPlan Studio")
                        .font(.largeTitle.bold()).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 56)
                feature("dumbbell.fill", .green, "Des programmes adaptés", "Selon ton niveau, ton objectif et ton matériel.")
                feature("fork.knife", .pink, "Une alimentation suivie", "Des milliers de produits, avec leurs vraies valeurs.")
                feature("chart.bar.fill", .orange, "Des progrès visibles", "Tes calories et tes séances, jour après jour.")
            }
            .padding(.horizontal, 32)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private func feature(_ symbol: String, _ color: Color, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 18) {
            Image(systemName: symbol).font(.title).foregroundStyle(color).frame(width: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var goalForm: some View {
        Form {
            Picker("Objectif", selection: $draft.goal) {
                ForEach(Goal.allCases) { goal in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(goal.label).font(.headline)
                        Text(goal.detail).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    .tag(goal)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
    }

    @ViewBuilder
    private var planForm: some View {
        if let profile = draft.profile {
            Form {
                PlanSection(profile: profile)
                Section("Programme conseillé") {
                    let program = ProgramLibrary.recommended(for: profile)
                    HStack(spacing: 14) {
                        IconTile(symbol: program.category.symbol, color: program.category.color)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(program.name).font(.headline)
                            Text(program.facts(weight: profile.weight)).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private func next() {
        if step == .plan {
            if let profile = draft.profile { withAnimation { store.save(profile: profile) } }
        } else {
            move(1)
        }
    }

    private func move(_ offset: Int) {
        guard let target = Step(rawValue: step.rawValue + offset) else { return }
        withAnimation(.smooth) { step = target }
    }
}
