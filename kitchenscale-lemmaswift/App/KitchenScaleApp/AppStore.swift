import Foundation
import KitchenScaleCore
import Observation

public enum BakersSolveMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case totalFlour = "Total Flour"
    case targetDoughWeight = "Target Dough Weight"

    public var id: String { rawValue }
}

private struct PersistedAppState: Codable {
    var recipes: [Recipe]
    var bakersFormula: BakersFormula
    var bakersSolveMode: BakersSolveMode
    var bakersTargetGramsText: String
    var mealPlans: [MealPlan]
}

@MainActor
@Observable
public final class AppStore {
    public var recipeHistory: UndoHistory<[Recipe]>
    public var bakersFormula: BakersFormula
    public var bakersSolveMode: BakersSolveMode
    public var bakersTargetGramsText: String
    public var mealPlans: [MealPlan]
    public var liveSchedules: [UUID: CookingSchedule] = [:]
    public var lastToastMessage: String?

    private let persistenceURL: URL

    public var recipes: [Recipe] {
        recipeHistory.present
    }

    public init(persistenceURL: URL? = nil) {
        let targetURL = persistenceURL ?? Self.defaultPersistenceURL()
        self.persistenceURL = targetURL

        if let data = try? Data(contentsOf: targetURL),
           let decoded = try? JSONDecoder().decode(PersistedAppState.self, from: data) {
            self.recipeHistory = UndoHistory(initial: decoded.recipes)
            self.bakersFormula = decoded.bakersFormula
            self.bakersSolveMode = decoded.bakersSolveMode
            self.bakersTargetGramsText = decoded.bakersTargetGramsText
            self.mealPlans = decoded.mealPlans
        } else {
            self.recipeHistory = UndoHistory(initial: StarterData.defaultRecipes())
            self.bakersFormula = StarterData.defaultBakersFormula()
            self.bakersSolveMode = .totalFlour
            self.bakersTargetGramsText = "500"
            self.mealPlans = StarterData.defaultMealPlans()
        }
    }

