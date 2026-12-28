import Foundation
import XCTest
@testable import KitchenScaleCore

final class KitchenScaleCoreTests: XCTestCase {

    // MARK: - Module 1: Exact Rational Math & Overflow Safety

    func testRationalOneThirdTimesThreeExact() throws {
        let oneThird = try Rational.makePositive(1, 3)
        let three = try Rational.whole(3)
        let product = try oneThird.multiplying(three)
        XCTAssertEqual(product, Rational.one)
        XCTAssertEqual(product.numerator, 1)
        XCTAssertEqual(product.denominator, 1)
    }

    func testRationalCanonicalReductionAndEquality() throws {
        let a = try Rational.make(2, 4)
        let b = try Rational.make(1, 2)
        let c = try Rational.make(-3, -6)
        XCTAssertEqual(a, b)
        XCTAssertEqual(b, c)
        XCTAssertEqual(a.numerator, 1)
        XCTAssertEqual(a.denominator, 2)

        let zeroA = try Rational.make(0, 7)
        let zeroB = try Rational.make(0, -19)
        XCTAssertEqual(zeroA, Rational.zero)
        XCTAssertEqual(zeroB, Rational.zero)
        XCTAssertTrue(zeroA.isCanonical)
        XCTAssertTrue(zeroA.isNonNegative)
        XCTAssertFalse(zeroA.isPositive)

        let neg = try Rational.make(6, -8)
        XCTAssertEqual(neg.numerator, -3)
        XCTAssertEqual(neg.denominator, 4)
    }

    func testRationalValidationAndOverflowSafety() throws {
        XCTAssertThrowsError(try Rational.make(1, 0)) { error in
            XCTAssertEqual(error as? KitchenScaleError, .zeroDenominator)
        }
        XCTAssertThrowsError(try Rational.makePositive(0, 1)) { error in
            XCTAssertEqual(error as? KitchenScaleError, .nonPositiveQuantity)
        }
        XCTAssertThrowsError(try Rational.makePositive(-2, 3)) { error in
            XCTAssertEqual(error as? KitchenScaleError, .nonPositiveQuantity)
        }
        XCTAssertThrowsError(try Rational.make(Int.min, 1)) { error in
            XCTAssertEqual(error as? KitchenScaleError, .arithmeticOverflow)
        }
        XCTAssertThrowsError(try Rational.whole(Int.min)) { error in
            XCTAssertEqual(error as? KitchenScaleError, .arithmeticOverflow)
        }

        let huge = try Rational.whole(Rational.maxMagnitude)
        let two = try Rational.whole(2)
        XCTAssertThrowsError(try huge.multiplying(two)) { error in
            XCTAssertEqual(error as? KitchenScaleError, .arithmeticOverflow)
        }
        XCTAssertThrowsError(try huge.adding(Rational.one)) { error in
            XCTAssertEqual(error as? KitchenScaleError, .arithmeticOverflow)
        }
    }

    func testRationalMultiplyDivideAndAddSubtractRoundTrips() throws {
        let samples = [
            try Rational.makePositive(1, 3),
            try Rational.makePositive(3, 4),
            try Rational.makePositive(567, 20),
            try Rational.makePositive(2268, 5),
            try Rational.makePositive(127, 240),
        ]
        let factors = [
            try Rational.makePositive(3, 1),
            try Rational.makePositive(5, 7),
            try Rational.makePositive(17, 11),
        ]
        for q in samples {
            for f in factors {
                let scaled = try q.multiplying(f)
                let back = try scaled.dividing(by: f)
                XCTAssertEqual(back, q)

                let sum = try q.adding(f)
                let diff = try sum.subtracting(f)
                XCTAssertEqual(diff, q)
            }
        }
    }

    func testRationalCompareOverflowFreeAndZeroRegression() throws {
        let pos = try Rational.makePositive(1, 3)
        let neg = try Rational.make(-1, 3)
        let zero = Rational.zero

        // Regression test for positive-vs-zero sign case caught by LemmaSwift on Iteration 1
        XCTAssertEqual(pos.compare(to: zero), 1)
        XCTAssertEqual(zero.compare(to: pos), -1)
        XCTAssertEqual(neg.compare(to: zero), -1)
        XCTAssertEqual(zero.compare(to: neg), 1)
        XCTAssertEqual(zero.compare(to: zero), 0)
        XCTAssertEqual(neg.compare(to: pos), -1)
        XCTAssertEqual(pos.compare(to: neg), 1)

        // Large denominators whose cross-product exceeds Int64.max — still compares without overflow!
        let bigA = try Rational.makePositive(4_000_000_001, 5_000_000_003)
        let bigB = try Rational.makePositive(4_000_000_002, 5_000_000_003)
        XCTAssertEqual(bigA.compare(to: bigB), -1)
        XCTAssertEqual(bigB.compare(to: bigA), 1)
        XCTAssertEqual(bigA.compare(to: bigA), 0)
    }

