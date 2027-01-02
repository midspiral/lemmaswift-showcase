import Foundation

public struct Ingredient: Equatable, Hashable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let name: String
    public let quantity: Rational
    public let unit: CulinaryUnit
    public let gramsPerMl: Rational?

    public init(
        id: UUID,
        name: String,
        quantity: Rational,
        unit: CulinaryUnit,
        gramsPerMl: Rational?
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.gramsPerMl = gramsPerMl
    }

    //@ verify
    //@ pure
    public var isValid: Bool {
        if !quantity.isPositive {
            return false
        }
        if let density = gramsPerMl {
            return density.isPositive
        }
        return true
    }
}

public struct Recipe: Equatable, Hashable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let title: String
    public let baseServings: Rational
    public let notes: String
    public let ingredients: [Ingredient]

    public init(
        id: UUID,
        title: String,
        baseServings: Rational,
        notes: String,
        ingredients: [Ingredient]
    ) {
        self.id = id
        self.title = title
        self.baseServings = baseServings
        self.notes = notes
        self.ingredients = ingredients
    }

    //@ verify
    //@ pure
    public var isValid: Bool {
        return baseServings.isPositive && ingredients.allSatisfy { $0.isValid }
    }
}

public struct ScaledRecipeResult: Equatable, Hashable, Codable, Sendable {
    public let recipe: Recipe
    public let scaleFactor: Rational
    public let limitingQuantityInRecipeUnit: Rational?

    public init(
        recipe: Recipe,
        scaleFactor: Rational,
        limitingQuantityInRecipeUnit: Rational?
    ) {
        self.recipe = recipe
        self.scaleFactor = scaleFactor
        self.limitingQuantityInRecipeUnit = limitingQuantityInRecipeUnit
    }
}

public enum RecipeEngine {
    //@ contract Scales a valid recipe's baseServings and every ingredient quantity by positive factor while preserving recipe metadata and ingredient identity/units, or throws KitchenScaleError on invalid recipe, non-positive factor, or overflow.
    //@ verify
    //@ ensures switch \result { case .success(let scaled): recipe.isValid && factor.isPositive && scaled.isValid && scaled.id == recipe.id && scaled.title == recipe.title && scaled.notes == recipe.notes && scaled.ingredients.count == recipe.ingredients.count; case .failure: true }
    //@ ensures switch \result { case .success(let scaled): scaled.baseServings.numerator * recipe.baseServings.denominator * factor.denominator == recipe.baseServings.numerator * factor.numerator * scaled.baseServings.denominator; case .failure: true }
    //@ ensures switch \result { case .success(let scaled): forall(i: int, 0 <= i && i < recipe.ingredients.count ==> scaled.ingredients[i].id == recipe.ingredients[i].id && scaled.ingredients[i].name == recipe.ingredients[i].name && scaled.ingredients[i].unit == recipe.ingredients[i].unit && scaled.ingredients[i].gramsPerMl == recipe.ingredients[i].gramsPerMl && scaled.ingredients[i].quantity.numerator * recipe.ingredients[i].quantity.denominator * factor.denominator == recipe.ingredients[i].quantity.numerator * factor.numerator * scaled.ingredients[i].quantity.denominator); case .failure: true }
    public static func scaleByFactor(_ recipe: Recipe, factor: Rational) throws(KitchenScaleError) -> Recipe {
        if !recipe.isValid {
            throw .invalidRecipe
        }
        if !factor.isPositive {
            throw .nonPositiveQuantity
        }
        let newServings = try recipe.baseServings.multiplying(factor)
        var scaledIngredients: [Ingredient] = []
        var i = 0
        while i < recipe.ingredients.count {
            //@ invariant 0 <= i && i <= recipe.ingredients.count
            //@ invariant scaledIngredients.count == i
            //@ invariant forall(k: int, 0 <= k && k < i ==> scaledIngredients[k].isValid)
            //@ invariant forall(k: int, 0 <= k && k < i ==> scaledIngredients[k].id == recipe.ingredients[k].id && scaledIngredients[k].name == recipe.ingredients[k].name && scaledIngredients[k].unit == recipe.ingredients[k].unit && scaledIngredients[k].gramsPerMl == recipe.ingredients[k].gramsPerMl)
            //@ invariant forall(k: int, 0 <= k && k < i ==> scaledIngredients[k].quantity.numerator * recipe.ingredients[k].quantity.denominator * factor.denominator == recipe.ingredients[k].quantity.numerator * factor.numerator * scaledIngredients[k].quantity.denominator)
            //@ decreases recipe.ingredients.count - i
            let item = recipe.ingredients[i]
            let newQty = try item.quantity.multiplying(factor)
            let updated = Ingredient(
                id: item.id,
                name: item.name,
                quantity: newQty,
                unit: item.unit,
                gramsPerMl: item.gramsPerMl
            )
            scaledIngredients.append(updated)
            i += 1
        }
        return Recipe(
            id: recipe.id,
            title: recipe.title,
            baseServings: newServings,
            notes: recipe.notes,
            ingredients: scaledIngredients
        )
    }

