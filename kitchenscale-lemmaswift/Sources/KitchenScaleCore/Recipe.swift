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

    //@ verify
    //@ ensures switch \result { case .success(let out): recipe.isValid && availableQuantity.isPositive && out.recipe.isValid && out.scaleFactor.isPositive && out.recipe.ingredients.count == recipe.ingredients.count && out.limitingQuantityInRecipeUnit != nil && out.limitingQuantityInRecipeUnit!.isPositive; case .failure: true }
    //@ ensures switch \result { case .success(let out): exists(k: int, 0 <= k && k < recipe.ingredients.count && recipe.ingredients[k].id == ingredientID && out.recipe.ingredients[k].quantity.numerator * out.limitingQuantityInRecipeUnit!.denominator == out.limitingQuantityInRecipeUnit!.numerator * out.recipe.ingredients[k].quantity.denominator); case .failure: true }
    //@ ensures switch \result { case .success(let out): forall(i: int, 0 <= i && i < recipe.ingredients.count ==> out.recipe.ingredients[i].quantity.numerator * recipe.ingredients[i].quantity.denominator * out.scaleFactor.denominator == recipe.ingredients[i].quantity.numerator * out.scaleFactor.numerator * out.recipe.ingredients[i].quantity.denominator); case .failure: true }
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
        var foundIndex = -1
        var i = 0
        while i < recipe.ingredients.count {
            //@ invariant 0 <= i && i <= recipe.ingredients.count
            //@ invariant foundIndex == -1 || (0 <= foundIndex && foundIndex < i && recipe.ingredients[foundIndex].id == ingredientID)
            //@ decreases recipe.ingredients.count - i
            if recipe.ingredients[i].id == ingredientID {
                foundIndex = i
                break
            }
            i += 1
        }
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

    //@ verify
    //@ ensures switch \result { case .success(let updated): recipe.isValid && updated.isValid && updated.ingredients.count == recipe.ingredients.count; case .failure: true }
    public static func convertIngredientUnit(
        _ recipe: Recipe,
        ingredientID: UUID,
        to targetUnit: CulinaryUnit
    ) throws(KitchenScaleError) -> Recipe {
        if !recipe.isValid {
            throw .invalidRecipe
        }
        var found = false
        var updatedList: [Ingredient] = []
        var i = 0
        while i < recipe.ingredients.count {
            //@ invariant 0 <= i && i <= recipe.ingredients.count
            //@ invariant updatedList.count == i
            //@ invariant forall(k: int, 0 <= k && k < i ==> updatedList[k].isValid)
            //@ decreases recipe.ingredients.count - i
            let item = recipe.ingredients[i]
            if item.id == ingredientID && !found {
                let convertedQty = try UnitConverter.convert(
                    item.quantity,
                    from: item.unit,
                    to: targetUnit,
                    gramsPerMl: item.gramsPerMl
                )
                updatedList.append(
                    Ingredient(
                        id: item.id,
                        name: item.name,
                        quantity: convertedQty,
                        unit: targetUnit,
                        gramsPerMl: item.gramsPerMl
                    )
                )
                found = true
            } else {
                updatedList.append(item)
            }
            i += 1
        }
        if !found {
            throw .ingredientNotFound
        }
        return Recipe(
            id: recipe.id,
            title: recipe.title,
            baseServings: recipe.baseServings,
            notes: recipe.notes,
            ingredients: updatedList
        )
    }

    //@ verify
    //@ requires fromIndex >= 0 && fromIndex < ingredients.count
    //@ requires toIndex >= 0 && toIndex < ingredients.count
    //@ ensures \result.count == ingredients.count
    //@ ensures perm(\result, ingredients)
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