    func testCulinaryFormattingAndParsing() throws {
        let fourThirds = try Rational.makePositive(4, 3)
        XCTAssertEqual(fourThirds.formatted(for: .cup), "1 1/3 cup")
        XCTAssertEqual(try Rational.makePositive(3, 4).formatted(for: .tsp), "3/4 tsp")
        XCTAssertEqual(try Rational.whole(180).formatted(for: .g), "180 g")
        XCTAssertEqual(try Rational.makePositive(25, 2).formatted(for: .g), "12.5 g")

        XCTAssertEqual(try Rational.parse("1 1/3"), fourThirds)
        XCTAssertEqual(try Rational.parse("3/4"), try Rational.makePositive(3, 4))
        XCTAssertEqual(try Rational.parse("12.5"), try Rational.makePositive(25, 2))
        XCTAssertEqual(try Rational.parse("180"), try Rational.whole(180))
    }

    // MARK: - Module 1.2: Units & Exact Conversions

    func testUnitConversionsExactFDARatiosAndReversibility() throws {
        let oneCup = try Rational.whole(1)
        XCTAssertEqual(try UnitConverter.convert(oneCup, from: .cup, to: .ml, gramsPerMl: nil), try Rational.whole(240))
        XCTAssertEqual(try UnitConverter.convert(oneCup, from: .cup, to: .tsp, gramsPerMl: nil), try Rational.whole(48))
        XCTAssertEqual(try UnitConverter.convert(oneCup, from: .cup, to: .tbsp, gramsPerMl: nil), try Rational.whole(16))
        XCTAssertEqual(try UnitConverter.convert(oneCup, from: .cup, to: .flOz, gramsPerMl: nil), try Rational.whole(8))

        let oneOz = try Rational.whole(1)
        XCTAssertEqual(try UnitConverter.convert(oneOz, from: .oz, to: .g, gramsPerMl: nil), try Rational.makePositive(567, 20))
        let oneLb = try Rational.whole(1)
        XCTAssertEqual(try UnitConverter.convert(oneLb, from: .lb, to: .oz, gramsPerMl: nil), try Rational.whole(16))
        XCTAssertEqual(try UnitConverter.convert(oneLb, from: .lb, to: .g, gramsPerMl: nil), try Rational.makePositive(2268, 5))

        // Cross-family with density: AP flour 120g/240ml = 1/2 g/ml
        let apFlourDensity = try Rational.makePositive(1, 2)
        let grams = try UnitConverter.convert(oneCup, from: .cup, to: .g, gramsPerMl: apFlourDensity)
        XCTAssertEqual(grams, try Rational.whole(120))
        let backToCup = try UnitConverter.convert(grams, from: .g, to: .cup, gramsPerMl: apFlourDensity)
        XCTAssertEqual(backToCup, oneCup)

        // Exhaustive reversibility across all compatible pairs
        let q = try Rational.makePositive(7, 6)
        let density = try Rational.makePositive(127, 240)
        for u1 in CulinaryUnit.allCases {
            for u2 in CulinaryUnit.allCases {
                if u1 != u2 && (u1 == .each || u2 == .each) {
                    XCTAssertThrowsError(try UnitConverter.convert(q, from: u1, to: u2, gramsPerMl: density)) { error in
                        XCTAssertEqual(error as? KitchenScaleError, .incompatibleUnits)
                    }
                } else {
                    let forward = try UnitConverter.convert(q, from: u1, to: u2, gramsPerMl: density)
                    let reverse = try UnitConverter.convert(forward, from: u2, to: u1, gramsPerMl: density)
                    XCTAssertEqual(reverse, q, "Reversibility failed for \(u1) <-> \(u2)")
                }
            }
        }

        // Cross-family missing density fails cleanly
        XCTAssertThrowsError(try UnitConverter.convert(oneCup, from: .cup, to: .g, gramsPerMl: nil)) { error in
            XCTAssertEqual(error as? KitchenScaleError, .missingDensity)
        }
        XCTAssertThrowsError(try UnitConverter.convert(oneCup, from: .cup, to: .g, gramsPerMl: Rational.zero)) { error in
            XCTAssertEqual(error as? KitchenScaleError, .nonPositiveDensity)
        }
    }

