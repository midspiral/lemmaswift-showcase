import KitchenScaleCore
import SwiftUI

struct RecipesTabView: View {
    @Bindable var store: AppStore
    @State private var searchText = ""
    @State private var showingNewRecipeSheet = false

    private var filteredRecipes: [Recipe] {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return store.recipes
        }
        let query = searchText.lowercased()
        return store.recipes.filter { recipe in
            recipe.title.lowercased().contains(query)
                || recipe.notes.lowercased().contains(query)
                || recipe.ingredients.contains(where: { $0.name.lowercased().contains(query) })
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if filteredRecipes.isEmpty {
                    ContentUnavailableView(
                        "No Recipes Found",
                        systemImage: "fork.knife",
                        description: Text("Add a new recipe or clear your search filter.")
                    )
                } else {
                    ForEach(filteredRecipes) { recipe in
                        NavigationLink(value: recipe.id) {
                            RecipeRowView(recipe: recipe)
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                store.duplicateRecipe(recipe)
                            } label: {
                                Label("Duplicate", systemImage: "plus.square.on.square")
                            }
                            .tint(.blue)
                        }
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { filteredRecipes[$0].id }
                        for id in ids {
                            store.deleteRecipe(id: id)
                        }
                    }
                }
            }
            .navigationTitle("Recipes")
            .searchable(text: $searchText, prompt: "Search recipes or ingredients")
            .navigationDestination(for: UUID.self) { recipeID in
                RecipeDetailView(store: store, recipeID: recipeID)
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        store.undoRecipes()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .disabled(!store.recipeHistory.canUndo)
                    .accessibilityLabel("Undo")

                    Button {
                        store.redoRecipes()
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                    }
                    .disabled(!store.recipeHistory.canRedo)
                    .accessibilityLabel("Redo")
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showingNewRecipeSheet = true
                        } label: {
                            Label("New Recipe", systemImage: "plus")
                        }
                        Button(role: .destructive) {
                            store.resetStarterData()
                        } label: {
                            Label("Reset Starter Library", systemImage: "arrow.counterclockwise")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }

                    Button {
                        showingNewRecipeSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add Recipe")
                }
            }
            .sheet(isPresented: $showingNewRecipeSheet) {
                RecipeEditorSheet(existing: nil) { created in
                    store.upsertRecipe(created)
                }
            }
        }
    }
}

private struct RecipeRowView: View {
    let recipe: Recipe

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(recipe.title)
                    .font(.headline)
                Spacer()
                Text("\(recipe.baseServings.formattedMixedFraction()) srv")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.orange.opacity(0.14), in: Capsule())
                    .foregroundStyle(.orange)
            }
            Text("\(recipe.ingredients.count) ingredients")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !recipe.notes.isEmpty {
                Text(recipe.notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
    }
}

struct RecipeDetailView: View {
    @Bindable var store: AppStore
    let recipeID: UUID

    @State private var previewFactor: Rational = Rational.one
    @State private var customFactorText: String = "1"
    @State private var showingCustomFactorSheet = false
    @State private var showingLimitingSheet = false
    @State private var showingEditRecipeSheet = false
    @State private var showingAddIngredientSheet = false
    @State private var editingIngredient: Ingredient?
    @State private var convertingIngredient: Ingredient?
    @State private var errorMessage: String?

    private var recipe: Recipe? {
        store.recipe(id: recipeID)
    }

    private func displayedRecipe(for base: Recipe) -> Recipe {
        if previewFactor == Rational.one {
            return base
        }
        return (try? RecipeEngine.scaleByFactor(base, factor: previewFactor)) ?? base
    }

