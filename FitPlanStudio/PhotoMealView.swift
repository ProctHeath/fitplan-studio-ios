import PhotosUI
import SwiftUI

/// Photo d'un repas : l'iPhone propose des aliments, l'utilisateur coche, règle les poids et valide.
struct PhotoMealView: View {
    private enum Picking: Identifiable, Hashable {
        case new, change(ObjectIdentifier)
        var id: Self { self }
    }

    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State var type: MealType
    @State private var meal = PhotoMeal()
    @State private var picking: Picking?
    @State private var galleryItem: PhotosPickerItem?
    @State private var isCameraOpen = false
    @State private var isCameraDenied = false

    var body: some View {
        NavigationStack {
            Group {
                switch meal.phase {
                case .start: start
                case .analyzing: ProgressView("Analyse de la photo…").frame(maxWidth: .infinity, maxHeight: .infinity)
                case .failed: failure
                case .review: review
                }
            }
            .navigationTitle("Photo du repas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer", systemImage: "xmark") { dismiss() }
                }
                if meal.phase == .review {
                    ToolbarItem(placement: .confirmationAction) {
                        ConfirmButton(meal: meal) {
                            store.addFoods(meal.items, to: type)
                            dismiss()
                        }
                    }
                }
            }
            .navigationDestination(item: $picking) { picker(for: $0) }
        }
        .onChange(of: galleryItem) { _, item in
            guard let item else { return }
            galleryItem = nil
            Task { await meal.analyze { try await item.loadTransferable(type: Data.self) } }
        }
        .fullScreenCover(isPresented: $isCameraOpen) {
            CameraView { photo in
                Task { await meal.analyze { photo.jpegData(compressionQuality: 0.85) } }
            }
            .ignoresSafeArea()
        }
        .alert("Appareil photo bloqué", isPresented: $isCameraDenied) {
            Button("Annuler", role: .cancel) {}
            Button("Réglages") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        } message: {
            Text("Autorise FitPlan à utiliser l'appareil photo, ou choisis une photo dans ta galerie.")
        }
    }

    // MARK: - Choix de la photo

    private var start: some View {
        ContentUnavailableView {
            Label("Prends ton repas en photo", systemImage: "camera.fill")
        } description: {
            Text("FitPlan te propose les aliments qu'il reconnaît. Tu coches les bons et tu règles les poids.\n\nLa photo reste sur ton iPhone et n'est pas gardée.")
        } actions: {
            sources
        }
    }

    private var failure: some View {
        ContentUnavailableView {
            Label("Photo illisible", systemImage: "exclamationmark.triangle")
        } description: {
            Text("Cette image ne s'ouvre pas. Essaie avec une autre photo.")
        } actions: {
            sources
        }
    }

    @ViewBuilder private var sources: some View {
        VStack(spacing: 12) {
            if CameraView.isAvailable {
                Button { openCamera() } label: {
                    Label("Prendre une photo", systemImage: "camera").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
            }
            PhotosPicker(selection: $galleryItem, matching: .images) {
                Label("Choisir dans la galerie", systemImage: "photo.on.rectangle").frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
        }
        .controlSize(.large).frame(maxWidth: 300)
    }

    private func openCamera() {
        Task {
            if await CameraView.requestAccess() { isCameraOpen = true } else { isCameraDenied = true }
        }
    }

    // MARK: - Vérification

    private var review: some View {
        List {
            if let image = meal.image {
                Section {
                    Color.clear.frame(height: 200)
                        .overlay { Image(decorative: image, scale: 1).resizable().scaledToFill() }
                        .clipped()
                        .listRowInsets(EdgeInsets())
                }
            }
            Section { PhotoMealTotal(meal: meal) }
            Section {
                ForEach(meal.lines) { line in
                    PhotoMealLine(line: line) { picking = .change(line.id) }
                        .swipeActions {
                            Button("Supprimer", systemImage: "trash", role: .destructive) { meal.remove(line) }
                        }
                }
                Button("Ajouter un aliment ou une sauce", systemImage: "plus") { picking = .new }
            } header: {
                Text(meal.lines.isEmpty ? "Aucun aliment reconnu" : "Coche ce que tu manges")
            } footer: {
                Text("Les poids sont des portions habituelles : règle-les, ou pèse ton assiette. L'huile, le beurre et les sauces ne se voient pas sur une photo, pense à les ajouter.")
            }
            Section {
                Picker("Repas", selection: $type) {
                    ForEach(MealType.allCases) { Text($0.label).tag($0) }
                }
            } footer: {
                Text("Valeurs : \(CiqualTable.source).")
            }
        }
    }

    private func picker(for picking: Picking) -> some View {
        let line = meal.lines.first { .change($0.id) == picking }
        return CiqualSearchView(title: line == nil ? "Ajouter un aliment" : "Changer l'aliment", query: line?.name ?? "") { food in
            if let line {
                line.food = food
                line.isIncluded = true
            } else {
                meal.add(food)
            }
            self.picking = nil
        }
    }
}

private struct ConfirmButton: View {
    let meal: PhotoMeal
    let action: () -> Void

    var body: some View {
        Button("Ajouter au journal", systemImage: "checkmark", action: action).disabled(meal.includedCount == 0)
    }
}

private struct PhotoMealTotal: View {
    let meal: PhotoMeal

    var body: some View {
        let total = meal.total
        HStack(alignment: .top) {
            value("Total", total.calories, "kcal", .calories)
            value("Protéines", total.protein, "g", .protein)
            value("Glucides", total.carbs, "g", .carbs)
            value("Lipides", total.fat, "g", .fat)
        }
        .padding(.vertical, 4)
    }

    private func value(_ label: String, _ value: Double, _ unit: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(color)
            Text("\(Format.whole(value)) \(unit)")
                .font(.system(.headline, design: .rounded)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct PhotoMealLine: View {
    let line: PhotoMeal.Line
    let onChange: () -> Void
    @State private var typed = ""
    @State private var isTyping = false

    private static let limits = 1.0...3000.0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: toggle) {
                HStack(spacing: 12) {
                    Image(systemName: line.isIncluded ? "checkmark.circle.fill" : "circle")
                        .font(.title2).foregroundStyle(line.isIncluded ? Color.accentColor : .secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(line.name).lineLimit(2)
                        Text(detail).font(.subheadline).foregroundStyle(line.food == nil ? Color.orange : .secondary).lineLimit(2)
                    }
                    Spacer(minLength: 8)
                    if line.isIncluded {
                        Text("\(Format.whole(line.nutrients.calories)) kcal").foregroundStyle(.secondary).monospacedDigit()
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(line.isIncluded ? .isSelected : [])

            if line.isIncluded, line.food != nil {
                HStack(spacing: 12) {
                    Slider(value: slider, in: step...max(isSmall ? 100 : 500, line.grams)) { Text("Poids, \(line.name)") }
                        .accessibilityValue("\(Format.whole(line.grams)) grammes")
                    Button {
                        typed = ""
                        isTyping = true
                    } label: {
                        Text("\(Format.whole(line.grams)) g").monospacedDigit().frame(minWidth: 62, alignment: .trailing)
                    }
                    .buttonStyle(.borderless).accessibilityHint("Touche pour saisir le poids")
                }
                Button("Changer l'aliment", systemImage: "arrow.left.arrow.right", action: onChange)
                    .font(.subheadline).buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 2)
        .alert("Poids en grammes", isPresented: $isTyping) {
            TextField(Format.whole(line.grams), text: $typed).keyboardType(.numberPad)
            Button("Annuler", role: .cancel) {}
            Button("OK") {
                if let value = Double(typed.filter(\.isNumber)), Self.limits.contains(value) { line.grams = value }
            }
        }
    }

    private var detail: String {
        guard let food = line.food else { return "Pas dans la table : touche pour choisir l'équivalent" }
        return food.name == line.name ? "\(Format.whole(food.per100g.calories)) kcal pour 100 g" : food.name
    }

    /// Une cuillère d'huile se règle au gramme, une assiette de riz de 5 g en 5 g.
    private var isSmall: Bool { line.portion <= 30 }
    private var step: Double { isSmall ? 1 : 5 }

    /// Arrondi ici, car `Slider(step:)` affiche un repère par pas.
    private var slider: Binding<Double> {
        Binding { line.grams } set: { line.grams = ($0 / step).rounded() * step }
    }

    private func toggle() {
        if line.food == nil { onChange() } else { withAnimation(.snappy) { line.isIncluded.toggle() } }
    }
}