    // MARK: - Module 1.3: Recipe Scaling, Limiting Ingredient & Undo/Redo

    func testRecipeScalingByServingsRoundTripAndIdentity() throws {
        let recipes = StarterData.defaultRecipes()
        let cookies = recipes[3]
        XCTAssertTrue(cookies.isValid)

        let same = try RecipeEngine.scaleByServings(cookies, targetServings: cookies.baseServings)
        XCTAssertEqual(same, cookies)

        let scaled = try RecipeEngine.scaleByServings(cookies, targetServings: try Rational.whole(36))
        XCTAssertEqual(scaled.ingredients.count, cookies.ingredients.count)
        XCTAssertEqual(scaled.baseServings, try Rational.whole(36))

        let back = try RecipeEngine.scaleByServings(scaled, targetServings: cookies.baseServings)
        XCTAssertEqual(back, cookies)
    }

    func testRecipeScaleByLimitingIngredientExactnessAndCrossFamily() throws {
        let cookies = StarterData.defaultRecipes()[3]
        let flour = cookies.ingredients[0] // 2 1/4 cup AP flour, density 120/240 = 1/2 g/ml
        // User has 180 g of AP flour = 1.5 cups exactly (scale factor = (3/2) / (9/4) = 2/3)
        let result = try RecipeEngine.scaleByLimitingIngredient(
            cookies,
            ingredientID: flour.id,
            availableQuantity: try Rational.whole(180),
            availableUnit: .g
        )
        XCTAssertEqual(result.limitingQuantityInRecipeUnit, try Rational.makePositive(3, 2))
        XCTAssertEqual(result.scaleFactor, try Rational.makePositive(2, 3))
        XCTAssertEqual(result.recipe.ingredients[0].quantity, try Rational.makePositive(3, 2))
        // 24 cookies * 2/3 = 16 cookies exactly!
        XCTAssertEqual(result.recipe.baseServings, try Rational.whole(16))
        // Pairwise ratio preservation check: flour/sugar before == flour/sugar after
        let origRatio = try cookies.ingredients[0].quantity.dividing(by: cookies.ingredients[2].quantity)
        let scaledRatio = try result.recipe.ingredients[0].quantity.dividing(by: result.recipe.ingredients[2].quantity)
        XCTAssertEqual(origRatio, scaledRatio)

        // Unknown ingredient ID fails cleanly
        XCTAssertThrowsError(
            try RecipeEngine.scaleByLimitingIngredient(
                cookies,
                ingredientID: UUID(),
                availableQuantity: try Rational.whole(100),
                availableUnit: .g
            )
        ) { error in
            XCTAssertEqual(error as? KitchenScaleError, .ingredientNotFound)
        }
    }

    func testUndoHistoryLosslessRoundTrip() {
        var history = UndoHistory(initial: "v1")
        XCTAssertFalse(history.canUndo)
        XCTAssertFalse(history.canRedo)
        XCTAssertFalse(history.undo())
        XCTAssertFalse(history.redo())

        history.record("v2")
        history.record("v3")
        XCTAssertTrue(history.canUndo)
        XCTAssertFalse(history.canRedo)

        XCTAssertTrue(history.undo())
        XCTAssertEqual(history.present, "v2")
        XCTAssertTrue(history.canRedo)

        let snapshotBeforeRedo = history
        XCTAssertTrue(history.redo())
        XCTAssertEqual(history.present, "v3")
        XCTAssertTrue(history.undo())
        XCTAssertEqual(history, snapshotBeforeRedo)

        // New edit clears redo stack
        history.record("v2-branch")
        XCTAssertFalse(history.canRedo)
        XCTAssertEqual(history.future, [])
        XCTAssertTrue(history.undo())
        XCTAssertEqual(history.present, "v2")
    }

    // MARK: - Module 2: Baker's Math & Sourdough Formula Solver