    var body: some View {
        Group {
            if let baseRecipe = recipe {
                let shown = displayedRecipe(for: baseRecipe)
                List {
                    if let errorMessage {
                        Section {
                            Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                                .font(.callout)
                        }
                    }

                    // MARK: Scaling Controls
                    Section("Exact Scaling") {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Servings")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(shown.baseServings.formattedMixedFraction())
                                    .font(.title2.weight(.bold))
                            }
                            Spacer()
                            HStack(spacing: 10) {
                                Button {
                                    adjustServings(base: baseRecipe, delta: -1)
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.title2)
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.orange)

                                Button {
                                    adjustServings(base: baseRecipe, delta: 1)
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title2)
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.orange)
                            }
                        }

                        // Preset multiplier pills
                        HStack(spacing: 8) {
                            presetPill("0.5×", num: 1, den: 2)
                            presetPill("1×", num: 1, den: 1)
                            presetPill("1.5×", num: 3, den: 2)
                            presetPill("2×", num: 2, den: 1)
                            Button {
                                customFactorText = previewFactor.formattedMixedFraction()
                                showingCustomFactorSheet = true
                            } label: {
                                Text("Custom")
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(.secondary.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }

                        if previewFactor != Rational.one {
                            HStack {
                                Label("Previewing \(previewFactor.formattedMixedFraction())×", systemImage: "sparkles")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.orange)
                                Spacer()
                                Button("Apply Scale") {
                                    store.upsertRecipe(shown)
                                    previewFactor = Rational.one
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            }
                        }

                        Button {
                            showingLimitingSheet = true
                        } label: {
                            Label("Scale by What I Have...", systemImage: "slider.horizontal.below.square.and.square.filled")
                                .font(.callout.weight(.semibold))
                        }
                    }

                    // MARK: Ingredients
                    Section {
                        ForEach(shown.ingredients) { ingredient in
                            Button {
                                convertingIngredient = baseRecipe.ingredients.first(where: { $0.id == ingredient.id }) ?? ingredient
                            } label: {
                                HStack(alignment: .firstTextBaseline) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ingredient.name)
                                            .font(.body)
                                            .foregroundStyle(.primary)
                                        if let density = ingredient.gramsPerMl {
                                            Text("Density \(density.formattedDecimal(maxFractionDigits: 2)) g/ml · Tap to convert")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        } else {
                                            Text("Tap to convert unit")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Text(ingredient.quantity.formatted(for: ingredient.unit))
                                        .font(.body.monospacedDigit().weight(.semibold))
                                        .foregroundStyle(.orange)
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    deleteIngredient(id: ingredient.id, from: baseRecipe)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                Button {
                                    editingIngredient = baseRecipe.ingredients.first(where: { $0.id == ingredient.id })
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                        }
                        .onMove { source, destination in
                            moveIngredient(in: baseRecipe, from: source, to: destination)
                        }

                        Button {
                            showingAddIngredientSheet = true
                        } label: {
                            Label("Add Ingredient", systemImage: "plus.circle")
                        }
                    } header: {
                        HStack {
                            Text("Ingredients")
                            Spacer()
                            EditButton()
                                .font(.caption)
                        }
                    }

                    if !baseRecipe.notes.isEmpty {
                        Section("Notes") {
                            Text(baseRecipe.notes)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .navigationTitle(baseRecipe.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            store.undoRecipes()
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                        }
                        .disabled(!store.recipeHistory.canUndo)

                        Button {
                            store.redoRecipes()
                        } label: {
                            Image(systemName: "arrow.uturn.forward")
                        }
                        .disabled(!store.recipeHistory.canRedo)

                        Button("Edit") {
                            showingEditRecipeSheet = true
                        }
                    }
                }
                .sheet(isPresented: $showingCustomFactorSheet) {
                    CustomMultiplierSheet(initialText: customFactorText) { newFactor in
                        previewFactor = newFactor
                    }
                }
                .sheet(isPresented: $showingLimitingSheet) {
                    LimitingIngredientSheet(recipe: baseRecipe) { scaledResult in
                        store.upsertRecipe(scaledResult.recipe)
                        previewFactor = Rational.one
                    }
                }
                .sheet(isPresented: $showingEditRecipeSheet) {
                    RecipeEditorSheet(existing: baseRecipe) { updated in
                        store.upsertRecipe(updated)
                    }
                }
                .sheet(isPresented: $showingAddIngredientSheet) {
                    IngredientEditorSheet(existing: nil) { newIng in
                        var list = baseRecipe.ingredients
                        list.append(newIng)
                        let updated = Recipe(
                            id: baseRecipe.id,
                            title: baseRecipe.title,
                            baseServings: baseRecipe.baseServings,
                            notes: baseRecipe.notes,
                            ingredients: list
                        )
                        store.upsertRecipe(updated)
                    }
                }
                .sheet(item: $editingIngredient) { ing in
                    IngredientEditorSheet(existing: ing) { updatedIng in
                        let list = baseRecipe.ingredients.map { $0.id == updatedIng.id ? updatedIng : $0 }
                        let updated = Recipe(
                            id: baseRecipe.id,
                            title: baseRecipe.title,
                            baseServings: baseRecipe.baseServings,
                            notes: baseRecipe.notes,
                            ingredients: list
                        )
                        store.upsertRecipe(updated)
                    }
                }
                .sheet(item: $convertingIngredient) { ing in
                    UnitConvertSheet(recipe: baseRecipe, ingredient: ing) { updatedRecipe in
                        store.upsertRecipe(updatedRecipe)
                    }
                }
            } else {
                ContentUnavailableView("Recipe Not Found", systemImage: "questionmark.folder")
            }
        }
    }

    private func presetPill(_ title: String, num: Int, den: Int) -> some View {
        let factor = (try? Rational.makePositive(num, den)) ?? Rational.one
        let selected = previewFactor == factor
        return Button {
            previewFactor = factor
            errorMessage = nil
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(selected ? Color.orange : Color.secondary.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
                .foregroundStyle(selected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }

    private func adjustServings(base: Recipe, delta: Int) {
        errorMessage = nil
        let current = displayedRecipe(for: base).baseServings
        guard let step = try? Rational.make(delta, 1),
              let nextServings = try? current.adding(step),
              nextServings.isPositive,
              let nextFactor = try? nextServings.dividing(by: base.baseServings) else {
            return
        }
        previewFactor = nextFactor
    }

    private func deleteIngredient(id: UUID, from base: Recipe) {
        let updated = Recipe(
            id: base.id,
            title: base.title,
            baseServings: base.baseServings,
            notes: base.notes,
            ingredients: base.ingredients.filter { $0.id != id }
        )
        store.upsertRecipe(updated)
    }

    private func moveIngredient(in base: Recipe, from source: IndexSet, to destination: Int) {
        guard let fromIdx = source.first else { return }
        let adjustedTo = destination > fromIdx ? destination - 1 : destination
        let clampedTo = max(0, min(base.ingredients.count - 1, adjustedTo))
        guard fromIdx != clampedTo else { return }
        let movedIngredients = RecipeEngine.moveIngredient(base.ingredients, from: fromIdx, to: clampedTo)
        let moved = Recipe(
            id: base.id,
            title: base.title,
            baseServings: base.baseServings,
            notes: base.notes,
            ingredients: movedIngredients
        )
        store.upsertRecipe(moved)
    }
}

// MARK: - Supporting Sheets

private struct CustomMultiplierSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var error: String?
    let onApply: (Rational) -> Void

    init(initialText: String, onApply: @escaping (Rational) -> Void) {
        _text = State(initialValue: initialText)
        self.onApply = onApply
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Scale Factor (fraction or decimal)") {
                    TextField("e.g. 2/3, 1.25, 3", text: $text)
                        .keyboardType(.numbersAndPunctuation)
                }
                if let error {
                    Section {
                        Text(error).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Custom Multiplier")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Preview") {
                        do {
                            let parsed = try Rational.parse(text, allowZero: false)
                            onApply(parsed)
                            dismiss()
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                }
            }
        }
    }
}

private struct LimitingIngredientSheet: View {
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    let onApply: (ScaledRecipeResult) -> Void

    @State private var selectedIngredientID: UUID
    @State private var availableQtyText: String = ""
    @State private var availableUnit: CulinaryUnit = .g

    init(recipe: Recipe, onApply: @escaping (ScaledRecipeResult) -> Void) {
        self.recipe = recipe
        self.onApply = onApply
        let first = recipe.ingredients.first
        _selectedIngredientID = State(initialValue: first?.id ?? UUID())
        _availableUnit = State(initialValue: first?.unit ?? .g)
        _availableQtyText = State(initialValue: first?.quantity.formattedMixedFraction() ?? "1")
    }

    private var selectedIngredient: Ingredient? {
        recipe.ingredients.first(where: { $0.id == selectedIngredientID })
    }

    private var computation: Result<ScaledRecipeResult, KitchenScaleError> {
        do {
            let qty = try Rational.parse(availableQtyText, allowZero: false)
            let result = try RecipeEngine.scaleByLimitingIngredient(
                recipe,
                ingredientID: selectedIngredientID,
                availableQuantity: qty,
                availableUnit: availableUnit
            )
            return .success(result)
        } catch {
            return .failure(error)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Limiting Ingredient") {
                    Picker("Ingredient", selection: $selectedIngredientID) {
                        ForEach(recipe.ingredients) { item in
                            Text("\(item.name) (\(item.quantity.formatted(for: item.unit)))")
                                .tag(item.id)
                        }
                    }
                    .onChange(of: selectedIngredientID) { _, _ in
                        if let ing = selectedIngredient {
                            availableUnit = ing.unit
                            availableQtyText = ing.quantity.formattedMixedFraction()
                        }
                    }

                    TextField("Amount on hand (e.g. 1 1/2, 200)", text: $availableQtyText)
                        .keyboardType(.numbersAndPunctuation)

                    Picker("Unit on hand", selection: $availableUnit) {
                        ForEach(CulinaryUnit.allCases, id: \.self) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                }

                switch computation {
                case .success(let res):
                    Section("Exact Scaled Result") {
                        LabeledContent("Scale Factor", value: "\(res.scaleFactor.formattedMixedFraction())×")
                        LabeledContent("New Servings", value: res.recipe.baseServings.formattedMixedFraction())
                        ForEach(res.recipe.ingredients) { ing in
                            LabeledContent(ing.name, value: ing.quantity.formatted(for: ing.unit))
                        }
                    }
                case .failure(let err):
                    Section("Cannot Scale") {
                        Label(err.localizedDescription, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Scale by What I Have")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        if case .success(let res) = computation {
                            onApply(res)
                            dismiss()
                        }
                    }
                    .disabled({
                        if case .success = computation { return false }
                        return true
                    }())
                }
            }
        }
    }
}

private struct UnitConvertSheet: View {
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    let ingredient: Ingredient
    let onApply: (Recipe) -> Void