    //@ contract Scales a valid recipe proportionally to positive targetServings (returning recipe unchanged when targetServings == baseServings) while preserving ingredient metadata, or throws KitchenScaleError on invalid input or overflow.
    //@ verify
    //@ ensures switch \result { case .success(let scaled): recipe.isValid && targetServings.isPositive && scaled.isValid && (targetServings == recipe.baseServings ==> scaled == recipe) && scaled.ingredients.count == recipe.ingredients.count; case .failure: true }
    //@ ensures switch \result { case .success(let scaled): scaled.baseServings.numerator * targetServings.denominator == targetServings.numerator * scaled.baseServings.denominator; case .failure: true }
    //@ ensures switch \result { case .success(let scaled): forall(i: int, 0 <= i && i < recipe.ingredients.count ==> scaled.ingredients[i].id == recipe.ingredients[i].id && scaled.ingredients[i].name == recipe.ingredients[i].name && scaled.ingredients[i].unit == recipe.ingredients[i].unit && scaled.ingredients[i].gramsPerMl == recipe.ingredients[i].gramsPerMl && scaled.ingredients[i].quantity.numerator * recipe.ingredients[i].quantity.denominator * targetServings.denominator * recipe.baseServings.numerator == recipe.ingredients[i].quantity.numerator * targetServings.numerator * recipe.baseServings.denominator * scaled.ingredients[i].quantity.denominator); case .failure: true }
    public static func scaleByServings(_ recipe: Recipe, targetServings: Rational) throws(KitchenScaleError) -> Recipe {
        if !recipe.isValid {
            throw .invalidRecipe
        }
        if !targetServings.isPositive {
            throw .nonPositiveServings
        }
        if targetServings == recipe.baseServings {
            return recipe
        }
        let factor = try targetServings.dividing(by: recipe.baseServings)
        return try scaleByFactor(recipe, factor: factor)
    }

    //@ contract Returns the smallest index >= start in ingredients whose id equals id, or -1 if no element in ingredients[start...] matches.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires 0 <= start && start <= ingredients.count
    //@ ensures \result == -1 || (start <= \result && \result < ingredients.count && ingredients[\result].id == id)
    //@ ensures \result == -1 ==> forall(j: int, start <= j && j < ingredients.count ==> ingredients[j].id != id)
    //@ ensures \result >= 0 ==> forall(j: int, start <= j && j < \result ==> ingredients[j].id != id)
    //@ decreases ingredients.count - start
    public static func firstIngredientIndex(_ ingredients: [Ingredient], id: UUID, from start: Int) -> Int {
        if start >= ingredients.count {
            return -1
        }
        if ingredients[start].id == id {
            return start
        }
        return firstIngredientIndex(ingredients, id: id, from: start + 1)
    }