    func testBakersMathMode1AndMode2ExactConsistencyAndInvariants() throws {
        let formula = StarterData.defaultBakersFormula() // 80/20, 75% hyd, 20% levain @ 100%, 2% salt, 0% enrichment
        let totalFlour = try Rational.whole(1000)

        let sol1 = try BakersMathSolver.solveFromTotalFlour(formula, totalFlourGrams: totalFlour)
        XCTAssertEqual(sol1.totalWater, try Rational.whole(750))
        XCTAssertEqual(sol1.levain, try Rational.whole(200))
        XCTAssertEqual(sol1.levainFlour, try Rational.whole(100))
        XCTAssertEqual(sol1.levainWater, try Rational.whole(100))
        XCTAssertEqual(sol1.addedFlour, try Rational.whole(900))
        XCTAssertEqual(sol1.addedFlours[0].grams, try Rational.whole(720))
        XCTAssertEqual(sol1.addedFlours[1].grams, try Rational.whole(180))
        XCTAssertEqual(sol1.addedWater, try Rational.whole(650))
        XCTAssertEqual(sol1.salt, try Rational.whole(20))
        XCTAssertEqual(sol1.enrichment, Rational.zero)
        XCTAssertEqual(sol1.totalDoughWeight, try Rational.whole(1770))

        // Mode 2 with totalDoughWeight = 1770g recovers Mode 1 identically!
        let sol2 = try BakersMathSolver.solveFromTotalDoughWeight(formula, targetDoughWeightGrams: sol1.totalDoughWeight)
        XCTAssertEqual(sol2, sol1)

        // Mode 2 with non-terminating decimal target (900g) preserves EXACT weight conservation & true hydration
        let target900 = try Rational.whole(900)
        let sol900 = try BakersMathSolver.solveFromTotalDoughWeight(formula, targetDoughWeightGrams: target900)
        XCTAssertEqual(sol900.totalDoughWeight, target900)

        let flourSum = try sol900.addedFlours[0].grams.adding(sol900.addedFlours[1].grams)
        let weightSum1 = try flourSum.adding(sol900.addedWater)
        let weightSum2 = try weightSum1.adding(sol900.levain)
        let weightSum3 = try weightSum2.adding(sol900.salt)
        let weightSum4 = try weightSum3.adding(sol900.enrichment)
        XCTAssertEqual(weightSum4, target900)

        let trueWater = try sol900.addedWater.adding(sol900.levainWater)
        let trueFlour = try flourSum.adding(sol900.levainFlour)
        let trueHydration = try trueWater.dividing(by: trueFlour)
        XCTAssertEqual(trueHydration, formula.targetHydration)

        // Export to Recipe produces valid recipe
        let exported = BakersMathSolver.exportToRecipe(
            sol1,
            recipeID: UUID(),
            notes: "Exported from test",
            baseServings: try Rational.whole(2),
            waterID: UUID(),
            levainID: UUID(),
            saltID: UUID(),
            enrichmentID: UUID()
        )
        XCTAssertTrue(exported.isValid)
        XCTAssertEqual(exported.ingredients.count, 5) // 2 flours + water + levain + salt (enrichment is 0 so omitted)
    }

    func testBakersMathImpossibleFormulasRejected() throws {
        // High levain (80%) @ 150% starter hydration -> levain water = 80% * 1.5 / 2.5 = 48% > 40% target hydration!
        let negativeWaterFormula = BakersFormula(
            title: "Impossible Low Hydration",
            flourBlend: [FlourComponent(id: UUID(), name: "Bread Flour", share: Rational.one)],
            targetHydration: try Rational.makePositive(40, 100),
            levainFraction: try Rational.makePositive(80, 100),
            starterHydration: try Rational.makePositive(150, 100),
            saltFraction: try Rational.makePositive(2, 100),
            enrichmentFraction: Rational.zero
        )
        XCTAssertThrowsError(try BakersMathSolver.solveFromTotalFlour(negativeWaterFormula, totalFlourGrams: try Rational.whole(500))) { error in
            XCTAssertEqual(error as? BakersMathError, .impossibleNegativeAddedWater)
        }
        XCTAssertThrowsError(try BakersMathSolver.solveFromTotalDoughWeight(negativeWaterFormula, targetDoughWeightGrams: try Rational.whole(900))) { error in
            XCTAssertEqual(error as? BakersMathError, .impossibleNegativeAddedWater)
        }

        // Levain flour > total flour: 250% levain @ 100% starter hydration -> 125% flour from levain!
        let negativeFlourFormula = BakersFormula(
            title: "Impossible Excess Levain",
            flourBlend: [FlourComponent(id: UUID(), name: "Bread Flour", share: Rational.one)],
            targetHydration: try Rational.makePositive(150, 100),
            levainFraction: try Rational.makePositive(250, 100),
            starterHydration: Rational.one,
            saltFraction: try Rational.makePositive(2, 100),
            enrichmentFraction: Rational.zero
        )
        XCTAssertThrowsError(try BakersMathSolver.solveFromTotalFlour(negativeFlourFormula, totalFlourGrams: try Rational.whole(500))) { error in
            XCTAssertEqual(error as? BakersMathError, .impossibleNegativeAddedFlour)
        }

        // Flour blend not summing to 100%
        let badBlend = BakersFormula(
            title: "Bad Blend",
            flourBlend: [FlourComponent(id: UUID(), name: "Bread Flour", share: try Rational.makePositive(80, 100))],
            targetHydration: try Rational.makePositive(70, 100),
            levainFraction: Rational.zero,
            starterHydration: Rational.one,
            saltFraction: try Rational.makePositive(2, 100),
            enrichmentFraction: Rational.zero
        )
        XCTAssertThrowsError(try BakersMathSolver.solveFromTotalFlour(badBlend, totalFlourGrams: try Rational.whole(500))) { error in
            XCTAssertEqual(error as? BakersMathError, .flourBlendMustSumToOneHundredPercent)
        }
    }

