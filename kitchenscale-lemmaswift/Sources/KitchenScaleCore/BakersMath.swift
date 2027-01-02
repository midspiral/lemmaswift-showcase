import Foundation

public struct FlourComponent: Equatable, Hashable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let name: String
    public let share: Rational

    public init(id: UUID, name: String, share: Rational) {
        self.id = id
        self.name = name
        self.share = share
    }
}

public struct BakersFormula: Equatable, Hashable, Codable, Sendable {
    public let title: String
    public let flourBlend: [FlourComponent]
    /// Exact fraction of total flour (e.g. 75% = 3/4). Must be > 0.
    public let targetHydration: Rational
    /// Exact fraction of total flour (e.g. 20% = 1/5). Must be >= 0.
    public let levainFraction: Rational
    /// Exact hydration of starter (e.g. 100% = 1/1). Must be > 0 when levainFraction > 0.
    public let starterHydration: Rational
    /// Exact fraction of total flour (e.g. 2% = 1/50). Must be >= 0.
    public let saltFraction: Rational
    /// Exact fraction of total flour (e.g. 5% = 1/20). Must be >= 0.
    public let enrichmentFraction: Rational

    public init(
        title: String,
        flourBlend: [FlourComponent],
        targetHydration: Rational,
        levainFraction: Rational,
        starterHydration: Rational,
        saltFraction: Rational,
        enrichmentFraction: Rational
    ) {
        self.title = title
        self.flourBlend = flourBlend
        self.targetHydration = targetHydration
        self.levainFraction = levainFraction
        self.starterHydration = starterHydration
        self.saltFraction = saltFraction
        self.enrichmentFraction = enrichmentFraction
    }
}

public struct WeightedFlour: Equatable, Hashable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let name: String
    public let share: Rational
    public let grams: Rational

    public init(id: UUID, name: String, share: Rational, grams: Rational) {
        self.id = id
        self.name = name
        self.share = share
        self.grams = grams
    }
}

public struct SolvedBakersFormula: Equatable, Hashable, Codable, Sendable {
    public let formula: BakersFormula
    public let totalFlour: Rational
    public let totalWater: Rational
    public let levain: Rational
    public let levainFlour: Rational
    public let levainWater: Rational
    public let addedFlour: Rational
    public let addedFlours: [WeightedFlour]
    public let addedWater: Rational
    public let salt: Rational
    public let enrichment: Rational
    public let totalDoughWeight: Rational

    public init(
        formula: BakersFormula,
        totalFlour: Rational,
        totalWater: Rational,
        levain: Rational,
        levainFlour: Rational,
        levainWater: Rational,
        addedFlour: Rational,
        addedFlours: [WeightedFlour],
        addedWater: Rational,
        salt: Rational,
        enrichment: Rational,
        totalDoughWeight: Rational
    ) {
        self.formula = formula
        self.totalFlour = totalFlour
        self.totalWater = totalWater
        self.levain = levain
        self.levainFlour = levainFlour
        self.levainWater = levainWater
        self.addedFlour = addedFlour
        self.addedFlours = addedFlours
        self.addedWater = addedWater
        self.salt = salt
        self.enrichment = enrichment
        self.totalDoughWeight = totalDoughWeight
    }
}

public enum BakersMathSolver {
    //@ contract Adds two canonical Rationals into their exact canonical sum, throwing BakersMathError.arithmeticOverflow on overflow.
    //@ verify
    //@ requires a.isCanonical && b.isCanonical
    //@ ensures switch \result { case .success(let r): r.isCanonical && r.numerator * a.denominator * b.denominator == (a.numerator * b.denominator + b.numerator * a.denominator) * r.denominator; case .failure(let e): e == .arithmeticOverflow }
    static func addBakers(_ a: Rational, _ b: Rational) throws(BakersMathError) -> Rational {
        do {
            return try a.adding(b)
        } catch {
            throw .arithmeticOverflow
        }
    }

    //@ contract Subtracts canonical b from canonical a into their exact canonical difference, throwing BakersMathError.arithmeticOverflow on overflow.
    //@ verify
    //@ requires a.isCanonical && b.isCanonical
    //@ ensures switch \result { case .success(let r): r.isCanonical && r.numerator * a.denominator * b.denominator == (a.numerator * b.denominator - b.numerator * a.denominator) * r.denominator; case .failure(let e): e == .arithmeticOverflow }
    static func subBakers(_ a: Rational, _ b: Rational) throws(BakersMathError) -> Rational {
        do {
            return try a.subtracting(b)
        } catch {
            throw .arithmeticOverflow
        }
    }