    @State private var targetUnit: CulinaryUnit
    @State private var customDensity: Rational?
    @State private var errorMessage: String?

    init(recipe: Recipe, ingredient: Ingredient, onApply: @escaping (Recipe) -> Void) {
        self.recipe = recipe
        self.ingredient = ingredient
        self.onApply = onApply
        _targetUnit = State(initialValue: ingredient.unit)
        _customDensity = State(initialValue: ingredient.gramsPerMl)
    }

    private var previewResult: Result<Rational, KitchenScaleError> {
        do {
            let converted = try UnitConverter.convert(
                ingredient.quantity,
                from: ingredient.unit,
                to: targetUnit,
                gramsPerMl: customDensity
            )
            return .success(converted)
        } catch {
            return .failure(error)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Current Quantity") {
                    LabeledContent(ingredient.name, value: ingredient.quantity.formatted(for: ingredient.unit))
                }

                Section("Convert To") {
                    Picker("Target Unit", selection: $targetUnit) {
                        ForEach(CulinaryUnit.allCases, id: \.self) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                    .pickerStyle(.inline)
                }

                if ingredient.unit.family != targetUnit.family
                    && ingredient.unit.family != .count
                    && targetUnit.family != .count {
                    Section("Density Preset (required for volume ↔ weight)") {
                        ForEach(IngredientDensityPreset.allPresets) { preset in
                            Button {
                                customDensity = preset.gramsPerMl
                            } label: {
                                HStack {
                                    Text(preset.name)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text(preset.gramsPerCupLabel)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if customDensity == preset.gramsPerMl {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.orange)
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Converted Preview") {
                    switch previewResult {
                    case .success(let qty):
                        LabeledContent("Exact Result", value: qty.formatted(for: targetUnit))
                            .font(.headline)
                    case .failure(let err):
                        Label(err.localizedDescription, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Convert Unit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        let withDensity = Recipe(
                            id: recipe.id,
                            title: recipe.title,
                            baseServings: recipe.baseServings,
                            notes: recipe.notes,
                            ingredients: recipe.ingredients.map { item in
                                item.id == ingredient.id
                                    ? Ingredient(id: item.id, name: item.name, quantity: item.quantity, unit: item.unit, gramsPerMl: customDensity)
                                    : item
                            }
                        )
                        if let convertedRecipe = try? RecipeEngine.convertIngredientUnit(withDensity, ingredientID: ingredient.id, to: targetUnit) {
                            onApply(convertedRecipe)
                            dismiss()
                        }
                    }
                    .disabled({
                        if case .success = previewResult { return false }
                        return true
                    }())
                }
            }
        }
    }
}

private struct RecipeEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let existing: Recipe?
    let onSave: (Recipe) -> Void

    @State private var title: String
    @State private var servingsText: String
    @State private var notes: String
    @State private var error: String?

    init(existing: Recipe?, onSave: @escaping (Recipe) -> Void) {
        self.existing = existing
        self.onSave = onSave
        _title = State(initialValue: existing?.title ?? "")
        _servingsText = State(initialValue: existing?.baseServings.formattedMixedFraction() ?? "4")
        _notes = State(initialValue: existing?.notes ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Recipe Details") {
                    TextField("Title", text: $title)
                    TextField("Base Servings (e.g. 4 or 1 1/2)", text: $servingsText)
                        .keyboardType(.numbersAndPunctuation)
                }
                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                }
                if let error {
                    Section {
                        Text(error).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(existing == nil ? "New Recipe" : "Edit Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanTitle.isEmpty else {
                            error = "Please enter a recipe title."
                            return
                        }
                        do {
                            let servings = try Rational.parse(servingsText, allowZero: false)
                            let updated = Recipe(
                                id: existing?.id ?? UUID(),
                                title: cleanTitle,
                                baseServings: servings,
                                notes: notes,
                                ingredients: existing?.ingredients ?? []
                            )
                            onSave(updated)
                            dismiss()
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                }
            }
        }
    }
}

private struct IngredientEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let existing: Ingredient?
    let onSave: (Ingredient) -> Void

    @State private var name: String
    @State private var quantityText: String
    @State private var unit: CulinaryUnit
    @State private var selectedPresetID: String
    @State private var error: String?

    init(existing: Ingredient?, onSave: @escaping (Ingredient) -> Void) {
        self.existing = existing
        self.onSave = onSave
        _name = State(initialValue: existing?.name ?? "")
        _quantityText = State(initialValue: existing?.quantity.formattedMixedFraction() ?? "1")
        _unit = State(initialValue: existing?.unit ?? .g)
        let match = IngredientDensityPreset.allPresets.first(where: { $0.gramsPerMl == existing?.gramsPerMl })
        _selectedPresetID = State(initialValue: match?.id ?? "none")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Ingredient") {
                    TextField("Name (e.g. Bread Flour)", text: $name)
                    TextField("Quantity (e.g. 2 1/2, 500)", text: $quantityText)
                        .keyboardType(.numbersAndPunctuation)
                    Picker("Unit", selection: $unit) {
                        ForEach(CulinaryUnit.allCases, id: \.self) { u in
                            Text(u.displayName).tag(u)
                        }
                    }
                }
                Section("Optional Density (for Volume ↔ Weight)") {
                    Picker("Density Preset", selection: $selectedPresetID) {
                        Text("None").tag("none")
                        ForEach(IngredientDensityPreset.allPresets) { preset in
                            Text("\(preset.name) (\(preset.gramsPerCupLabel))").tag(preset.id)
                        }
                    }
                }
                if let error {
                    Section {
                        Text(error).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(existing == nil ? "Add Ingredient" : "Edit Ingredient")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanName.isEmpty else {
                            error = "Please enter an ingredient name."
                            return
                        }
                        do {
                            let qty = try Rational.parse(quantityText, allowZero: false)
                            let density = IngredientDensityPreset.allPresets.first(where: { $0.id == selectedPresetID })?.gramsPerMl
                            let saved = Ingredient(
                                id: existing?.id ?? UUID(),
                                name: cleanName,
                                quantity: qty,
                                unit: unit,
                                gramsPerMl: density
                            )
                            onSave(saved)
                            dismiss()
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                }
            }
        }
    }
}