    // MARK: - Module 3: Backward Cooking Timeline, Oven Conflicts & Delay Ripple

    func testSundayRoastBackwardScheduleAndOvenTempConflict() throws {
        let sundayRoast = StarterData.defaultMealPlans()[0]
        let schedule = try TimelineScheduler.buildSchedule(sundayRoast)

        XCTAssertEqual(schedule.entries.count, sundayRoast.steps.count)
        XCTAssertEqual(schedule.projectedServeMinute, sundayRoast.targetServeMinute)

        // Verify all invariants directly
        for entry in schedule.entries {
            XCTAssertEqual(entry.endMinute - entry.startMinute, entry.step.durationMinutes)
            XCTAssertLessThanOrEqual(entry.endMinute, sundayRoast.targetServeMinute)
        }
        for i in 0..<schedule.entries.count {
            for j in 0..<schedule.entries.count where i != j {
                XCTAssertFalse(TimelineScheduler.hasTemperatureConflict(schedule.entries[i], schedule.entries[j]))
            }
        }
        // Check active oven count at every minute across the span
        let minStart = schedule.entries.map(\.startMinute).min() ?? 0
        for t in minStart...schedule.projectedServeMinute {
            let count = TimelineScheduler.activeOvenCountPrefix(schedule.entries, minute: t, count: schedule.entries.count)
            XCTAssertLessThanOrEqual(count, sundayRoast.ovenRackCapacity)
        }
    }

    func testOvernightSourdoughPreviousDayStartAndMinuteDecomposition() throws {
        let sourdoughSupper = StarterData.defaultMealPlans()[1]
        let schedule = try TimelineScheduler.buildSchedule(sourdoughSupper)
        let earliest = try XCTUnwrap(schedule.entries.map(\.startMinute).min())
        XCTAssertLessThan(earliest, 0, "Overnight cold proof + bulk ferment must start the previous day")

        let parts = TimelineScheduler.decomposeMinute(-120)
        XCTAssertEqual(parts.dayOffset, -1)
        XCTAssertEqual(parts.hour24, 22)
        XCTAssertEqual(parts.minuteOfHour, 0)
        XCTAssertEqual(TimelineScheduler.formatMinute(-120), "-1d 10:00 PM")
        XCTAssertEqual(TimelineScheduler.formatMinute(1140), "7:00 PM")
    }

    func testTimelineValidationAndCycleRejection() {
        let a = UUID()
        let b = UUID()
        let c = UUID()
        let cyclicPlan = MealPlan(
            id: UUID(),
            title: "Cyclic Dinner",
            targetServeMinute: 1140,
            ovenRackCapacity: 2,
            steps: [
                CookingStep(id: a, dishName: "A", title: "Step A", durationMinutes: 10, dependencies: [c], resource: .none),
                CookingStep(id: b, dishName: "B", title: "Step B", durationMinutes: 10, dependencies: [a], resource: .none),
                CookingStep(id: c, dishName: "C", title: "Step C", durationMinutes: 10, dependencies: [b], resource: .none),
            ]
        )
        XCTAssertThrowsError(try TimelineScheduler.buildSchedule(cyclicPlan)) { error in
            XCTAssertEqual(error as? TimelineError, .dependencyCycle)
        }

        let selfDepPlan = MealPlan(
            id: UUID(),
            title: "Self Dep",
            targetServeMinute: 1140,
            ovenRackCapacity: 1,
            steps: [
                CookingStep(id: a, dishName: "A", title: "Self", durationMinutes: 10, dependencies: [a], resource: .none)
            ]
        )
        XCTAssertThrowsError(try TimelineScheduler.buildSchedule(selfDepPlan)) { error in
            XCTAssertEqual(error as? TimelineError, .selfDependency)
        }
    }