    //@ contract Multiplies two canonical Rationals into their exact canonical product, throwing BakersMathError.arithmeticOverflow on overflow.
    //@ verify
    //@ requires a.isCanonical && b.isCanonical
    //@ ensures switch \result { case .success(let r): r.isCanonical && r.numerator * a.denominator * b.denominator == a.numerator * b.numerator * r.denominator; case .failure(let e): e == .arithmeticOverflow }
    static func mulBakers(_ a: Rational, _ b: Rational) throws(BakersMathError) -> Rational {
        do {
            return try a.multiplying(b)
        } catch {
            throw .arithmeticOverflow
        }
    }

    //@ contract Divides canonical a by positive canonical b into their exact canonical quotient, throwing BakersMathError.arithmeticOverflow on overflow.
    //@ verify
    //@ requires a.isCanonical && b.isPositive
    //@ ensures switch \result { case .success(let r): r.isCanonical && r.numerator * a.denominator * b.numerator == a.numerator * b.denominator * r.denominator; case .failure(let e): e == .arithmeticOverflow }
    static func divBakers(_ a: Rational, _ b: Rational) throws(BakersMathError) -> Rational {
        do {
            return try a.dividing(by: b)
        } catch {
            throw .arithmeticOverflow
        }
    }

    /// Validates all Baker's Formula preconditions, including exact 100% flour blend sum.
    //@ contract On success, guarantees the formula has non-empty positive flour shares, positive targetHydration, non-negative levain/salt/enrichment, positive starterHydration when levain > 0, and returns Rational.one; may throw BakersMathError on validation failure or overflow.
    //@ verify
    //@ ensures switch \result { case .success(let shareSum): !formula.flourBlend.isEmpty && shareSum == Rational.one && formula.targetHydration.isPositive && formula.levainFraction.isNonNegative && (formula.levainFraction.numerator > 0 ==> formula.starterHydration.isPositive) && formula.saltFraction.isNonNegative && formula.enrichmentFraction.isNonNegative && forall(i: int, 0 <= i && i < formula.flourBlend.count ==> formula.flourBlend[i].share.isPositive); case .failure: true }
    public static func validateFormula(_ formula: BakersFormula) throws(BakersMathError) -> Rational {
        if formula.flourBlend.isEmpty {
            throw .emptyFlourBlend
        }
        if !formula.targetHydration.isPositive {
            throw .nonPositiveTargetHydration
        }
        if !formula.levainFraction.isNonNegative {
            throw .negativeLevainPercentage
        }
        if formula.levainFraction.numerator > 0 && !formula.starterHydration.isPositive {
            throw .nonPositiveStarterHydration
        }
        if !formula.saltFraction.isNonNegative {
            throw .negativeSaltPercentage
        }
        if !formula.enrichmentFraction.isNonNegative {
            throw .negativeEnrichmentPercentage
        }
        var shareSum = Rational.zero
        var i = 0
        while i < formula.flourBlend.count {
            //@ invariant 0 <= i && i <= formula.flourBlend.count
            //@ invariant shareSum.isNonNegative
            //@ invariant forall(k: int, 0 <= k && k < i ==> formula.flourBlend[k].share.isPositive)
            //@ decreases formula.flourBlend.count - i
            let comp = formula.flourBlend[i]
            if !comp.share.isPositive {
                throw .nonPositiveFlourShare
            }
            shareSum = try addBakers(shareSum, comp.share)
            i += 1
        }
        if shareSum != Rational.one {
            throw .flourBlendMustSumToOneHundredPercent
        }
        return shareSum
    }