    //@ contract Returns the first ingredient in ingredients matching id (at firstIngredientIndex), or nil if none matches.
    //@ verify
    //@ pure
    //@ opaque
    //@ ensures switch \result { case .some(let item): RecipeEngine.firstIngredientIndex(ingredients, id: id, from: 0) >= 0 && item == ingredients[RecipeEngine.firstIngredientIndex(ingredients, id: id, from: 0)] && item.id == id; case .none: RecipeEngine.firstIngredientIndex(ingredients, id: id, from: 0) == -1 }
    public static func firstIngredient(_ ingredients: [Ingredient], id: UUID) -> Ingredient? {
        let idx = firstIngredientIndex(ingredients, id: id, from: 0)
        if idx < 0 {
            return nil
        }
        return ingredients[idx]
    }

    //@ contract Scales a valid recipe so that the first ingredient matching ingredientID (firstIngredient) equals limitingQuantityInRecipeUnit (converted from positive availableQuantity/availableUnit into that ingredient's unit via exact unit conversion) and every ingredient scales by the same positive scaleFactor while preserving ingredient identity and units; may throw KitchenScaleError on failure.
    //@ verify
    //@ ensures switch \result { case .success(let out): recipe.isValid && availableQuantity.isPositive && out.recipe.isValid && out.scaleFactor.isPositive && out.recipe.ingredients.count == recipe.ingredients.count && out.limitingQuantityInRecipeUnit != nil && out.limitingQuantityInRecipeUnit!.isPositive; case .failure: true }
    //@ ensures switch \result { case .success(let out): RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0) >= 0 && out.recipe.ingredients[RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0)].quantity.numerator * out.limitingQuantityInRecipeUnit!.denominator == out.limitingQuantityInRecipeUnit!.numerator * out.recipe.ingredients[RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0)].quantity.denominator; case .failure: true }
    //@ ensures switch \result { case .success(let out): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): (availableUnit != target.unit ==> availableUnit.family != .count && target.unit.family != .count) && (availableUnit == target.unit ==> out.limitingQuantityInRecipeUnit! == availableQuantity) && (availableUnit.family == target.unit.family && availableUnit != target.unit ==> out.limitingQuantityInRecipeUnit!.numerator * target.unit.baseFactor.numerator * availableQuantity.denominator * availableUnit.baseFactor.denominator == availableQuantity.numerator * availableUnit.baseFactor.numerator * out.limitingQuantityInRecipeUnit!.denominator * target.unit.baseFactor.denominator); case .none: false }; case .failure: true }
    //@ ensures switch \result { case .success(let out): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): availableUnit.family == .volume && target.unit.family == .weight ==> target.gramsPerMl != nil && target.gramsPerMl!.isPositive && out.limitingQuantityInRecipeUnit!.numerator * target.unit.baseFactor.numerator * availableQuantity.denominator * availableUnit.baseFactor.denominator * target.gramsPerMl!.denominator == availableQuantity.numerator * availableUnit.baseFactor.numerator * target.gramsPerMl!.numerator * out.limitingQuantityInRecipeUnit!.denominator * target.unit.baseFactor.denominator; case .none: false }; case .failure: true }
    //@ ensures switch \result { case .success(let out): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): availableUnit.family == .weight && target.unit.family == .volume ==> target.gramsPerMl != nil && target.gramsPerMl!.isPositive && out.limitingQuantityInRecipeUnit!.numerator * target.unit.baseFactor.numerator * target.gramsPerMl!.numerator * availableQuantity.denominator * availableUnit.baseFactor.denominator == availableQuantity.numerator * availableUnit.baseFactor.numerator * out.limitingQuantityInRecipeUnit!.denominator * target.unit.baseFactor.denominator * target.gramsPerMl!.denominator; case .none: false }; case .failure: true }
    //@ ensures switch \result { case .success(let out): forall(i: int, 0 <= i && i < recipe.ingredients.count ==> out.recipe.ingredients[i].id == recipe.ingredients[i].id && out.recipe.ingredients[i].name == recipe.ingredients[i].name && out.recipe.ingredients[i].unit == recipe.ingredients[i].unit && out.recipe.ingredients[i].gramsPerMl == recipe.ingredients[i].gramsPerMl && out.recipe.ingredients[i].quantity.numerator * recipe.ingredients[i].quantity.denominator * out.scaleFactor.denominator == recipe.ingredients[i].quantity.numerator * out.scaleFactor.numerator * out.recipe.ingredients[i].quantity.denominator); case .failure: true }
    public static func scaleByLimitingIngredient(
        _ recipe: Recipe,
        ingredientID: UUID,
        availableQuantity: Rational,
        availableUnit: CulinaryUnit
    ) throws(KitchenScaleError) -> ScaledRecipeResult {
        if !recipe.isValid {
            throw .invalidRecipe
        }
        if !availableQuantity.isPositive {
            throw .nonPositiveQuantity
        }
        let foundIndex = firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0)
        if foundIndex < 0 {
            throw .ingredientNotFound
        }
        let limiting = recipe.ingredients[foundIndex]
        let availInRecipeUnit = try UnitConverter.convert(
            availableQuantity,
            from: availableUnit,
            to: limiting.unit,
            gramsPerMl: limiting.gramsPerMl
        )
        let factor = try availInRecipeUnit.dividing(by: limiting.quantity)
        let scaled = try scaleByFactor(recipe, factor: factor)
        return ScaledRecipeResult(
            recipe: scaled,
            scaleFactor: factor,
            limitingQuantityInRecipeUnit: availInRecipeUnit
        )
    }

    //@ contract Converts the first ingredient matching ingredientID (at firstIngredientIndex / firstIngredient) in a valid recipe to targetUnit (using exact unit conversion and preserving id/name/gramsPerMl) while leaving all other ingredients and recipe metadata unchanged; may throw KitchenScaleError on invalid recipe, missing ingredient, incompatible unit, or overflow.
    //@ verify
    //@ ensures switch \result { case .success(let updated): recipe.isValid && updated.isValid && updated.id == recipe.id && updated.title == recipe.title && updated.baseServings == recipe.baseServings && updated.notes == recipe.notes && updated.ingredients.count == recipe.ingredients.count && RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0) >= 0; case .failure: true }
    //@ ensures switch \result { case .success(let updated): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): switch RecipeEngine.firstIngredient(updated.ingredients, id: ingredientID) { case .some(let after): after.id == target.id && after.name == target.name && after.unit == targetUnit && after.gramsPerMl == target.gramsPerMl && (target.unit != targetUnit ==> target.unit.family != .count && targetUnit.family != .count) && (target.unit == targetUnit ==> after.quantity == target.quantity) && (target.unit.family == targetUnit.family && target.unit != targetUnit ==> after.quantity.numerator * targetUnit.baseFactor.numerator * target.quantity.denominator * target.unit.baseFactor.denominator == target.quantity.numerator * target.unit.baseFactor.numerator * after.quantity.denominator * targetUnit.baseFactor.denominator); case .none: false }; case .none: false }; case .failure: true }
    //@ ensures switch \result { case .success(let updated): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): switch RecipeEngine.firstIngredient(updated.ingredients, id: ingredientID) { case .some(let after): target.unit.family == .volume && targetUnit.family == .weight ==> target.gramsPerMl != nil && target.gramsPerMl!.isPositive && after.quantity.numerator * targetUnit.baseFactor.numerator * target.quantity.denominator * target.unit.baseFactor.denominator * target.gramsPerMl!.denominator == target.quantity.numerator * target.unit.baseFactor.numerator * target.gramsPerMl!.numerator * after.quantity.denominator * targetUnit.baseFactor.denominator; case .none: false }; case .none: false }; case .failure: true }
    //@ ensures switch \result { case .success(let updated): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): switch RecipeEngine.firstIngredient(updated.ingredients, id: ingredientID) { case .some(let after): target.unit.family == .weight && targetUnit.family == .volume ==> target.gramsPerMl != nil && target.gramsPerMl!.isPositive && after.quantity.numerator * targetUnit.baseFactor.numerator * target.gramsPerMl!.numerator * target.quantity.denominator * target.unit.baseFactor.denominator == target.quantity.numerator * target.unit.baseFactor.numerator * after.quantity.denominator * targetUnit.baseFactor.denominator * target.gramsPerMl!.denominator; case .none: false }; case .none: false }; case .failure: true }
    //@ ensures switch \result { case .success(let updated): forall(j: int, 0 <= j && j < recipe.ingredients.count && j != RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0) ==> updated.ingredients[j] == recipe.ingredients[j]); case .failure: true }
    public static func convertIngredientUnit(
        _ recipe: Recipe,
        ingredientID: UUID,
        to targetUnit: CulinaryUnit
    ) throws(KitchenScaleError) -> Recipe {
        if !recipe.isValid {
            throw .invalidRecipe
        }
        let targetIdx = firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0)
        if targetIdx < 0 {
            throw .ingredientNotFound
        }
        let targetItem = recipe.ingredients[targetIdx]
        let convertedQty = try UnitConverter.convert(
            targetItem.quantity,
            from: targetItem.unit,
            to: targetUnit,
            gramsPerMl: targetItem.gramsPerMl
        )
        let convertedItem = Ingredient(
            id: targetItem.id,
            name: targetItem.name,
            quantity: convertedQty,
            unit: targetUnit,
            gramsPerMl: targetItem.gramsPerMl
        )
        var updatedList: [Ingredient] = []
        var i = 0
        while i < recipe.ingredients.count {
            //@ invariant 0 <= i && i <= recipe.ingredients.count
            //@ invariant updatedList.count == i
            //@ invariant forall(k: int, 0 <= k && k < i && k != targetIdx ==> updatedList[k] == recipe.ingredients[k])
            //@ invariant targetIdx < i ==> updatedList[targetIdx] == convertedItem
            //@ invariant forall(k: int, 0 <= k && k < i ==> updatedList[k].isValid)
            //@ decreases recipe.ingredients.count - i
            if i == targetIdx {
                updatedList.append(convertedItem)
            } else {
                updatedList.append(recipe.ingredients[i])
            }
            i += 1
        }
        return Recipe(
            id: recipe.id,
            title: recipe.title,
            baseServings: recipe.baseServings,
            notes: recipe.notes,
            ingredients: updatedList
        )
    }

    //@ contract Moves the ingredient from valid fromIndex to valid toIndex, placing ingredients[fromIndex] at toIndex while preserving the relative order of all other ingredients and returning a same-length multiset permutation.
    //@ verify
    //@ requires fromIndex >= 0 && fromIndex < ingredients.count
    //@ requires toIndex >= 0 && toIndex < ingredients.count
    //@ ensures \result.count == ingredients.count
    //@ ensures perm(\result, ingredients)
    //@ ensures \result[toIndex] == ingredients[fromIndex]
    //@ ensures fromIndex == toIndex ==> \result == ingredients
    //@ ensures fromIndex < toIndex ==> (forall(k: int, 0 <= k && k < fromIndex ==> \result[k] == ingredients[k]) && forall(k: int, fromIndex <= k && k < toIndex ==> \result[k] == ingredients[k + 1]) && forall(k: int, toIndex < k && k < ingredients.count ==> \result[k] == ingredients[k]))
    //@ ensures fromIndex > toIndex ==> (forall(k: int, 0 <= k && k < toIndex ==> \result[k] == ingredients[k]) && forall(k: int, toIndex < k && k <= fromIndex ==> \result[k] == ingredients[k - 1]) && forall(k: int, fromIndex < k && k < ingredients.count ==> \result[k] == ingredients[k]))
    public static func moveIngredient(_ ingredients: [Ingredient], from fromIndex: Int, to toIndex: Int) -> [Ingredient] {
        if fromIndex == toIndex {
            return ingredients
        }
        var copy = ingredients
        let item = copy.remove(at: fromIndex)
        copy.insert(item, at: toIndex)
        return copy
    }
}