    func testLiveDelayRipplePreservesCompletedAndInProgressAndInvariants() throws {
        let sundayRoast = StarterData.defaultMealPlans()[0]
        var schedule = try TimelineScheduler.buildSchedule(sundayRoast)

        let prepChickenID = sundayRoast.steps[0].id
        let roastChickenID = sundayRoast.steps[1].id
        let restChickenID = sundayRoast.steps[2].id

        // Mark prepChicken completed, roastChicken inProgress
        schedule = try TimelineScheduler.setStepStatus(schedule, stepID: prepChickenID, status: .completed)
        schedule = try TimelineScheduler.setStepStatus(schedule, stepID: roastChickenID, status: .inProgress)

        let prepBefore = try XCTUnwrap(schedule.entries.first { $0.id == prepChickenID })
        let roastBefore = try XCTUnwrap(schedule.entries.first { $0.id == roastChickenID })
        let serveBefore = schedule.projectedServeMinute

        // Delay completed step must fail
        XCTAssertThrowsError(try TimelineScheduler.delayStep(schedule, stepID: prepChickenID, extraMinutes: 5)) { error in
            XCTAssertEqual(error as? TimelineError, .cannotDelayCompletedStep)
        }

        // Delay in-progress roast chicken by +10 min
        let delayed = try TimelineScheduler.delayStep(schedule, stepID: roastChickenID, extraMinutes: 10)
        let prepAfter = try XCTUnwrap(delayed.entries.first { $0.id == prepChickenID })
        let roastAfter = try XCTUnwrap(delayed.entries.first { $0.id == roastChickenID })
        let restAfter = try XCTUnwrap(delayed.entries.first { $0.id == restChickenID })

        // Completed step never moved
        XCTAssertEqual(prepAfter.startMinute, prepBefore.startMinute)
        XCTAssertEqual(prepAfter.endMinute, prepBefore.endMinute)
        // In-progress step kept startMinute and extended endMinute by +10
        XCTAssertEqual(roastAfter.startMinute, roastBefore.startMinute)
        XCTAssertEqual(roastAfter.endMinute, roastBefore.endMinute + 10)
        // Dependent rest step rippled forward
        XCTAssertGreaterThanOrEqual(restAfter.startMinute, roastAfter.endMinute)
        // Projected serve time increased monotonically
        XCTAssertGreaterThanOrEqual(delayed.projectedServeMinute, serveBefore)

        // All oven temperature & capacity invariants still hold
        for i in 0..<delayed.entries.count {
            for j in 0..<delayed.entries.count where i != j {
                XCTAssertFalse(TimelineScheduler.hasTemperatureConflict(delayed.entries[i], delayed.entries[j]))
            }
        }
        let minStart = delayed.entries.map(\.startMinute).min() ?? 0
        for t in minStart...delayed.projectedServeMinute {
            let count = TimelineScheduler.activeOvenCountPrefix(delayed.entries, minute: t, count: delayed.entries.count)
            XCTAssertLessThanOrEqual(count, delayed.ovenRackCapacity)
        }
    }

    func testDelayStepOverflowRegressionCaughtBySwiftChecked() throws {
        // Regression test for the Int64 subtraction overflow in delayStep caught by LemmaSwift!
        let stepID = UUID()
        let badStep = CookingStep(id: stepID, dishName: "Bad", title: "Bad", durationMinutes: 10, dependencies: [], resource: .none)
        let corruptedSchedule = CookingSchedule(
            planID: UUID(),
            title: "Corrupted",
            targetServeMinute: 1140,
            projectedServeMinute: 1140,
            ovenRackCapacity: 1,
            entries: [
                ScheduledStep(id: stepID, step: badStep, startMinute: Int.min, endMinute: 10, status: .pending)
            ]
        )
        XCTAssertThrowsError(try TimelineScheduler.delayStep(corruptedSchedule, stepID: stepID, extraMinutes: 5)) { error in
            XCTAssertEqual(error as? TimelineError, .scheduleOverflow)
        }
    }
}