    /// Mode 1: Solve all exact dough component weights from `totalFlourGrams > 0`.
    //@ contract Solves all exact non-negative dough component weights (water, levain split by starter hydration, added flour distributed across flourBlend shares, added water, salt, enrichment, and totalDoughWeight) from positive totalFlourGrams, or throws BakersMathError on invalid input, negative added flour/water, or overflow.
    //@ verify
    //@ ensures switch \result { case .success(let s): totalFlourGrams.isPositive && !formula.flourBlend.isEmpty && s.formula == formula && s.totalFlour == totalFlourGrams && s.totalWater.isPositive && s.levain.isNonNegative && s.levainFlour.isNonNegative && s.levainWater.isNonNegative && s.addedFlour.isNonNegative && s.addedWater.isNonNegative && s.salt.isNonNegative && s.enrichment.isNonNegative && s.totalDoughWeight.isPositive && s.addedFlours.count == formula.flourBlend.count; case .failure: true }
    //@ ensures switch \result { case .success(let s): s.totalWater.numerator * totalFlourGrams.denominator * formula.targetHydration.denominator == totalFlourGrams.numerator * formula.targetHydration.numerator * s.totalWater.denominator && s.levain.numerator * totalFlourGrams.denominator * formula.levainFraction.denominator == totalFlourGrams.numerator * formula.levainFraction.numerator * s.levain.denominator && s.salt.numerator * totalFlourGrams.denominator * formula.saltFraction.denominator == totalFlourGrams.numerator * formula.saltFraction.numerator * s.salt.denominator && s.enrichment.numerator * totalFlourGrams.denominator * formula.enrichmentFraction.denominator == totalFlourGrams.numerator * formula.enrichmentFraction.numerator * s.enrichment.denominator; case .failure: true }
    //@ ensures switch \result { case .success(let s): s.levainFlour.numerator * s.levainWater.denominator * s.levain.denominator + s.levainWater.numerator * s.levainFlour.denominator * s.levain.denominator == s.levain.numerator * s.levainFlour.denominator * s.levainWater.denominator && (s.levain.numerator > 0 ==> s.levainWater.numerator * s.levainFlour.denominator * formula.starterHydration.denominator == s.levainFlour.numerator * formula.starterHydration.numerator * s.levainWater.denominator); case .failure: true }
    //@ ensures switch \result { case .success(let s): s.addedFlour.numerator * totalFlourGrams.denominator * s.levainFlour.denominator == (totalFlourGrams.numerator * s.levainFlour.denominator - s.levainFlour.numerator * totalFlourGrams.denominator) * s.addedFlour.denominator && s.addedWater.numerator * s.totalWater.denominator * s.levainWater.denominator == (s.totalWater.numerator * s.levainWater.denominator - s.levainWater.numerator * s.totalWater.denominator) * s.addedWater.denominator; case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < formula.flourBlend.count ==> s.addedFlours[i].id == formula.flourBlend[i].id && s.addedFlours[i].name == formula.flourBlend[i].name && s.addedFlours[i].share == formula.flourBlend[i].share && s.addedFlours[i].grams.isNonNegative && s.addedFlours[i].grams.numerator * s.addedFlour.denominator * formula.flourBlend[i].share.denominator == s.addedFlour.numerator * formula.flourBlend[i].share.numerator * s.addedFlours[i].grams.denominator); case .failure: true }
    //@ ensures switch \result { case .success(let s): s.totalDoughWeight.numerator * totalFlourGrams.denominator * formula.targetHydration.denominator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator == totalFlourGrams.numerator * (formula.targetHydration.denominator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator + formula.targetHydration.numerator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator + formula.saltFraction.numerator * formula.targetHydration.denominator * formula.enrichmentFraction.denominator + formula.enrichmentFraction.numerator * formula.targetHydration.denominator * formula.saltFraction.denominator) * s.totalDoughWeight.denominator; case .failure: true }
    public static func solveFromTotalFlour(
        _ formula: BakersFormula,
        totalFlourGrams: Rational
    ) throws(BakersMathError) -> SolvedBakersFormula {
        if !totalFlourGrams.isPositive {
            throw .nonPositiveTargetWeight
        }
        let _ = try validateFormula(formula)
        let totalWater = try mulBakers(totalFlourGrams, formula.targetHydration)
        let levain = try mulBakers(totalFlourGrams, formula.levainFraction)
        let salt = try mulBakers(totalFlourGrams, formula.saltFraction)
        let enrichment = try mulBakers(totalFlourGrams, formula.enrichmentFraction)

        let levainFlour: Rational
        let levainWater: Rational
        if levain.numerator == 0 {
            levainFlour = Rational.zero
            levainWater = Rational.zero
        } else {
            let onePlusStarter = try addBakers(Rational.one, formula.starterHydration)
            levainFlour = try divBakers(levain, onePlusStarter)
            levainWater = try subBakers(levain, levainFlour)
        }

        let addedFlour = try subBakers(totalFlourGrams, levainFlour)
        if addedFlour.numerator < 0 {
            throw .impossibleNegativeAddedFlour
        }
        let addedWater = try subBakers(totalWater, levainWater)
        if addedWater.numerator < 0 {
            throw .impossibleNegativeAddedWater
        }

        var distributed: [WeightedFlour] = []
        var i = 0
        while i < formula.flourBlend.count {
            //@ invariant 0 <= i && i <= formula.flourBlend.count
            //@ invariant distributed.count == i
            //@ invariant forall(k: int, 0 <= k && k < i ==> distributed[k].id == formula.flourBlend[k].id && distributed[k].name == formula.flourBlend[k].name && distributed[k].share == formula.flourBlend[k].share && distributed[k].grams.isNonNegative && distributed[k].grams.numerator * addedFlour.denominator * formula.flourBlend[k].share.denominator == addedFlour.numerator * formula.flourBlend[k].share.numerator * distributed[k].grams.denominator)
            //@ decreases formula.flourBlend.count - i
            let comp = formula.flourBlend[i]
            let compGrams = try mulBakers(addedFlour, comp.share)
            distributed.append(
                WeightedFlour(
                    id: comp.id,
                    name: comp.name,
                    share: comp.share,
                    grams: compGrams
                )
            )
            i += 1
        }

        let fw = try addBakers(totalFlourGrams, totalWater)
        let fws = try addBakers(fw, salt)
        let totalDoughWeight = try addBakers(fws, enrichment)

        return SolvedBakersFormula(
            formula: formula,
            totalFlour: totalFlourGrams,
            totalWater: totalWater,
            levain: levain,
            levainFlour: levainFlour,
            levainWater: levainWater,
            addedFlour: addedFlour,
            addedFlours: distributed,
            addedWater: addedWater,
            salt: salt,
            enrichment: enrichment,
            totalDoughWeight: totalDoughWeight
        )
    }