    private static func defaultPersistenceURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = base.appendingPathComponent("KitchenScale", isDirectory: true)
        return folder.appendingPathComponent("state.json")
    }

    public func persist() {
        let snapshot = PersistedAppState(
            recipes: recipes,
            bakersFormula: bakersFormula,
            bakersSolveMode: bakersSolveMode,
            bakersTargetGramsText: bakersTargetGramsText,
            mealPlans: mealPlans
        )
        do {
            let dir = persistenceURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(snapshot)
            try data.write(to: persistenceURL, options: .atomic)
        } catch {
            // Non-fatal offline persistence failure
        }
    }

    // MARK: - Recipes + Verified Undo/Redo

    public func recordRecipes(_ updated: [Recipe]) {
        recipeHistory.record(updated)
        persist()
    }

    public func upsertRecipe(_ recipe: Recipe) {
        var list = recipes
        if let idx = list.firstIndex(where: { $0.id == recipe.id }) {
            list[idx] = recipe
        } else {
            list.insert(recipe, at: 0)
        }
        recordRecipes(list)
    }

    public func duplicateRecipe(_ recipe: Recipe) {
        let copiedIngredients = recipe.ingredients.map {
            Ingredient(id: UUID(), name: $0.name, quantity: $0.quantity, unit: $0.unit, gramsPerMl: $0.gramsPerMl)
        }
        let copy = Recipe(
            id: UUID(),
            title: "\(recipe.title) Copy",
            baseServings: recipe.baseServings,
            notes: recipe.notes,
            ingredients: copiedIngredients
        )
        upsertRecipe(copy)
    }

    public func deleteRecipes(at offsets: IndexSet) {
        var list = recipes
        for idx in offsets.sorted(by: >) where idx < list.count {
            list.remove(at: idx)
        }
        recordRecipes(list)
    }

    public func deleteRecipe(id: UUID) {
        let list = recipes.filter { $0.id != id }
        recordRecipes(list)
    }

    public func undoRecipes() {
        if recipeHistory.undo() {
            persist()
        }
    }

    public func redoRecipes() {
        if recipeHistory.redo() {
            persist()
        }
    }

    public func recipe(id: UUID) -> Recipe? {
        recipes.first(where: { $0.id == id })
    }

    public func resetStarterData() {
        recordRecipes(StarterData.defaultRecipes())
        bakersFormula = StarterData.defaultBakersFormula()
        bakersSolveMode = .totalFlour
        bakersTargetGramsText = "500"
        mealPlans = StarterData.defaultMealPlans()
        liveSchedules = [:]
        persist()
    }

    // MARK: - Baker's Math

    public func solveCurrentBakersFormula() -> Result<SolvedBakersFormula, BakersMathError> {
        let targetGrams: Rational
        do {
            targetGrams = try Rational.parse(bakersTargetGramsText, allowZero: false)
        } catch {
            return .failure(.nonPositiveTargetWeight)
        }
        do {
            switch bakersSolveMode {
            case .totalFlour:
                let solved = try BakersMathSolver.solveFromTotalFlour(bakersFormula, totalFlourGrams: targetGrams)
                return .success(solved)
            case .targetDoughWeight:
                let solved = try BakersMathSolver.solveFromTotalDoughWeight(bakersFormula, targetDoughWeightGrams: targetGrams)
                return .success(solved)
            }
        } catch {
            return .failure(error)
        }
    }

    @discardableResult
    public func exportSolvedFormulaToRecipes(_ solved: SolvedBakersFormula) -> Recipe {
        let servings = (try? Rational.whole(1)) ?? Rational.one
        let notes = "Exported from Baker's Math (\(solved.formula.targetHydration.formattedAsPercent()) true hydration, \(solved.totalDoughWeight.formattedDecimal(maxFractionDigits: 1)) g total dough)."
        let exported = BakersMathSolver.exportToRecipe(
            solved,
            recipeID: UUID(),
            notes: notes,
            baseServings: servings,
            waterID: UUID(),
            levainID: UUID(),
            saltID: UUID(),
            enrichmentID: UUID()
        )
        upsertRecipe(exported)
        lastToastMessage = "Saved \"\(exported.title)\" to Recipes"
        return exported
    }

    // MARK: - Timeline & Live Cooking Mode

    public func upsertMealPlan(_ plan: MealPlan) {
        if let idx = mealPlans.firstIndex(where: { $0.id == plan.id }) {
            mealPlans[idx] = plan
        } else {
            mealPlans.insert(plan, at: 0)
        }
        liveSchedules.removeValue(forKey: plan.id)
        persist()
    }

    public func deleteMealPlans(at offsets: IndexSet) {
        for idx in offsets.sorted(by: >) where idx < mealPlans.count {
            let id = mealPlans[idx].id
            liveSchedules.removeValue(forKey: id)
            mealPlans.remove(at: idx)
        }
        persist()
    }

    public func mealPlan(id: UUID) -> MealPlan? {
        mealPlans.first(where: { $0.id == id })
    }

    public func currentSchedule(for plan: MealPlan) -> Result<CookingSchedule, TimelineError> {
        if let live = liveSchedules[plan.id] {
            return .success(live)
        }
        do {
            let built = try TimelineScheduler.buildSchedule(plan)
            return .success(built)
        } catch {
            return .failure(error)
        }
    }

    public func setStepStatus(plan: MealPlan, stepID: UUID, status: StepStatus) throws(TimelineError) {
        let base: CookingSchedule
        if let live = liveSchedules[plan.id] {
            base = live
        } else {
            base = try TimelineScheduler.buildSchedule(plan)
        }
        let updated = try TimelineScheduler.setStepStatus(base, stepID: stepID, status: status)
        liveSchedules[plan.id] = updated
    }

    public func delayStep(plan: MealPlan, stepID: UUID, extraMinutes: Int) throws(TimelineError) {
        let base: CookingSchedule
        if let live = liveSchedules[plan.id] {
            base = live
        } else {
            base = try TimelineScheduler.buildSchedule(plan)
        }
        let updated = try TimelineScheduler.delayStep(base, stepID: stepID, extraMinutes: extraMinutes)
        liveSchedules[plan.id] = updated
    }

    public func resetLiveSchedule(planID: UUID) {
        liveSchedules.removeValue(forKey: planID)
    }
}