    /// Mode 2: Solve all exact dough component weights from `targetDoughWeightGrams > 0`.
    //@ contract On success, solves all exact non-negative dough component weights (water, levain split by starter hydration, added flour distributed across flourBlend shares, added water, salt, enrichment) from positive targetDoughWeightGrams so that totalDoughWeight == targetDoughWeightGrams and totalFlour > 0; may throw BakersMathError on invalid input, negative added flour/water, or overflow.
    //@ verify
    //@ ensures switch \result { case .success(let s): targetDoughWeightGrams.isPositive && !formula.flourBlend.isEmpty && s.formula == formula && s.totalFlour.isPositive && s.totalWater.isPositive && s.levain.isNonNegative && s.levainFlour.isNonNegative && s.levainWater.isNonNegative && s.addedFlour.isNonNegative && s.addedWater.isNonNegative && s.salt.isNonNegative && s.enrichment.isNonNegative && s.totalDoughWeight == targetDoughWeightGrams && s.addedFlours.count == formula.flourBlend.count; case .failure: true }
    //@ ensures switch \result { case .success(let s): s.totalWater.numerator * s.totalFlour.denominator * formula.targetHydration.denominator == s.totalFlour.numerator * formula.targetHydration.numerator * s.totalWater.denominator && s.levain.numerator * s.totalFlour.denominator * formula.levainFraction.denominator == s.totalFlour.numerator * formula.levainFraction.numerator * s.levain.denominator && s.salt.numerator * s.totalFlour.denominator * formula.saltFraction.denominator == s.totalFlour.numerator * formula.saltFraction.numerator * s.salt.denominator && s.enrichment.numerator * s.totalFlour.denominator * formula.enrichmentFraction.denominator == s.totalFlour.numerator * formula.enrichmentFraction.numerator * s.enrichment.denominator; case .failure: true }
    //@ ensures switch \result { case .success(let s): s.levainFlour.numerator * s.levainWater.denominator * s.levain.denominator + s.levainWater.numerator * s.levainFlour.denominator * s.levain.denominator == s.levain.numerator * s.levainFlour.denominator * s.levainWater.denominator && (s.levain.numerator > 0 ==> s.levainWater.numerator * s.levainFlour.denominator * formula.starterHydration.denominator == s.levainFlour.numerator * formula.starterHydration.numerator * s.levainWater.denominator); case .failure: true }
    //@ ensures switch \result { case .success(let s): s.addedFlour.numerator * s.totalFlour.denominator * s.levainFlour.denominator == (s.totalFlour.numerator * s.levainFlour.denominator - s.levainFlour.numerator * s.totalFlour.denominator) * s.addedFlour.denominator && s.addedWater.numerator * s.totalWater.denominator * s.levainWater.denominator == (s.totalWater.numerator * s.levainWater.denominator - s.levainWater.numerator * s.totalWater.denominator) * s.addedWater.denominator; case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < formula.flourBlend.count ==> s.addedFlours[i].id == formula.flourBlend[i].id && s.addedFlours[i].name == formula.flourBlend[i].name && s.addedFlours[i].share == formula.flourBlend[i].share && s.addedFlours[i].grams.isNonNegative && s.addedFlours[i].grams.numerator * s.addedFlour.denominator * formula.flourBlend[i].share.denominator == s.addedFlour.numerator * formula.flourBlend[i].share.numerator * s.addedFlours[i].grams.denominator); case .failure: true }
    //@ ensures switch \result { case .success(let s): s.totalDoughWeight.numerator * s.totalFlour.denominator * formula.targetHydration.denominator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator == s.totalFlour.numerator * (formula.targetHydration.denominator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator + formula.targetHydration.numerator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator + formula.saltFraction.numerator * formula.targetHydration.denominator * formula.enrichmentFraction.denominator + formula.enrichmentFraction.numerator * formula.targetHydration.denominator * formula.saltFraction.denominator) * s.totalDoughWeight.denominator; case .failure: true }
    public static func solveFromTotalDoughWeight(
        _ formula: BakersFormula,
        targetDoughWeightGrams: Rational
    ) throws(BakersMathError) -> SolvedBakersFormula {
        if !targetDoughWeightGrams.isPositive {
            throw .nonPositiveTargetWeight
        }
        let _ = try validateFormula(formula)
        let m1 = try addBakers(Rational.one, formula.targetHydration)
        let m2 = try addBakers(m1, formula.saltFraction)
        let totalMultiplier = try addBakers(m2, formula.enrichmentFraction)
        let totalFlour = try divBakers(targetDoughWeightGrams, totalMultiplier)
        return try solveFromTotalFlour(formula, totalFlourGrams: totalFlour)
    }

    /// One-tap conversion of a solved baker's formula into a valid `Recipe` in the Recipe Library.
    //@ contract Exports a valid solved baker's formula with positive baseServings into a valid Recipe carrying recipeID, solved.formula.title, and baseServings.
    //@ verify
    //@ requires baseServings.isPositive
    //@ requires solved.addedFlours.count <= 1_000_000
    //@ requires solved.totalFlour.isPositive && solved.addedWater.isNonNegative && solved.levain.isNonNegative && solved.salt.isNonNegative && solved.enrichment.isNonNegative
    //@ requires forall(i: int, 0 <= i && i < solved.addedFlours.count ==> solved.addedFlours[i].grams.isNonNegative)
    //@ ensures \result.isValid
    //@ ensures \result.id == recipeID && \result.title == solved.formula.title && \result.baseServings == baseServings
    public static func exportToRecipe(
        _ solved: SolvedBakersFormula,
        recipeID: UUID,
        notes: String,
        baseServings: Rational,
        waterID: UUID,
        levainID: UUID,
        saltID: UUID,
        enrichmentID: UUID
    ) -> Recipe {
        var ingredients: [Ingredient] = []
        var i = 0
        while i < solved.addedFlours.count {
            //@ invariant 0 <= i && i <= solved.addedFlours.count
            //@ invariant ingredients.count <= i
            //@ invariant forall(k: int, 0 <= k && k < ingredients.count ==> ingredients[k].isValid)
            //@ decreases solved.addedFlours.count - i
            let flour = solved.addedFlours[i]
            if flour.grams.numerator > 0 {
                ingredients.append(
                    Ingredient(
                        id: flour.id,
                        name: flour.name,
                        quantity: flour.grams,
                        unit: .g,
                        gramsPerMl: nil
                    )
                )
            }
            i += 1
        }
        if solved.addedWater.numerator > 0 {
            ingredients.append(
                Ingredient(
                    id: waterID,
                    name: "Water",
                    quantity: solved.addedWater,
                    unit: .g,
                    gramsPerMl: Rational.one
                )
            )
        }
        if solved.levain.numerator > 0 {
            ingredients.append(
                Ingredient(
                    id: levainID,
                    name: "Active Levain",
                    quantity: solved.levain,
                    unit: .g,
                    gramsPerMl: nil
                )
            )
        }
        if solved.salt.numerator > 0 {
            ingredients.append(
                Ingredient(
                    id: saltID,
                    name: "Fine Sea Salt",
                    quantity: solved.salt,
                    unit: .g,
                    gramsPerMl: nil
                )
            )
        }
        if solved.enrichment.numerator > 0 {
            ingredients.append(
                Ingredient(
                    id: enrichmentID,
                    name: "Enrichment",
                    quantity: solved.enrichment,
                    unit: .g,
                    gramsPerMl: nil
                )
            )
        }
        return Recipe(
            id: recipeID,
            title: solved.formula.title,
            baseServings: baseServings,
            notes: notes,
            ingredients: ingredients
        )
    }
}
