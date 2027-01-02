# Guarantees: KitchenScaleCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **64** verified contracts: 64 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `BakersMathSolver.addBakers` | Adds two canonical Rationals into their exact canonical sum, throwing BakersMathError.arithmeticOverflow on overflow. | ✅ confirmed |
| `BakersMathSolver.subBakers` | Subtracts canonical b from canonical a into their exact canonical difference, throwing BakersMathError.arithmeticOverflow on overflow. | ✅ confirmed |
| `BakersMathSolver.mulBakers` | Multiplies two canonical Rationals into their exact canonical product, throwing BakersMathError.arithmeticOverflow on overflow. | ✅ confirmed |
| `BakersMathSolver.divBakers` | Divides canonical a by positive canonical b into their exact canonical quotient, throwing BakersMathError.arithmeticOverflow on overflow. | ✅ confirmed |
| `BakersMathSolver.validateFormula` | On success, guarantees the formula has non-empty positive flour shares, positive targetHydration, non-negative levain/salt/enrichment, positive starterHydration when levain > 0, and returns Rational.one; may throw BakersMathError on validation failure or overflow. | ✅ confirmed |
| `BakersMathSolver.solveFromTotalFlour` | Solves all exact non-negative dough component weights (water, levain split by starter hydration, added flour distributed across flourBlend shares, added water, salt, enrichment, and totalDoughWeight) from positive totalFlourGrams, or throws BakersMathError on invalid input, negative added flour/water, or overflow. | ✅ confirmed |
| `BakersMathSolver.solveFromTotalDoughWeight` | On success, solves all exact non-negative dough component weights (water, levain split by starter hydration, added flour distributed across flourBlend shares, added water, salt, enrichment) from positive targetDoughWeightGrams so that totalDoughWeight == targetDoughWeightGrams and totalFlour > 0; may throw BakersMathError on invalid input, negative added flour/water, or overflow. | ✅ confirmed |
| `BakersMathSolver.exportToRecipe` | Exports a valid solved baker's formula with positive baseServings into a valid Recipe carrying recipeID, solved.formula.title, and baseServings. | ✅ confirmed |
| `Rational.zero` | Returns the canonical non-negative rational zero (0/1). | ✅ confirmed |
| `Rational.one` | Returns the canonical positive rational one (1/1). | ✅ confirmed |
| `Rational.gcd` | Positivity contract for gcd: given non-negative integers a and b (not both zero), returns a strictly positive integer. | ✅ confirmed |
| `Rational.absSafe` | Returns the non-negative absolute value of x for x >= -Int.max (excluding Int.min). | ✅ confirmed |
| `Rational.isCanonical` | Returns true if and only if denominator > 0, numerator >= -Int.max, and gcd(|numerator|, denominator) == 1. | ✅ confirmed |
| `Rational.isPositive` | Returns true if and only if self is canonical and numerator > 0. | ✅ confirmed |
| `Rational.isNonNegative` | Returns true if and only if self is canonical and numerator >= 0. | ✅ confirmed |
| `Rational.checkedAdd` | Returns a + b when the sum lies in [-Int.max, Int.max], or nil if it overflows that range. | ✅ confirmed |
| `Rational.checkedMulNonNeg` | For non-negative a and b, returns a * b when it fits in 0...Int.max, or nil on overflow. | ✅ confirmed |
| `Rational.checkedMul` | For a and b >= -Int.max, returns a * b when it lies in [-Int.max, Int.max], or nil on overflow. | ✅ confirmed |
| `Rational.make` | Constructs the canonical Rational equal to numerator/denominator when denominator != 0 and both inputs are >= -Int.max; throws zeroDenominator when denominator == 0 or arithmeticOverflow when either input is Int.min. | ✅ confirmed |
| `Rational.makePositive` | Constructs a strictly positive canonical Rational equal to numerator/denominator when both inputs are >= -Int.max and have the same non-zero sign; throws zeroDenominator when denominator == 0, arithmeticOverflow when either input is Int.min, or nonPositiveQuantity when the ratio is <= 0. | ✅ confirmed |
| `Rational.whole` | Constructs the canonical Rational value/1 for any value >= -Int.max, throwing arithmeticOverflow when value is Int.min. | ✅ confirmed |
| `Rational.negated` | Returns the canonical negation (-numerator / denominator) of a canonical Rational. | ✅ confirmed |
| `Rational.reciprocal` | Returns the canonical reciprocal of a non-zero canonical Rational, or throws zeroDenominator when numerator == 0. | ✅ confirmed |
| `Rational.adding` | Adds two canonical Rationals into their exact canonical sum, throwing arithmeticOverflow if intermediate arithmetic overflows. | ✅ confirmed |
| `Rational.subtracting` | Subtracts canonical other from canonical self into their exact canonical difference, throwing arithmeticOverflow on overflow. | ✅ confirmed |
| `Rational.multiplying` | Multiplies two canonical Rationals into their exact canonical product, throwing arithmeticOverflow on overflow. | ✅ confirmed |
| `Rational.dividing` | Divides canonical self by canonical other into their exact canonical quotient, throwing zeroDenominator when other is zero or arithmeticOverflow on overflow when other is non-zero. | ✅ confirmed |
| `Rational.asPercentageFraction` | Divides a canonical percentage value by 100 into its exact canonical fraction, throwing arithmeticOverflow on overflow. | ✅ confirmed |
| `Rational.comparePositive` | Compares two positive fractions a/b and c/d without overflow, returning -1 if a/b < c/d, 0 if equal, and 1 if a/b > c/d. | ✅ confirmed |
| `Rational.compare` | Compares two canonical Rationals without overflow, returning -1 if self < other, 0 if equal, and 1 if self > other. | ✅ confirmed |
| `Rational.mixedFractionParts` | Decomposes a non-negative canonical Rational into (whole, remainderNumerator, denominator) with whole >= 0, 0 <= remainderNumerator < denominator, same denominator, and whole * denominator + remainderNumerator == numerator. | ✅ confirmed |
| `RecipeEngine.scaleByFactor` | Scales a valid recipe's baseServings and every ingredient quantity by positive factor while preserving recipe metadata and ingredient identity/units, or throws KitchenScaleError on invalid recipe, non-positive factor, or overflow. | ✅ confirmed |
| `RecipeEngine.scaleByServings` | Scales a valid recipe proportionally to positive targetServings (returning recipe unchanged when targetServings == baseServings) while preserving ingredient metadata, or throws KitchenScaleError on invalid input or overflow. | ✅ confirmed |
| `RecipeEngine.firstIngredientIndex` | Returns the smallest index >= start in ingredients whose id equals id, or -1 if no element in ingredients[start...] matches. | ✅ confirmed |
| `RecipeEngine.firstIngredient` | Returns the first ingredient in ingredients matching id (at firstIngredientIndex), or nil if none matches. | ✅ confirmed |
| `RecipeEngine.scaleByLimitingIngredient` | Scales a valid recipe so that the first ingredient matching ingredientID (firstIngredient) equals limitingQuantityInRecipeUnit (converted from positive availableQuantity/availableUnit into that ingredient's unit via exact unit conversion) and every ingredient scales by the same positive scaleFactor while preserving ingredient identity and units; may throw KitchenScaleError on failure. | ✅ confirmed |
| `RecipeEngine.convertIngredientUnit` | Converts the first ingredient matching ingredientID (at firstIngredientIndex / firstIngredient) in a valid recipe to targetUnit (using exact unit conversion and preserving id/name/gramsPerMl) while leaving all other ingredients and recipe metadata unchanged; may throw KitchenScaleError on invalid recipe, missing ingredient, incompatible unit, or overflow. | ✅ confirmed |
| `RecipeEngine.moveIngredient` | Moves the ingredient from valid fromIndex to valid toIndex, placing ingredients[fromIndex] at toIndex while preserving the relative order of all other ingredients and returning a same-length multiset permutation. | ✅ confirmed |
| `TimelineScheduler.activeOvenCountPrefix` | Bounds contract for activeOvenCountPrefix: for 0 <= count <= entries.count, returns an integer in 0...count. | ✅ confirmed |
| `TimelineScheduler.ovenStartBeforeCount` | Bounds contract for ovenStartBeforeCount: for 0 <= count <= entries.count, returns an integer in 0...count. | ✅ confirmed |
| `TimelineScheduler.ovenEndAfterCount` | Bounds contract for ovenEndAfterCount: for 0 <= count <= entries.count, returns an integer in 0...count. | ✅ confirmed |
| `TimelineScheduler.ovenOccupancyWithMaxStart` | Returns the active oven count at minute (matching activeOvenCountPrefix) and, when count > 0, sets hasMax to true with maxStart <= minute equal to the maximum startMinute among all active oven steps at minute. | ✅ confirmed |
| `TimelineScheduler.ovenOccupancyWithMinEnd` | Returns the active oven count at minute (matching activeOvenCountPrefix) and, when count > 0, sets hasMin to true with minEnd > minute equal to the minimum endMinute among all active oven steps at minute. | ✅ confirmed |
| `TimelineScheduler.findLatestValidOvenEnd` | Returns a valid endMinute in minBound...latestEnd for an oven step of length duration at tempF that avoids all different-temperature oven overlaps with existing steps and keeps active oven occupancy strictly below capacity at every minute in [end - duration, end). | ✅ confirmed |
| `TimelineScheduler.findEarliestValidOvenStart` | Returns a valid startMinute in earliestStart...maxBound for an oven step of length duration at tempF that avoids all different-temperature oven overlaps with existing steps and keeps active oven occupancy strictly below capacity at every minute in [start, start + duration). | ✅ confirmed |
| `TimelineScheduler.sortChronologically` | Sorts entries in non-decreasing order of startMinute, returning a same-length multiset permutation containing the exact same elements. | ✅ confirmed |
| `TimelineScheduler.buildSchedule` | On success, builds a CookingSchedule containing every step of plan.steps (via containsStepPrefix) and only steps from plan.steps (via containsPlanStepPrefix) as pending entries with unique IDs, exact positive durations, finishing at or before targetServeMinute, respecting DAG dependencies, avoiding oven temperature conflicts, and staying within ovenRackCapacity at every minute; may throw TimelineError on invalid plan or cycle. | ✅ confirmed |
| `TimelineScheduler.setStepStatus` | Updates the status of the step matching stepID to newStatus while preserving planID, title, scheduled times, metadata, and all other steps' statuses; throws unknownStep if and only if stepID is not present in schedule.entries. | ✅ confirmed |
| `TimelineScheduler.delayValidateAndBuildBase` | On success, validates schedule bounds, distinct step IDs, positive extraMinutes, and existence of a non-completed target stepID, returning base entries with only the target step's duration and endMinute extended by extraMinutes (preserving dishName, title, dependencies, resource, status, and all other entries); may throw TimelineError on invalid input. | ✅ confirmed |
| `TimelineScheduler.delayComputeForwardTopo` | On success, computes a forward topological permutation of indices 0..<baseEntries.count where every dependency present in baseEntries appears earlier than its dependent; may throw dependencyCycle if a cycle exists. | ✅ confirmed |
| `TimelineScheduler.containsStepIDPrefix` | Returns true if and only if some entry in the first count elements of entries has id equal to id. | ✅ confirmed |
| `TimelineScheduler.containsStepPrefix` | Returns true if and only if some entry in the first count elements of entries has step equal to step. | ✅ confirmed |
| `TimelineScheduler.containsPlanStepPrefix` | Returns true if and only if some element in the first count elements of steps equals step. | ✅ confirmed |
| `TimelineScheduler.delayPlaceFixedSteps` | On success, collects every non-pending (completed/inProgress) step from baseEntries into placed (in strictly increasing sourceIndices order, with maxEnd >= initialMaxEnd and >= every placed endMinute) while verifying no temperature conflicts and oven occupancy <= capacity; throws delayConflictsWithActiveStep on conflict. | ✅ confirmed |
| `TimelineScheduler.delayStep` | On success, delays an existing non-completed target stepID by extraMinutes > 0 (extending its duration by extraMinutes while keeping every other step's duration, dependencies, resource, and metadata identical) and ripple-shifts pending steps forward while keeping completed and non-delayed inProgress steps unmoved, preserving all step IDs and statuses, DAG precedence, oven temperature/rack constraints, and monotonic projectedServeMinute; may throw TimelineError on invalid input or conflict. | ✅ confirmed |
| `TimelineScheduler.decomposeMinute` | Decomposes minute in [-2_000_000_000, 2_000_000_000] into (dayOffset, hour24, minuteOfHour) with 0 <= hour24 < 24, 0 <= minuteOfHour < 60, and dayOffset*1440 + hour24*60 + minuteOfHour == minute. | ✅ confirmed |
| `UndoHistory.init` | Initializes an UndoHistory with present set to initial and empty past and future stacks. | ✅ confirmed |
| `UndoHistory.canUndo` | Returns true if and only if past is non-empty. | ✅ confirmed |
| `UndoHistory.canRedo` | Returns true if and only if future is non-empty. | ✅ confirmed |
| `UndoHistory.record` | Records next as present, clearing future and pushing the old present onto past (preserving prior past entries when under 10,000, or dropping the oldest excess entries to keep the last 9,999 plus old present capped at 10,000). | ✅ confirmed |
| `UndoHistory.undo` | Pops the most recent past state into present (preserving the remaining past prefix) and pushes old present onto future (preserving prior future entries when under 10,000, or keeping the newest 9,999 plus old present) returning true; leaves self unchanged and returns false when past is empty. | ✅ confirmed |
| `UndoHistory.redo` | Pops the most recent future state into present (preserving the remaining future prefix) and pushes old present onto past (preserving prior past entries when under 10,000, or keeping the newest 9,999 plus old present) returning true; leaves self unchanged and returns false when future is empty. | ✅ confirmed |
| `CulinaryUnit.baseFactor` | Returns a strictly positive canonical Rational conversion factor into this unit family's base unit. | ✅ confirmed |
| `UnitConverter.convert` | Converts a positive Rational quantity from `from` to `to` (identity when from == to, exact baseFactor ratio within the same non-count family, and using positive gramsPerMl density for volume <-> weight), throwing nonPositiveQuantity, incompatibleUnits, missingDensity, nonPositiveDensity, or (for valid cross-unit inputs) arithmeticOverflow. | ✅ confirmed |

## Confirmed Guarantees

**Adds two canonical Rationals into their exact canonical sum, throwing BakersMathError.arithmeticOverflow on overflow.** — `BakersMathSolver.addBakers`
```swift
static func addBakers(_ a: Rational, _ b: Rational) throws(BakersMathError) -> Rational
  requires a.isCanonical && b.isCanonical
  ensures switch \result { case .success(let r): r.isCanonical && r.numerator * a.denominator * b.denominator == (a.numerator * b.denominator + b.numerator * a.denominator) * r.denominator; case .failure(let e): e == .arithmeticOverflow }
```
- Back-translation: Adding two canonical rationals either returns their exact canonical sum or throws arithmeticOverflow.

**Subtracts canonical b from canonical a into their exact canonical difference, throwing BakersMathError.arithmeticOverflow on overflow.** — `BakersMathSolver.subBakers`
```swift
static func subBakers(_ a: Rational, _ b: Rational) throws(BakersMathError) -> Rational
  requires a.isCanonical && b.isCanonical
  ensures switch \result { case .success(let r): r.isCanonical && r.numerator * a.denominator * b.denominator == (a.numerator * b.denominator - b.numerator * a.denominator) * r.denominator; case .failure(let e): e == .arithmeticOverflow }
```
- Back-translation: Subtracting b from a either returns the exact canonical difference or throws arithmeticOverflow.

**Multiplies two canonical Rationals into their exact canonical product, throwing BakersMathError.arithmeticOverflow on overflow.** — `BakersMathSolver.mulBakers`
```swift
static func mulBakers(_ a: Rational, _ b: Rational) throws(BakersMathError) -> Rational
  requires a.isCanonical && b.isCanonical
  ensures switch \result { case .success(let r): r.isCanonical && r.numerator * a.denominator * b.denominator == a.numerator * b.numerator * r.denominator; case .failure(let e): e == .arithmeticOverflow }
```
- Back-translation: Multiplying two canonical rationals either returns the exact canonical product or throws arithmeticOverflow.

**Divides canonical a by positive canonical b into their exact canonical quotient, throwing BakersMathError.arithmeticOverflow on overflow.** — `BakersMathSolver.divBakers`
```swift
static func divBakers(_ a: Rational, _ b: Rational) throws(BakersMathError) -> Rational
  requires a.isCanonical && b.isPositive
  ensures switch \result { case .success(let r): r.isCanonical && r.numerator * a.denominator * b.numerator == a.numerator * b.denominator * r.denominator; case .failure(let e): e == .arithmeticOverflow }
```
- Back-translation: Dividing a canonical rational by a positive one either returns the exact canonical quotient or throws arithmeticOverflow. Negative or zero divisors are outside the contract.

**On success, guarantees the formula has non-empty positive flour shares, positive targetHydration, non-negative levain/salt/enrichment, positive starterHydration when levain > 0, and returns Rational.one; may throw BakersMathError on validation failure or overflow.** — `BakersMathSolver.validateFormula`
```swift
public static func validateFormula(_ formula: BakersFormula) throws(BakersMathError) -> Rational
  ensures switch \result { case .success(let shareSum): !formula.flourBlend.isEmpty && shareSum == Rational.one && formula.targetHydration.isPositive && formula.levainFraction.isNonNegative && (formula.levainFraction.numerator > 0 ==> formula.starterHydration.isPositive) && formula.saltFraction.isNonNegative && formula.enrichmentFraction.isNonNegative && forall(i: int, 0 <= i && i < formula.flourBlend.count ==> formula.flourBlend[i].share.isPositive); case .failure: true }
```
- Back-translation: A successful validation returns the value one and implies the listed sign conditions on the formula. Suspicious: nothing ties the returned shareSum to the flour shares, so the contract does not say the shares add up to one. It also permits rejecting valid formulas.

**Solves all exact non-negative dough component weights (water, levain split by starter hydration, added flour distributed across flourBlend shares, added water, salt, enrichment, and totalDoughWeight) from positive totalFlourGrams, or throws BakersMathError on invalid input, negative added flour/water, or overflow.** — `BakersMathSolver.solveFromTotalFlour`
```swift
public static func solveFromTotalFlour(
        _ formula: BakersFormula,
        totalFlourGrams: Rational
    ) throws(BakersMathError) -> SolvedBakersFormula
  ensures switch \result { case .success(let s): totalFlourGrams.isPositive && !formula.flourBlend.isEmpty && s.formula == formula && s.totalFlour == totalFlourGrams && s.totalWater.isPositive && s.levain.isNonNegative && s.levainFlour.isNonNegative && s.levainWater.isNonNegative && s.addedFlour.isNonNegative && s.addedWater.isNonNegative && s.salt.isNonNegative && s.enrichment.isNonNegative && s.totalDoughWeight.isPositive && s.addedFlours.count == formula.flourBlend.count; case .failure: true }
  ensures switch \result { case .success(let s): s.totalWater.numerator * totalFlourGrams.denominator * formula.targetHydration.denominator == totalFlourGrams.numerator * formula.targetHydration.numerator * s.totalWater.denominator && s.levain.numerator * totalFlourGrams.denominator * formula.levainFraction.denominator == totalFlourGrams.numerator * formula.levainFraction.numerator * s.levain.denominator && s.salt.numerator * totalFlourGrams.denominator * formula.saltFraction.denominator == totalFlourGrams.numerator * formula.saltFraction.numerator * s.salt.denominator && s.enrichment.numerator * totalFlourGrams.denominator * formula.enrichmentFraction.denominator == totalFlourGrams.numerator * formula.enrichmentFraction.numerator * s.enrichment.denominator; case .failure: true }
  ensures switch \result { case .success(let s): s.levainFlour.numerator * s.levainWater.denominator * s.levain.denominator + s.levainWater.numerator * s.levainFlour.denominator * s.levain.denominator == s.levain.numerator * s.levainFlour.denominator * s.levainWater.denominator && (s.levain.numerator > 0 ==> s.levainWater.numerator * s.levainFlour.denominator * formula.starterHydration.denominator == s.levainFlour.numerator * formula.starterHydration.numerator * s.levainWater.denominator); case .failure: true }
  ensures switch \result { case .success(let s): s.addedFlour.numerator * totalFlourGrams.denominator * s.levainFlour.denominator == (totalFlourGrams.numerator * s.levainFlour.denominator - s.levainFlour.numerator * totalFlourGrams.denominator) * s.addedFlour.denominator && s.addedWater.numerator * s.totalWater.denominator * s.levainWater.denominator == (s.totalWater.numerator * s.levainWater.denominator - s.levainWater.numerator * s.totalWater.denominator) * s.addedWater.denominator; case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < formula.flourBlend.count ==> s.addedFlours[i].id == formula.flourBlend[i].id && s.addedFlours[i].name == formula.flourBlend[i].name && s.addedFlours[i].share == formula.flourBlend[i].share && s.addedFlours[i].grams.isNonNegative && s.addedFlours[i].grams.numerator * s.addedFlour.denominator * formula.flourBlend[i].share.denominator == s.addedFlour.numerator * formula.flourBlend[i].share.numerator * s.addedFlours[i].grams.denominator); case .failure: true }
  ensures switch \result { case .success(let s): s.totalDoughWeight.numerator * totalFlourGrams.denominator * formula.targetHydration.denominator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator == totalFlourGrams.numerator * (formula.targetHydration.denominator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator + formula.targetHydration.numerator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator + formula.saltFraction.numerator * formula.targetHydration.denominator * formula.enrichmentFraction.denominator + formula.enrichmentFraction.numerator * formula.targetHydration.denominator * formula.saltFraction.denominator) * s.totalDoughWeight.denominator; case .failure: true }
```
- Back-translation: A successful solve from a total flour weight satisfies these baker's-percentage equations exactly. The contract does not say the shares sum to one, so it does not say the per-flour grams add up to the added flour. It also does not say when failure may occur.

**On success, solves all exact non-negative dough component weights (water, levain split by starter hydration, added flour distributed across flourBlend shares, added water, salt, enrichment) from positive targetDoughWeightGrams so that totalDoughWeight == targetDoughWeightGrams and totalFlour > 0; may throw BakersMathError on invalid input, negative added flour/water, or overflow.** — `BakersMathSolver.solveFromTotalDoughWeight`
```swift
public static func solveFromTotalDoughWeight(
        _ formula: BakersFormula,
        targetDoughWeightGrams: Rational
    ) throws(BakersMathError) -> SolvedBakersFormula
  ensures switch \result { case .success(let s): targetDoughWeightGrams.isPositive && !formula.flourBlend.isEmpty && s.formula == formula && s.totalFlour.isPositive && s.totalWater.isPositive && s.levain.isNonNegative && s.levainFlour.isNonNegative && s.levainWater.isNonNegative && s.addedFlour.isNonNegative && s.addedWater.isNonNegative && s.salt.isNonNegative && s.enrichment.isNonNegative && s.totalDoughWeight == targetDoughWeightGrams && s.addedFlours.count == formula.flourBlend.count; case .failure: true }
  ensures switch \result { case .success(let s): s.totalWater.numerator * s.totalFlour.denominator * formula.targetHydration.denominator == s.totalFlour.numerator * formula.targetHydration.numerator * s.totalWater.denominator && s.levain.numerator * s.totalFlour.denominator * formula.levainFraction.denominator == s.totalFlour.numerator * formula.levainFraction.numerator * s.levain.denominator && s.salt.numerator * s.totalFlour.denominator * formula.saltFraction.denominator == s.totalFlour.numerator * formula.saltFraction.numerator * s.salt.denominator && s.enrichment.numerator * s.totalFlour.denominator * formula.enrichmentFraction.denominator == s.totalFlour.numerator * formula.enrichmentFraction.numerator * s.enrichment.denominator; case .failure: true }
  ensures switch \result { case .success(let s): s.levainFlour.numerator * s.levainWater.denominator * s.levain.denominator + s.levainWater.numerator * s.levainFlour.denominator * s.levain.denominator == s.levain.numerator * s.levainFlour.denominator * s.levainWater.denominator && (s.levain.numerator > 0 ==> s.levainWater.numerator * s.levainFlour.denominator * formula.starterHydration.denominator == s.levainFlour.numerator * formula.starterHydration.numerator * s.levainWater.denominator); case .failure: true }
  ensures switch \result { case .success(let s): s.addedFlour.numerator * s.totalFlour.denominator * s.levainFlour.denominator == (s.totalFlour.numerator * s.levainFlour.denominator - s.levainFlour.numerator * s.totalFlour.denominator) * s.addedFlour.denominator && s.addedWater.numerator * s.totalWater.denominator * s.levainWater.denominator == (s.totalWater.numerator * s.levainWater.denominator - s.levainWater.numerator * s.totalWater.denominator) * s.addedWater.denominator; case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < formula.flourBlend.count ==> s.addedFlours[i].id == formula.flourBlend[i].id && s.addedFlours[i].name == formula.flourBlend[i].name && s.addedFlours[i].share == formula.flourBlend[i].share && s.addedFlours[i].grams.isNonNegative && s.addedFlours[i].grams.numerator * s.addedFlour.denominator * formula.flourBlend[i].share.denominator == s.addedFlour.numerator * formula.flourBlend[i].share.numerator * s.addedFlours[i].grams.denominator); case .failure: true }
  ensures switch \result { case .success(let s): s.totalDoughWeight.numerator * s.totalFlour.denominator * formula.targetHydration.denominator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator == s.totalFlour.numerator * (formula.targetHydration.denominator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator + formula.targetHydration.numerator * formula.saltFraction.denominator * formula.enrichmentFraction.denominator + formula.saltFraction.numerator * formula.targetHydration.denominator * formula.enrichmentFraction.denominator + formula.enrichmentFraction.numerator * formula.targetHydration.denominator * formula.saltFraction.denominator) * s.totalDoughWeight.denominator; case .failure: true }
```
- Back-translation: A successful solve from a target dough weight yields a breakdown that hits that weight exactly and satisfies the baker's-percentage equations. Failure is unconstrained, and no share-sum property is stated.

**Exports a valid solved baker's formula with positive baseServings into a valid Recipe carrying recipeID, solved.formula.title, and baseServings.** — `BakersMathSolver.exportToRecipe`
```swift
public static func exportToRecipe(
        _ solved: SolvedBakersFormula,
        recipeID: UUID,
        notes: String,
        baseServings: Rational,
        waterID: UUID,
        levainID: UUID,
        saltID: UUID,
        enrichmentID: UUID
    ) -> Recipe
  requires baseServings.isPositive
  requires solved.addedFlours.count <= 1_000_000
  requires solved.totalFlour.isPositive && solved.addedWater.isNonNegative && solved.levain.isNonNegative && solved.salt.isNonNegative && solved.enrichment.isNonNegative
  requires forall(i: int, 0 <= i && i < solved.addedFlours.count ==> solved.addedFlours[i].grams.isNonNegative)
  ensures \result.isValid
  ensures \result.id == recipeID && \result.title == solved.formula.title && \result.baseServings == baseServings
```
- Back-translation: Exporting produces a valid recipe with the requested id, title and base servings. Nothing is said about its ingredients, their quantities or ids, or its notes.

**Returns the canonical non-negative rational zero (0/1).** — `Rational.zero`
```swift
public static var zero: Rational
  ensures \result.isCanonical && \result.isNonNegative
  ensures \result.numerator == 0 && \result.denominator == 1
```
- Back-translation: Rational.zero is 0/1.

**Returns the canonical positive rational one (1/1).** — `Rational.one`
```swift
public static var one: Rational
  ensures \result.isCanonical && \result.isPositive
  ensures \result.numerator == 1 && \result.denominator == 1
```
- Back-translation: Rational.one is 1/1.

**Positivity contract for gcd: given non-negative integers a and b (not both zero), returns a strictly positive integer.** — `Rational.gcd`
```swift
public static func gcd(_ a: Int, _ b: Int) -> Int
  requires a >= 0 && b >= 0
  requires a > 0 || b > 0
  ensures \result > 0
```
- Back-translation: gcd returns a positive number. Suspicious given the name: it does not say the result divides a or b, or is the greatest common divisor. Returning 1 every time would satisfy it.

**Returns the non-negative absolute value of x for x >= -Int.max (excluding Int.min).** — `Rational.absSafe`
```swift
public static func absSafe(_ x: Int) -> Int
  requires x >= -9_223_372_036_854_775_807
  ensures \result >= 0
  ensures x >= 0 ==> \result == x
  ensures x < 0 ==> \result == -x
```
- Back-translation: absSafe returns the absolute value of x.

**Returns true if and only if denominator > 0, numerator >= -Int.max, and gcd(|numerator|, denominator) == 1.** — `Rational.isCanonical`
```swift
public var isCanonical: Bool
  ensures \result == (denominator > 0 && numerator >= -9_223_372_036_854_775_807 && Rational.gcd(Rational.absSafe(numerator), denominator) == 1)
```
- Back-translation: Defines canonical form. It is definitional, and it relies on gcd, whose own contract only guarantees a positive result.

**Returns true if and only if self is canonical and numerator > 0.** — `Rational.isPositive`
```swift
public var isPositive: Bool
  ensures \result == (isCanonical && numerator > 0)
```
- Back-translation: Definition of positive: canonical with a positive numerator.

**Returns true if and only if self is canonical and numerator >= 0.** — `Rational.isNonNegative`
```swift
public var isNonNegative: Bool
  ensures \result == (isCanonical && numerator >= 0)
```
- Back-translation: Definition of non-negative: canonical with a non-negative numerator.

**Returns a + b when the sum lies in [-Int.max, Int.max], or nil if it overflows that range.** — `Rational.checkedAdd`
```swift
public static func checkedAdd(_ a: Int, _ b: Int) -> Int?
  ensures switch \result { case .some(let v): v == a + b && v >= -9_223_372_036_854_775_807 && v <= 9_223_372_036_854_775_807; case .none: a + b < -9_223_372_036_854_775_807 || a + b > 9_223_372_036_854_775_807 }
```
- Back-translation: Checked addition returns the exact sum exactly when it fits the symmetric 64-bit range, and nil otherwise.

**For non-negative a and b, returns a * b when it fits in 0...Int.max, or nil on overflow.** — `Rational.checkedMulNonNeg`
```swift
public static func checkedMulNonNeg(_ a: Int, _ b: Int) -> Int?
  requires a >= 0 && b >= 0
  ensures switch \result { case .some(let v): v == a * b && v >= 0 && v <= 9_223_372_036_854_775_807; case .none: a * b > 9_223_372_036_854_775_807 }
```
- Back-translation: Checked multiplication of non-negatives returns the exact product exactly when it fits, and nil otherwise.

**For a and b >= -Int.max, returns a * b when it lies in [-Int.max, Int.max], or nil on overflow.** — `Rational.checkedMul`
```swift
public static func checkedMul(_ a: Int, _ b: Int) -> Int?
  requires a >= -9_223_372_036_854_775_807 && b >= -9_223_372_036_854_775_807
  ensures switch \result { case .some(let v): v == a * b && v >= -9_223_372_036_854_775_807 && v <= 9_223_372_036_854_775_807; case .none: a * b < -9_223_372_036_854_775_807 || a * b > 9_223_372_036_854_775_807 }
```
- Back-translation: Checked multiplication returns the exact product exactly when it fits the symmetric range, and nil otherwise.

**Constructs the canonical Rational equal to numerator/denominator when denominator != 0 and both inputs are >= -Int.max; throws zeroDenominator when denominator == 0 or arithmeticOverflow when either input is Int.min.** — `Rational.make`
```swift
public static func make(_ numerator: Int, _ denominator: Int) throws(KitchenScaleError) -> Rational
  ensures switch \result { case .success(let r): denominator != 0 && numerator >= -9_223_372_036_854_775_807 && denominator >= -9_223_372_036_854_775_807 && r.isCanonical && r.numerator * denominator == numerator * r.denominator; case .failure(let e): (denominator == 0 && e == .zeroDenominator) || (denominator != 0 && (numerator < -9_223_372_036_854_775_807 || denominator < -9_223_372_036_854_775_807) && e == .arithmeticOverflow) }
```
- Back-translation: make succeeds exactly for a non-zero denominator and in-range inputs, returning the canonical form of the fraction. Otherwise it throws the matching error.

**Constructs a strictly positive canonical Rational equal to numerator/denominator when both inputs are >= -Int.max and have the same non-zero sign; throws zeroDenominator when denominator == 0, arithmeticOverflow when either input is Int.min, or nonPositiveQuantity when the ratio is <= 0.** — `Rational.makePositive`
```swift
public static func makePositive(_ numerator: Int, _ denominator: Int) throws(KitchenScaleError) -> Rational
  ensures switch \result { case .success(let r): r.isPositive && denominator != 0 && numerator >= -9_223_372_036_854_775_807 && denominator >= -9_223_372_036_854_775_807 && r.numerator * denominator == numerator * r.denominator; case .failure(let e): (denominator == 0 && e == .zeroDenominator) || (denominator != 0 && (numerator < -9_223_372_036_854_775_807 || denominator < -9_223_372_036_854_775_807) && e == .arithmeticOverflow) || (denominator != 0 && numerator >= -9_223_372_036_854_775_807 && denominator >= -9_223_372_036_854_775_807 && ((numerator <= 0 && denominator > 0) || (numerator >= 0 && denominator < 0)) && e == .nonPositiveQuantity) }
```
- Back-translation: makePositive returns the canonical fraction only when it is strictly positive, and otherwise throws the error matching the reason.

**Constructs the canonical Rational value/1 for any value >= -Int.max, throwing arithmeticOverflow when value is Int.min.** — `Rational.whole`
```swift
public static func whole(_ value: Int) throws(KitchenScaleError) -> Rational
  ensures switch \result { case .success(let r): r.isCanonical && r.numerator == value && r.denominator == 1; case .failure(let e): value < -9_223_372_036_854_775_807 && e == .arithmeticOverflow }
```
- Back-translation: whole turns an in-range integer into value/1 and throws overflow only for out-of-range values.

**Returns the canonical negation (-numerator / denominator) of a canonical Rational.** — `Rational.negated`
```swift
public func negated() -> Rational
  requires isCanonical
  ensures \result.isCanonical
  ensures \result.numerator == -numerator && \result.denominator == denominator
```
- Back-translation: Negation flips the numerator's sign and preserves canonical form.

**Returns the canonical reciprocal of a non-zero canonical Rational, or throws zeroDenominator when numerator == 0.** — `Rational.reciprocal`
```swift
public func reciprocal() throws(KitchenScaleError) -> Rational
  requires isCanonical
  ensures switch \result { case .success(let r): numerator != 0 && r.isCanonical && r.numerator * numerator == r.denominator * denominator; case .failure(let e): numerator == 0 && e == .zeroDenominator }
```
- Back-translation: Reciprocal succeeds exactly for non-zero values, returning the canonical inverse, and throws zeroDenominator for zero.

**Adds two canonical Rationals into their exact canonical sum, throwing arithmeticOverflow if intermediate arithmetic overflows.** — `Rational.adding`
```swift
public func adding(_ other: Rational) throws(KitchenScaleError) -> Rational
  requires isCanonical && other.isCanonical
  ensures switch \result { case .success(let r): r.isCanonical && r.numerator * denominator * other.denominator == (numerator * other.denominator + other.numerator * denominator) * r.denominator; case .failure(let e): e == .arithmeticOverflow }
```
- Back-translation: adding returns the exact canonical sum or throws arithmeticOverflow.

**Subtracts canonical other from canonical self into their exact canonical difference, throwing arithmeticOverflow on overflow.** — `Rational.subtracting`
```swift
public func subtracting(_ other: Rational) throws(KitchenScaleError) -> Rational
  requires isCanonical && other.isCanonical
  ensures switch \result { case .success(let r): r.isCanonical && r.numerator * denominator * other.denominator == (numerator * other.denominator - other.numerator * denominator) * r.denominator; case .failure(let e): e == .arithmeticOverflow }
```
- Back-translation: subtracting returns the exact canonical difference or throws arithmeticOverflow.

**Multiplies two canonical Rationals into their exact canonical product, throwing arithmeticOverflow on overflow.** — `Rational.multiplying`
```swift
public func multiplying(_ other: Rational) throws(KitchenScaleError) -> Rational
  requires isCanonical && other.isCanonical
  ensures switch \result { case .success(let r): r.isCanonical && r.numerator * denominator * other.denominator == numerator * other.numerator * r.denominator; case .failure(let e): e == .arithmeticOverflow }
```
- Back-translation: multiplying returns the exact canonical product or throws arithmeticOverflow.

**Divides canonical self by canonical other into their exact canonical quotient, throwing zeroDenominator when other is zero or arithmeticOverflow on overflow when other is non-zero.** — `Rational.dividing`
```swift
public func dividing(by other: Rational) throws(KitchenScaleError) -> Rational
  requires isCanonical && other.isCanonical
  ensures switch \result { case .success(let r): other.numerator != 0 && r.isCanonical && r.numerator * denominator * other.numerator == numerator * other.denominator * r.denominator; case .failure(let e): (other.numerator == 0 && e == .zeroDenominator) || (other.numerator != 0 && e == .arithmeticOverflow) }
```
- Back-translation: dividing returns the exact canonical quotient for a non-zero divisor, or throws. A zero divisor always gives zeroDenominator. For non-zero divisors, when overflow may be thrown is not specified.

**Divides a canonical percentage value by 100 into its exact canonical fraction, throwing arithmeticOverflow on overflow.** — `Rational.asPercentageFraction`
```swift
public func asPercentageFraction() throws(KitchenScaleError) -> Rational
  requires isCanonical
  ensures switch \result { case .success(let r): r.isCanonical && r.numerator * denominator * 100 == numerator * r.denominator; case .failure(let e): e == .arithmeticOverflow }
```
- Back-translation: Converts a percentage to a fraction by dividing by 100, or throws arithmeticOverflow.

**Compares two positive fractions a/b and c/d without overflow, returning -1 if a/b < c/d, 0 if equal, and 1 if a/b > c/d.** — `Rational.comparePositive`
```swift
public static func comparePositive(_ a: Int, _ b: Int, _ c: Int, _ d: Int) -> Int
  requires a > 0 && b > 0 && c > 0 && d > 0
  ensures \result == -1 || \result == 0 || \result == 1
  ensures (\result == 0) <==> (a * d == c * b)
  ensures (\result < 0) <==> (a * d < c * b)
  ensures (\result > 0) <==> (a * d > c * b)
```
- Back-translation: comparePositive gives the sign of a/b compared with c/d for positive integers.

**Compares two canonical Rationals without overflow, returning -1 if self < other, 0 if equal, and 1 if self > other.** — `Rational.compare`
```swift
public func compare(to other: Rational) -> Int
  requires isCanonical && other.isCanonical
  ensures \result == -1 || \result == 0 || \result == 1
  ensures (\result == 0) <==> (numerator * other.denominator == other.numerator * denominator)
  ensures (\result < 0) <==> (numerator * other.denominator < other.numerator * denominator)
  ensures (\result > 0) <==> (numerator * other.denominator > other.numerator * denominator)
```
- Back-translation: compare returns the correct three-way ordering of two canonical rationals.

**Decomposes a non-negative canonical Rational into (whole, remainderNumerator, denominator) with whole >= 0, 0 <= remainderNumerator < denominator, same denominator, and whole * denominator + remainderNumerator == numerator.** — `Rational.mixedFractionParts`
```swift
public func mixedFractionParts() -> (whole: Int, remainderNumerator: Int, denominator: Int)
  requires isCanonical && numerator >= 0
  ensures \result.whole >= 0 && \result.remainderNumerator >= 0 && \result.remainderNumerator < \result.denominator
  ensures \result.denominator == denominator
  ensures \result.whole * \result.denominator + \result.remainderNumerator == numerator
```
- Back-translation: Splits a non-negative rational into its integer quotient and remainder over the same denominator.

**Scales a valid recipe's baseServings and every ingredient quantity by positive factor while preserving recipe metadata and ingredient identity/units, or throws KitchenScaleError on invalid recipe, non-positive factor, or overflow.** — `RecipeEngine.scaleByFactor`
```swift
public static func scaleByFactor(_ recipe: Recipe, factor: Rational) throws(KitchenScaleError) -> Recipe
  ensures switch \result { case .success(let scaled): recipe.isValid && factor.isPositive && scaled.isValid && scaled.id == recipe.id && scaled.title == recipe.title && scaled.notes == recipe.notes && scaled.ingredients.count == recipe.ingredients.count; case .failure: true }
  ensures switch \result { case .success(let scaled): scaled.baseServings.numerator * recipe.baseServings.denominator * factor.denominator == recipe.baseServings.numerator * factor.numerator * scaled.baseServings.denominator; case .failure: true }
  ensures switch \result { case .success(let scaled): forall(i: int, 0 <= i && i < recipe.ingredients.count ==> scaled.ingredients[i].id == recipe.ingredients[i].id && scaled.ingredients[i].name == recipe.ingredients[i].name && scaled.ingredients[i].unit == recipe.ingredients[i].unit && scaled.ingredients[i].gramsPerMl == recipe.ingredients[i].gramsPerMl && scaled.ingredients[i].quantity.numerator * recipe.ingredients[i].quantity.denominator * factor.denominator == recipe.ingredients[i].quantity.numerator * factor.numerator * scaled.ingredients[i].quantity.denominator); case .failure: true }
```
- Back-translation: A successful scaling multiplies base servings and every ingredient quantity by the factor and preserves the listed fields. Failure is unconstrained.

**Scales a valid recipe proportionally to positive targetServings (returning recipe unchanged when targetServings == baseServings) while preserving ingredient metadata, or throws KitchenScaleError on invalid input or overflow.** — `RecipeEngine.scaleByServings`
```swift
public static func scaleByServings(_ recipe: Recipe, targetServings: Rational) throws(KitchenScaleError) -> Recipe
  ensures switch \result { case .success(let scaled): recipe.isValid && targetServings.isPositive && scaled.isValid && (targetServings == recipe.baseServings ==> scaled == recipe) && scaled.ingredients.count == recipe.ingredients.count; case .failure: true }
  ensures switch \result { case .success(let scaled): scaled.baseServings.numerator * targetServings.denominator == targetServings.numerator * scaled.baseServings.denominator; case .failure: true }
  ensures switch \result { case .success(let scaled): forall(i: int, 0 <= i && i < recipe.ingredients.count ==> scaled.ingredients[i].id == recipe.ingredients[i].id && scaled.ingredients[i].name == recipe.ingredients[i].name && scaled.ingredients[i].unit == recipe.ingredients[i].unit && scaled.ingredients[i].gramsPerMl == recipe.ingredients[i].gramsPerMl && scaled.ingredients[i].quantity.numerator * recipe.ingredients[i].quantity.denominator * targetServings.denominator * recipe.baseServings.numerator == recipe.ingredients[i].quantity.numerator * targetServings.numerator * recipe.baseServings.denominator * scaled.ingredients[i].quantity.denominator); case .failure: true }
```
- Back-translation: A successful rescale to a target serving count scales all quantities proportionally. Unlike scaleByFactor, it does not state that the recipe's id, title or notes are preserved, except when the target equals the old servings.

**Returns the smallest index >= start in ingredients whose id equals id, or -1 if no element in ingredients[start...] matches.** — `RecipeEngine.firstIngredientIndex`
```swift
public static func firstIngredientIndex(_ ingredients: [Ingredient], id: UUID, from start: Int) -> Int
  requires 0 <= start && start <= ingredients.count
  ensures \result == -1 || (start <= \result && \result < ingredients.count && ingredients[\result].id == id)
  ensures \result == -1 ==> forall(j: int, start <= j && j < ingredients.count ==> ingredients[j].id != id)
  ensures \result >= 0 ==> forall(j: int, start <= j && j < \result ==> ingredients[j].id != id)
```
- Back-translation: Returns the first index at or after start with a matching id, or −1 if there is none.

**Returns the first ingredient in ingredients matching id (at firstIngredientIndex), or nil if none matches.** — `RecipeEngine.firstIngredient`
```swift
public static func firstIngredient(_ ingredients: [Ingredient], id: UUID) -> Ingredient?
  ensures switch \result { case .some(let item): RecipeEngine.firstIngredientIndex(ingredients, id: id, from: 0) >= 0 && item == ingredients[RecipeEngine.firstIngredientIndex(ingredients, id: id, from: 0)] && item.id == id; case .none: RecipeEngine.firstIngredientIndex(ingredients, id: id, from: 0) == -1 }
```
- Back-translation: Returns the first ingredient with the id, or nil when none exists.

**Scales a valid recipe so that the first ingredient matching ingredientID (firstIngredient) equals limitingQuantityInRecipeUnit (converted from positive availableQuantity/availableUnit into that ingredient's unit via exact unit conversion) and every ingredient scales by the same positive scaleFactor while preserving ingredient identity and units; may throw KitchenScaleError on failure.** — `RecipeEngine.scaleByLimitingIngredient`
```swift
public static func scaleByLimitingIngredient(
        _ recipe: Recipe,
        ingredientID: UUID,
        availableQuantity: Rational,
        availableUnit: CulinaryUnit
    ) throws(KitchenScaleError) -> ScaledRecipeResult
  ensures switch \result { case .success(let out): recipe.isValid && availableQuantity.isPositive && out.recipe.isValid && out.scaleFactor.isPositive && out.recipe.ingredients.count == recipe.ingredients.count && out.limitingQuantityInRecipeUnit != nil && out.limitingQuantityInRecipeUnit!.isPositive; case .failure: true }
  ensures switch \result { case .success(let out): RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0) >= 0 && out.recipe.ingredients[RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0)].quantity.numerator * out.limitingQuantityInRecipeUnit!.denominator == out.limitingQuantityInRecipeUnit!.numerator * out.recipe.ingredients[RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0)].quantity.denominator; case .failure: true }
  ensures switch \result { case .success(let out): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): (availableUnit != target.unit ==> availableUnit.family != .count && target.unit.family != .count) && (availableUnit == target.unit ==> out.limitingQuantityInRecipeUnit! == availableQuantity) && (availableUnit.family == target.unit.family && availableUnit != target.unit ==> out.limitingQuantityInRecipeUnit!.numerator * target.unit.baseFactor.numerator * availableQuantity.denominator * availableUnit.baseFactor.denominator == availableQuantity.numerator * availableUnit.baseFactor.numerator * out.limitingQuantityInRecipeUnit!.denominator * target.unit.baseFactor.denominator); case .none: false }; case .failure: true }
  ensures switch \result { case .success(let out): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): availableUnit.family == .volume && target.unit.family == .weight ==> target.gramsPerMl != nil && target.gramsPerMl!.isPositive && out.limitingQuantityInRecipeUnit!.numerator * target.unit.baseFactor.numerator * availableQuantity.denominator * availableUnit.baseFactor.denominator * target.gramsPerMl!.denominator == availableQuantity.numerator * availableUnit.baseFactor.numerator * target.gramsPerMl!.numerator * out.limitingQuantityInRecipeUnit!.denominator * target.unit.baseFactor.denominator; case .none: false }; case .failure: true }
  ensures switch \result { case .success(let out): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): availableUnit.family == .weight && target.unit.family == .volume ==> target.gramsPerMl != nil && target.gramsPerMl!.isPositive && out.limitingQuantityInRecipeUnit!.numerator * target.unit.baseFactor.numerator * target.gramsPerMl!.numerator * availableQuantity.denominator * availableUnit.baseFactor.denominator == availableQuantity.numerator * availableUnit.baseFactor.numerator * out.limitingQuantityInRecipeUnit!.denominator * target.unit.baseFactor.denominator * target.gramsPerMl!.denominator; case .none: false }; case .failure: true }
  ensures switch \result { case .success(let out): forall(i: int, 0 <= i && i < recipe.ingredients.count ==> out.recipe.ingredients[i].id == recipe.ingredients[i].id && out.recipe.ingredients[i].name == recipe.ingredients[i].name && out.recipe.ingredients[i].unit == recipe.ingredients[i].unit && out.recipe.ingredients[i].gramsPerMl == recipe.ingredients[i].gramsPerMl && out.recipe.ingredients[i].quantity.numerator * recipe.ingredients[i].quantity.denominator * out.scaleFactor.denominator == recipe.ingredients[i].quantity.numerator * out.scaleFactor.numerator * out.recipe.ingredients[i].quantity.denominator); case .failure: true }
```
- Back-translation: A successful limiting-ingredient scale converts the available amount into the ingredient's unit, makes the first matching ingredient exactly that amount, and scales all ingredients by one common factor. Preservation of recipe id, title, notes or base servings is not stated, and failure is unconstrained.

**Converts the first ingredient matching ingredientID (at firstIngredientIndex / firstIngredient) in a valid recipe to targetUnit (using exact unit conversion and preserving id/name/gramsPerMl) while leaving all other ingredients and recipe metadata unchanged; may throw KitchenScaleError on invalid recipe, missing ingredient, incompatible unit, or overflow.** — `RecipeEngine.convertIngredientUnit`
```swift
public static func convertIngredientUnit(
        _ recipe: Recipe,
        ingredientID: UUID,
        to targetUnit: CulinaryUnit
    ) throws(KitchenScaleError) -> Recipe
  ensures switch \result { case .success(let updated): recipe.isValid && updated.isValid && updated.id == recipe.id && updated.title == recipe.title && updated.baseServings == recipe.baseServings && updated.notes == recipe.notes && updated.ingredients.count == recipe.ingredients.count && RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0) >= 0; case .failure: true }
  ensures switch \result { case .success(let updated): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): switch RecipeEngine.firstIngredient(updated.ingredients, id: ingredientID) { case .some(let after): after.id == target.id && after.name == target.name && after.unit == targetUnit && after.gramsPerMl == target.gramsPerMl && (target.unit != targetUnit ==> target.unit.family != .count && targetUnit.family != .count) && (target.unit == targetUnit ==> after.quantity == target.quantity) && (target.unit.family == targetUnit.family && target.unit != targetUnit ==> after.quantity.numerator * targetUnit.baseFactor.numerator * target.quantity.denominator * target.unit.baseFactor.denominator == target.quantity.numerator * target.unit.baseFactor.numerator * after.quantity.denominator * targetUnit.baseFactor.denominator); case .none: false }; case .none: false }; case .failure: true }
  ensures switch \result { case .success(let updated): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): switch RecipeEngine.firstIngredient(updated.ingredients, id: ingredientID) { case .some(let after): target.unit.family == .volume && targetUnit.family == .weight ==> target.gramsPerMl != nil && target.gramsPerMl!.isPositive && after.quantity.numerator * targetUnit.baseFactor.numerator * target.quantity.denominator * target.unit.baseFactor.denominator * target.gramsPerMl!.denominator == target.quantity.numerator * target.unit.baseFactor.numerator * target.gramsPerMl!.numerator * after.quantity.denominator * targetUnit.baseFactor.denominator; case .none: false }; case .none: false }; case .failure: true }
  ensures switch \result { case .success(let updated): switch RecipeEngine.firstIngredient(recipe.ingredients, id: ingredientID) { case .some(let target): switch RecipeEngine.firstIngredient(updated.ingredients, id: ingredientID) { case .some(let after): target.unit.family == .weight && targetUnit.family == .volume ==> target.gramsPerMl != nil && target.gramsPerMl!.isPositive && after.quantity.numerator * targetUnit.baseFactor.numerator * target.gramsPerMl!.numerator * target.quantity.denominator * target.unit.baseFactor.denominator == target.quantity.numerator * target.unit.baseFactor.numerator * after.quantity.denominator * targetUnit.baseFactor.denominator * target.gramsPerMl!.denominator; case .none: false }; case .none: false }; case .failure: true }
  ensures switch \result { case .success(let updated): forall(j: int, 0 <= j && j < recipe.ingredients.count && j != RecipeEngine.firstIngredientIndex(recipe.ingredients, id: ingredientID, from: 0) ==> updated.ingredients[j] == recipe.ingredients[j]); case .failure: true }
```
- Back-translation: A successful unit conversion changes the unit and quantity of the targeted ingredient exactly and leaves all other ingredients and the listed recipe fields unchanged.

**Moves the ingredient from valid fromIndex to valid toIndex, placing ingredients[fromIndex] at toIndex while preserving the relative order of all other ingredients and returning a same-length multiset permutation.** — `RecipeEngine.moveIngredient`
```swift
public static func moveIngredient(_ ingredients: [Ingredient], from fromIndex: Int, to toIndex: Int) -> [Ingredient]
  requires fromIndex >= 0 && fromIndex < ingredients.count
  requires toIndex >= 0 && toIndex < ingredients.count
  ensures \result.count == ingredients.count
  ensures perm(\result, ingredients)
  ensures \result[toIndex] == ingredients[fromIndex]
  ensures fromIndex == toIndex ==> \result == ingredients
  ensures fromIndex < toIndex ==> (forall(k: int, 0 <= k && k < fromIndex ==> \result[k] == ingredients[k]) && forall(k: int, fromIndex <= k && k < toIndex ==> \result[k] == ingredients[k + 1]) && forall(k: int, toIndex < k && k < ingredients.count ==> \result[k] == ingredients[k]))
  ensures fromIndex > toIndex ==> (forall(k: int, 0 <= k && k < toIndex ==> \result[k] == ingredients[k]) && forall(k: int, toIndex < k && k <= fromIndex ==> \result[k] == ingredients[k - 1]) && forall(k: int, fromIndex < k && k < ingredients.count ==> \result[k] == ingredients[k]))
```
- Back-translation: Moves one ingredient to a new position while keeping the relative order of the others.

**Bounds contract for activeOvenCountPrefix: for 0 <= count <= entries.count, returns an integer in 0...count.** — `TimelineScheduler.activeOvenCountPrefix`
```swift
public static func activeOvenCountPrefix(_ entries: [ScheduledStep], minute: Int, count: Int) -> Int
  requires 0 <= count && count <= entries.count
  ensures \result >= 0 && \result <= count
```
- Back-translation: Returns a number in [0, count]. The contract says nothing about oven use or the minute, so always returning 0 would satisfy it. Other contracts use this function to express oven capacity, and their meaning depends on its body.

**Bounds contract for ovenStartBeforeCount: for 0 <= count <= entries.count, returns an integer in 0...count.** — `TimelineScheduler.ovenStartBeforeCount`
```swift
public static func ovenStartBeforeCount(_ entries: [ScheduledStep], bound: Int, count: Int) -> Int
  requires 0 <= count && count <= entries.count
  ensures \result >= 0 && \result <= count
```
- Back-translation: Returns a number in [0, count]; nothing relates it to start times or the bound.

**Bounds contract for ovenEndAfterCount: for 0 <= count <= entries.count, returns an integer in 0...count.** — `TimelineScheduler.ovenEndAfterCount`
```swift
public static func ovenEndAfterCount(_ entries: [ScheduledStep], bound: Int, count: Int) -> Int
  requires 0 <= count && count <= entries.count
  ensures \result >= 0 && \result <= count
```
- Back-translation: Returns a number in [0, count]; nothing relates it to end times or the bound.

**Returns the active oven count at minute (matching activeOvenCountPrefix) and, when count > 0, sets hasMax to true with maxStart <= minute equal to the maximum startMinute among all active oven steps at minute.** — `TimelineScheduler.ovenOccupancyWithMaxStart`
```swift
static func ovenOccupancyWithMaxStart(
        _ entries: [ScheduledStep],
        at minute: Int
    ) -> (count: Int, hasMax: Bool, maxStart: Int)
  ensures \result.count == activeOvenCountPrefix(entries, minute: minute, count: entries.count)
  ensures \result.count > 0 ==> (\result.hasMax && \result.maxStart <= minute && exists(k: int, 0 <= k && k < entries.count && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute && entries[k].startMinute == \result.maxStart) && forall(k: int, 0 <= k && k < entries.count && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute ==> entries[k].startMinute <= \result.maxStart))
```
- Back-translation: Reports the active oven count and, when it is positive, the latest start among the active oven steps.

**Returns the active oven count at minute (matching activeOvenCountPrefix) and, when count > 0, sets hasMin to true with minEnd > minute equal to the minimum endMinute among all active oven steps at minute.** — `TimelineScheduler.ovenOccupancyWithMinEnd`
```swift
static func ovenOccupancyWithMinEnd(
        _ entries: [ScheduledStep],
        at minute: Int
    ) -> (count: Int, hasMin: Bool, minEnd: Int)
  ensures \result.count == activeOvenCountPrefix(entries, minute: minute, count: entries.count)
  ensures \result.count > 0 ==> (\result.hasMin && \result.minEnd > minute && exists(k: int, 0 <= k && k < entries.count && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute && entries[k].endMinute == \result.minEnd) && forall(k: int, 0 <= k && k < entries.count && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute ==> \result.minEnd <= entries[k].endMinute))
```
- Back-translation: Reports the active oven count and, when it is positive, the earliest end among the active oven steps.

**Returns a valid endMinute in minBound...latestEnd for an oven step of length duration at tempF that avoids all different-temperature oven overlaps with existing steps and keeps active oven occupancy strictly below capacity at every minute in [end - duration, end).** — `TimelineScheduler.findLatestValidOvenEnd`
```swift
static func findLatestValidOvenEnd(
        existing: [ScheduledStep],
        duration: Int,
        tempF: Int,
        latestEnd: Int,
        capacity: Int,
        minBound: Int
    ) -> Int
  requires capacity >= 1 && duration > 0 && duration <= 1_000_000_000 && tempF > 0
  requires minBound >= -2_000_000_000 && minBound <= latestEnd && latestEnd <= 1_000_000_000
  requires forall(i: int, 0 <= i && i < existing.count ==> existing[i].startMinute >= minBound && existing[i].startMinute < existing[i].endMinute)
  ensures minBound <= \result && \result <= latestEnd
  ensures forall(i: int, 0 <= i && i < existing.count ==> !(usesOven(existing[i].step.resource) && ovenTemp(existing[i].step.resource) != tempF && intervalsOverlap(\result - duration, \result, existing[i].startMinute, existing[i].endMinute)))
  ensures forall(t: int, \result - duration <= t && t < \result ==> activeOvenCountPrefix(existing, minute: t, count: existing.count) < capacity)
```
- Back-translation: Returns some feasible oven end time in range. Suspicious given the name: nothing says it is the latest such time. Because no existing entry starts before minBound, returning minBound every time would apparently satisfy the contract. The window may start before minBound.

**Returns a valid startMinute in earliestStart...maxBound for an oven step of length duration at tempF that avoids all different-temperature oven overlaps with existing steps and keeps active oven occupancy strictly below capacity at every minute in [start, start + duration).** — `TimelineScheduler.findEarliestValidOvenStart`
```swift
static func findEarliestValidOvenStart(
        existing: [ScheduledStep],
        duration: Int,
        tempF: Int,
        earliestStart: Int,
        capacity: Int,
        maxBound: Int
    ) -> Int
  requires capacity >= 1 && duration > 0 && duration <= 1_000_000_000 && tempF > 0
  requires earliestStart >= -3_000_000_000 && earliestStart <= maxBound && maxBound <= 3_000_000_000
  requires forall(i: int, 0 <= i && i < existing.count ==> existing[i].startMinute < existing[i].endMinute && existing[i].endMinute <= maxBound)
  ensures earliestStart <= \result && \result <= maxBound
  ensures forall(i: int, 0 <= i && i < existing.count ==> !(usesOven(existing[i].step.resource) && ovenTemp(existing[i].step.resource) != tempF && intervalsOverlap(\result, \result + duration, existing[i].startMinute, existing[i].endMinute)))
  ensures forall(t: int, \result <= t && t < \result + duration ==> activeOvenCountPrefix(existing, minute: t, count: existing.count) < capacity)
```
- Back-translation: Returns some feasible oven start time in range. Suspicious given the name: nothing says it is the earliest. Because every existing entry ends by maxBound, returning maxBound every time would apparently satisfy the contract.

**Sorts entries in non-decreasing order of startMinute, returning a same-length multiset permutation containing the exact same elements.** — `TimelineScheduler.sortChronologically`
```swift
static func sortChronologically(_ entries: [ScheduledStep]) -> [ScheduledStep]
  ensures \result.count == entries.count
  ensures perm(\result, entries)
  ensures forall(i: int, 0 <= i && i < \result.count ==> exists(j: int, 0 <= j && j < entries.count && \result[i] == entries[j]))
  ensures forall(j: int, 0 <= j && j < entries.count ==> exists(i: int, 0 <= i && i < \result.count && \result[i] == entries[j]))
  ensures forall(i: int, 0 <= i && i + 1 < \result.count ==> \result[i].startMinute <= \result[i + 1].startMinute)
```
- Back-translation: Sorts entries by start time without adding, dropping or altering any. Stability and tie order are not specified. The two membership clauses are implied by the permutation clause.

**On success, builds a CookingSchedule containing every step of plan.steps (via containsStepPrefix) and only steps from plan.steps (via containsPlanStepPrefix) as pending entries with unique IDs, exact positive durations, finishing at or before targetServeMinute, respecting DAG dependencies, avoiding oven temperature conflicts, and staying within ovenRackCapacity at every minute; may throw TimelineError on invalid plan or cycle.** — `TimelineScheduler.buildSchedule`
```swift
public static func buildSchedule(_ plan: MealPlan) throws(TimelineError) -> CookingSchedule
  ensures switch \result { case .success(let s): plan.ovenRackCapacity >= 1 && s.planID == plan.id && s.title == plan.title && s.targetServeMinute == plan.targetServeMinute && s.projectedServeMinute == plan.targetServeMinute && s.ovenRackCapacity == plan.ovenRackCapacity && s.entries.count == plan.steps.count; case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < s.entries.count ==> containsPlanStepPrefix(plan.steps, step: s.entries[i].step, count: plan.steps.count)) && forall(j: int, 0 <= j && j < plan.steps.count ==> containsStepPrefix(s.entries, step: plan.steps[j], count: s.entries.count)); case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < s.entries.count ==> s.entries[i].id == s.entries[i].step.id && s.entries[i].endMinute - s.entries[i].startMinute == s.entries[i].step.durationMinutes && s.entries[i].step.durationMinutes > 0 && s.entries[i].endMinute <= plan.targetServeMinute && s.entries[i].status == .pending); case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && i != j ==> s.entries[i].id != s.entries[j].id)); case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && s.entries[i].step.dependencies.contains(s.entries[j].id) ==> s.entries[j].endMinute <= s.entries[i].startMinute)); case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && i != j ==> !hasTemperatureConflict(s.entries[i], s.entries[j]))); case .failure: true }
  ensures switch \result { case .success(let s): forall(t: int, -9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807 ==> activeOvenCountPrefix(s.entries, minute: t, count: s.entries.count) <= plan.ovenRackCapacity); case .failure: true }
```
- Back-translation: Any successfully built schedule covers the plan's steps and respects the deadline, the listed dependencies, oven temperature and capacity. It does not promise that a schedule is found when one exists, or that start times are optimal. Dependency ids with no matching entry are not constrained.

**Updates the status of the step matching stepID to newStatus while preserving planID, title, scheduled times, metadata, and all other steps' statuses; throws unknownStep if and only if stepID is not present in schedule.entries.** — `TimelineScheduler.setStepStatus`
```swift
public static func setStepStatus(
        _ schedule: CookingSchedule,
        stepID: UUID,
        status newStatus: StepStatus
    ) throws(TimelineError) -> CookingSchedule
  ensures switch \result { case .success(let updated): exists(i: int, 0 <= i && i < schedule.entries.count && schedule.entries[i].id == stepID) && updated.planID == schedule.planID && updated.title == schedule.title && updated.entries.count == schedule.entries.count && updated.projectedServeMinute == schedule.projectedServeMinute && updated.targetServeMinute == schedule.targetServeMinute && updated.ovenRackCapacity == schedule.ovenRackCapacity && forall(i: int, 0 <= i && i < schedule.entries.count ==> updated.entries[i].id == schedule.entries[i].id && updated.entries[i].step == schedule.entries[i].step && updated.entries[i].startMinute == schedule.entries[i].startMinute && updated.entries[i].endMinute == schedule.entries[i].endMinute && (updated.entries[i].id == stepID ==> updated.entries[i].status == newStatus) && (updated.entries[i].id != stepID ==> updated.entries[i].status == schedule.entries[i].status)); case .failure(let e): e == .unknownStep && forall(i: int, 0 <= i && i < schedule.entries.count ==> schedule.entries[i].id != stepID) }
```
- Back-translation: Sets the status of the named step and changes nothing else that is listed. It fails only when the step does not exist. Any status transition is allowed by this contract.

**On success, validates schedule bounds, distinct step IDs, positive extraMinutes, and existence of a non-completed target stepID, returning base entries with only the target step's duration and endMinute extended by extraMinutes (preserving dishName, title, dependencies, resource, status, and all other entries); may throw TimelineError on invalid input.** — `TimelineScheduler.delayValidateAndBuildBase`
```swift
private static func delayValidateAndBuildBase(
        _ schedule: CookingSchedule,
        stepID: UUID,
        extraMinutes: Int
    ) throws(TimelineError) -> [ScheduledStep]
  ensures switch \result { case .success(let baseEntries): extraMinutes > 0 && extraMinutes <= 1_000_000_000 && schedule.ovenRackCapacity >= 1 && schedule.targetServeMinute >= -1_000_000_000 && schedule.targetServeMinute <= 1_000_000_000 && schedule.projectedServeMinute >= -1_000_000_000 && schedule.projectedServeMinute <= 1_000_000_000 && baseEntries.count == schedule.entries.count && baseEntries.count <= 10_000 && exists(t: int, 0 <= t && t < schedule.entries.count && schedule.entries[t].id == stepID && schedule.entries[t].status != .completed); case .failure: true }
  ensures switch \result { case .success(let baseEntries): forall(k: int, 0 <= k && k < schedule.entries.count ==> schedule.entries[k].id == schedule.entries[k].step.id && baseEntries[k].id == schedule.entries[k].id && baseEntries[k].id == baseEntries[k].step.id && baseEntries[k].step.dishName == schedule.entries[k].step.dishName && baseEntries[k].step.title == schedule.entries[k].step.title && baseEntries[k].status == schedule.entries[k].status && baseEntries[k].step.dependencies == schedule.entries[k].step.dependencies && baseEntries[k].step.resource == schedule.entries[k].step.resource); case .failure: true }
  ensures switch \result { case .success(let baseEntries): forall(k: int, 0 <= k && k < schedule.entries.count ==> baseEntries[k].startMinute == schedule.entries[k].startMinute && baseEntries[k].startMinute >= -2_000_000_000 && baseEntries[k].startMinute <= schedule.projectedServeMinute && baseEntries[k].step.durationMinutes > 0 && baseEntries[k].step.durationMinutes <= 1_000_000_000 && baseEntries[k].endMinute - baseEntries[k].startMinute == baseEntries[k].step.durationMinutes && baseEntries[k].endMinute >= schedule.entries[k].endMinute && baseEntries[k].endMinute <= 2_000_000_000 && (!usesOven(baseEntries[k].step.resource) || ovenTemp(baseEntries[k].step.resource) > 0)); case .failure: true }
  ensures switch \result { case .success(let baseEntries): forall(a: int, forall(b: int, 0 <= a && a < schedule.entries.count && 0 <= b && b < schedule.entries.count && a != b ==> schedule.entries[a].id != schedule.entries[b].id && baseEntries[a].id != baseEntries[b].id)); case .failure: true }
  ensures switch \result { case .success(let baseEntries): forall(k: int, 0 <= k && k < schedule.entries.count ==> (schedule.entries[k].id == stepID ==> schedule.entries[k].status != .completed && baseEntries[k].endMinute == schedule.entries[k].endMinute + extraMinutes && baseEntries[k].step.durationMinutes == schedule.entries[k].step.durationMinutes + extraMinutes) && (schedule.entries[k].id != stepID ==> baseEntries[k] == schedule.entries[k])); case .failure: true }
```
- Back-translation: A successful pre-processing step returns the schedule's entries with only the target step lengthened, after establishing the listed bounds and uniqueness properties.

**On success, computes a forward topological permutation of indices 0..<baseEntries.count where every dependency present in baseEntries appears earlier than its dependent; may throw dependencyCycle if a cycle exists.** — `TimelineScheduler.delayComputeForwardTopo`
```swift
private static func delayComputeForwardTopo(
        _ baseEntries: [ScheduledStep]
    ) throws(TimelineError) -> [Int]
  ensures switch \result { case .success(let fwdTopo): fwdTopo.count == baseEntries.count && forall(k: int, 0 <= k && k < fwdTopo.count ==> 0 <= fwdTopo[k] && fwdTopo[k] < baseEntries.count) && forall(a: int, forall(b: int, 0 <= a && a < fwdTopo.count && 0 <= b && b < fwdTopo.count && a != b ==> fwdTopo[a] != fwdTopo[b])) && forall(a: int, forall(b: int, 0 <= a && a < fwdTopo.count && 0 <= b && b < fwdTopo.count && baseEntries[fwdTopo[a]].step.dependencies.contains(baseEntries[fwdTopo[b]].id) ==> b < a)); case .failure(let e): e == .dependencyCycle }
```
- Back-translation: Returns a topological order of the entries or throws dependencyCycle. It does not state that a cycle actually exists when it throws.

**Returns true if and only if some entry in the first count elements of entries has id equal to id.** — `TimelineScheduler.containsStepIDPrefix`
```swift
public static func containsStepIDPrefix(_ entries: [ScheduledStep], id: UUID, count: Int) -> Bool
  requires 0 <= count && count <= entries.count
  ensures \result <==> exists(i: int, 0 <= i && i < count && entries[i].id == id)
```
- Back-translation: Tests whether an id appears in the prefix of the entries.

**Returns true if and only if some entry in the first count elements of entries has step equal to step.** — `TimelineScheduler.containsStepPrefix`
```swift
public static func containsStepPrefix(_ entries: [ScheduledStep], step: CookingStep, count: Int) -> Bool
  requires 0 <= count && count <= entries.count
  ensures \result <==> exists(i: int, 0 <= i && i < count && entries[i].step == step)
```
- Back-translation: Tests whether a step appears in the prefix of the schedule entries.

**Returns true if and only if some element in the first count elements of steps equals step.** — `TimelineScheduler.containsPlanStepPrefix`
```swift
public static func containsPlanStepPrefix(_ steps: [CookingStep], step: CookingStep, count: Int) -> Bool
  requires 0 <= count && count <= steps.count
  ensures \result <==> exists(i: int, 0 <= i && i < count && steps[i] == step)
```
- Back-translation: Tests whether a step appears in the prefix of the step list.

**On success, collects every non-pending (completed/inProgress) step from baseEntries into placed (in strictly increasing sourceIndices order, with maxEnd >= initialMaxEnd and >= every placed endMinute) while verifying no temperature conflicts and oven occupancy <= capacity; throws delayConflictsWithActiveStep on conflict.** — `TimelineScheduler.delayPlaceFixedSteps`
```swift
private static func delayPlaceFixedSteps(
        _ baseEntries: [ScheduledStep],
        capacity: Int,
        initialMaxEnd: Int
    ) throws(TimelineError) -> (placed: [ScheduledStep], sourceIndices: [Int], maxEnd: Int)
  requires capacity >= 1
  requires initialMaxEnd >= -1_000_000_000 && initialMaxEnd <= 1_000_000_000
  requires forall(k: int, 0 <= k && k < baseEntries.count ==> baseEntries[k].id == baseEntries[k].step.id && baseEntries[k].step.durationMinutes > 0 && baseEntries[k].endMinute - baseEntries[k].startMinute == baseEntries[k].step.durationMinutes && baseEntries[k].endMinute <= 2_000_000_000 && (!usesOven(baseEntries[k].step.resource) || ovenTemp(baseEntries[k].step.resource) > 0))
  requires forall(a: int, forall(b: int, 0 <= a && a < baseEntries.count && 0 <= b && b < baseEntries.count && a != b ==> baseEntries[a].id != baseEntries[b].id))
  ensures switch \result { case .success(let out): out.placed.count <= baseEntries.count && out.sourceIndices.count == out.placed.count && out.maxEnd >= initialMaxEnd && out.maxEnd <= 2_000_000_000; case .failure(let e): e == .delayConflictsWithActiveStep }
  ensures switch \result { case .success(let out): forall(a: int, 0 <= a && a < out.placed.count ==> out.placed[a].id == out.placed[a].step.id && out.placed[a].step.durationMinutes > 0 && out.placed[a].endMinute - out.placed[a].startMinute == out.placed[a].step.durationMinutes && out.placed[a].endMinute <= out.maxEnd && out.placed[a].status != .pending); case .failure: true }
  ensures switch \result { case .success(let out): forall(a: int, forall(b: int, 0 <= a && a < out.placed.count && 0 <= b && b < out.placed.count && a != b ==> out.placed[a].id != out.placed[b].id && !hasTemperatureConflict(out.placed[a], out.placed[b]))); case .failure: true }
  ensures switch \result { case .success(let out): forall(p: int, 0 <= p && p < out.placed.count ==> 0 <= out.sourceIndices[p] && out.sourceIndices[p] < baseEntries.count && baseEntries[out.sourceIndices[p]].status != .pending && out.placed[p] == baseEntries[out.sourceIndices[p]]) && forall(p: int, 0 <= p && p + 1 < out.sourceIndices.count ==> out.sourceIndices[p] < out.sourceIndices[p + 1]) && forall(k: int, 0 <= k && k < baseEntries.count && baseEntries[k].status != .pending ==> exists(p: int, 0 <= p && p < out.placed.count && out.sourceIndices[p] == k)); case .failure: true }
  ensures switch \result { case .success(let out): forall(t: int, -9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807 ==> activeOvenCountPrefix(out.placed, minute: t, count: out.placed.count) <= capacity); case .failure: true }
```
- Back-translation: Either all non-pending steps are placed unmodified and together respect temperature and capacity, or a conflict error is thrown. It does not state that a real conflict exists when it throws, or that maxEnd is the actual maximum.

**On success, delays an existing non-completed target stepID by extraMinutes > 0 (extending its duration by extraMinutes while keeping every other step's duration, dependencies, resource, and metadata identical) and ripple-shifts pending steps forward while keeping completed and non-delayed inProgress steps unmoved, preserving all step IDs and statuses, DAG precedence, oven temperature/rack constraints, and monotonic projectedServeMinute; may throw TimelineError on invalid input or conflict.** — `TimelineScheduler.delayStep`
```swift
public static func delayStep(
        _ schedule: CookingSchedule,
        stepID: UUID,
        extraMinutes: Int
    ) throws(TimelineError) -> CookingSchedule
  ensures switch \result { case .success(let s): extraMinutes > 0 && exists(t: int, 0 <= t && t < schedule.entries.count && schedule.entries[t].id == stepID && schedule.entries[t].status != .completed) && s.entries.count == schedule.entries.count && s.ovenRackCapacity == schedule.ovenRackCapacity && s.targetServeMinute == schedule.targetServeMinute && s.projectedServeMinute >= schedule.projectedServeMinute && s.projectedServeMinute >= s.targetServeMinute; case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < s.entries.count ==> s.entries[i].id == s.entries[i].step.id && s.entries[i].endMinute - s.entries[i].startMinute == s.entries[i].step.durationMinutes && s.entries[i].step.durationMinutes > 0 && s.entries[i].endMinute <= s.projectedServeMinute); case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && i != j ==> s.entries[i].id != s.entries[j].id)); case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && s.entries[i].step.dependencies.contains(s.entries[j].id) ==> s.entries[j].endMinute <= s.entries[i].startMinute)); case .failure: true }
  ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && i != j ==> !hasTemperatureConflict(s.entries[i], s.entries[j]))); case .failure: true }
  ensures switch \result { case .success(let s): forall(t: int, -9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807 ==> activeOvenCountPrefix(s.entries, minute: t, count: s.entries.count) <= schedule.ovenRackCapacity); case .failure: true }
  ensures switch \result { case .success(let s): forall(a: int, 0 <= a && a < schedule.entries.count ==> containsStepIDPrefix(s.entries, id: schedule.entries[a].id, count: s.entries.count)); case .failure: true }
  ensures switch \result { case .success(let s): forall(a: int, forall(b: int, 0 <= a && a < schedule.entries.count && 0 <= b && b < s.entries.count && s.entries[b].id == schedule.entries[a].id ==> s.entries[b].status == schedule.entries[a].status && s.entries[b].startMinute >= schedule.entries[a].startMinute && s.entries[b].endMinute >= schedule.entries[a].endMinute && (schedule.entries[a].status == .completed ==> s.entries[b].startMinute == schedule.entries[a].startMinute && s.entries[b].endMinute == schedule.entries[a].endMinute) && (schedule.entries[a].status == .inProgress && schedule.entries[a].id != stepID ==> s.entries[b].startMinute == schedule.entries[a].startMinute && s.entries[b].endMinute == schedule.entries[a].endMinute) && (schedule.entries[a].status == .inProgress && schedule.entries[a].id == stepID ==> s.entries[b].startMinute == schedule.entries[a].startMinute && s.entries[b].endMinute == schedule.entries[a].endMinute + extraMinutes))); case .failure: true }
  ensures switch \result { case .success(let s): forall(a: int, forall(b: int, 0 <= a && a < schedule.entries.count && 0 <= b && b < s.entries.count && s.entries[b].id == schedule.entries[a].id ==> s.entries[b].step.dependencies == schedule.entries[a].step.dependencies && s.entries[b].step.resource == schedule.entries[a].step.resource && s.entries[b].step.dishName == schedule.entries[a].step.dishName && s.entries[b].step.title == schedule.entries[a].step.title && (schedule.entries[a].id == stepID ==> s.entries[b].step.durationMinutes == schedule.entries[a].step.durationMinutes + extraMinutes) && (schedule.entries[a].id != stepID ==> s.entries[b].step.durationMinutes == schedule.entries[a].step.durationMinutes))); case .failure: true }
```
- Back-translation: A successful delay yields a still-feasible schedule that lengthens only the chosen step and never moves anything earlier. It does not require the new times or projected serve time to be minimal, and failure is unconstrained.

**Decomposes minute in [-2_000_000_000, 2_000_000_000] into (dayOffset, hour24, minuteOfHour) with 0 <= hour24 < 24, 0 <= minuteOfHour < 60, and dayOffset*1440 + hour24*60 + minuteOfHour == minute.** — `TimelineScheduler.decomposeMinute`
```swift
public static func decomposeMinute(_ minute: Int) -> (dayOffset: Int, hour24: Int, minuteOfHour: Int)
  requires minute >= -2_000_000_000 && minute <= 2_000_000_000
  ensures 0 <= \result.hour24 && \result.hour24 < 24
  ensures 0 <= \result.minuteOfHour && \result.minuteOfHour < 60
  ensures \result.dayOffset * 1440 + \result.hour24 * 60 + \result.minuteOfHour == minute
```
- Back-translation: Splits a minute count, possibly negative, into a day offset, hour and minute that recombine to the original.

**Initializes an UndoHistory with present set to initial and empty past and future stacks.** — `UndoHistory.init`
```swift
public init(initial: State)
  ensures \result.past.isEmpty && \result.present == initial && \result.future.isEmpty
```
- Back-translation: A new history holds only the initial state.

**Returns true if and only if past is non-empty.** — `UndoHistory.canUndo`
```swift
public var canUndo: Bool
  ensures \result == !past.isEmpty
```
- Back-translation: Undo is available exactly when there is past history. This is definitional.

**Returns true if and only if future is non-empty.** — `UndoHistory.canRedo`
```swift
public var canRedo: Bool
  ensures \result == !future.isEmpty
```
- Back-translation: Redo is available exactly when there is future history. This is definitional.

**Records next as present, clearing future and pushing the old present onto past (preserving prior past entries when under 10,000, or dropping the oldest excess entries to keep the last 9,999 plus old present capped at 10,000).** — `UndoHistory.record`
```swift
public mutating func record(_ next: State)
  ensures present == next
  ensures future.isEmpty
  ensures !past.isEmpty
  ensures past[past.count - 1] == \old(present)
  ensures \old(past).count < 10_000 ==> (past.count == \old(past).count + 1 && Array(past[0 ..< \old(past).count]) == \old(past))
  ensures \old(past).count >= 10_000 ==> (past.count == 10_000 && Array(past[0 ..< 9_999]) == Array(\old(past).dropFirst(\old(past).count - 9_999)))
  ensures past.count <= 10_000
```
- Back-translation: Recording pushes the old present onto a history capped at 10,000, dropping the oldest items, and clears redo.

**Pops the most recent past state into present (preserving the remaining past prefix) and pushes old present onto future (preserving prior future entries when under 10,000, or keeping the newest 9,999 plus old present) returning true; leaves self unchanged and returns false when past is empty.** — `UndoHistory.undo`
```swift
public mutating func undo() -> Bool
  ensures !\old(past).isEmpty ==> (\result == true && present == \old(past)[\old(past).count - 1] && past == Array(\old(past).prefix(\old(past).count - 1)) && !future.isEmpty && future[future.count - 1] == \old(present) && (\old(future).count < 10_000 ==> (future.count == \old(future).count + 1 && Array(future[0 ..< \old(future).count]) == \old(future))) && (\old(future).count >= 10_000 ==> (future.count == 10_000 && Array(future[0 ..< 9_999]) == Array(\old(future).dropFirst(\old(future).count - 9_999)))))
  ensures \old(past).isEmpty ==> (\result == false && self == \old(self))
```
- Back-translation: Undo moves back one state and saves the old present for redo; it does nothing when there is no past.

**Pops the most recent future state into present (preserving the remaining future prefix) and pushes old present onto past (preserving prior past entries when under 10,000, or keeping the newest 9,999 plus old present) returning true; leaves self unchanged and returns false when future is empty.** — `UndoHistory.redo`
```swift
public mutating func redo() -> Bool
  ensures !\old(future).isEmpty ==> (\result == true && present == \old(future)[\old(future).count - 1] && future == Array(\old(future).prefix(\old(future).count - 1)) && !past.isEmpty && past[past.count - 1] == \old(present) && (\old(past).count < 10_000 ==> (past.count == \old(past).count + 1 && Array(past[0 ..< \old(past).count]) == \old(past))) && (\old(past).count >= 10_000 ==> (past.count == 10_000 && Array(past[0 ..< 9_999]) == Array(\old(past).dropFirst(\old(past).count - 9_999)))))
  ensures \old(future).isEmpty ==> (\result == false && self == \old(self))
```
- Back-translation: Redo moves forward one state and saves the old present for undo; it does nothing when there is no future.

**Returns a strictly positive canonical Rational conversion factor into this unit family's base unit.** — `CulinaryUnit.baseFactor`
```swift
public var baseFactor: Rational
  ensures \result.isPositive
```
- Back-translation: Every unit has a positive base factor. The actual values are not specified, so the conversion contracts that use it do not pin down real-world unit sizes.

**Converts a positive Rational quantity from `from` to `to` (identity when from == to, exact baseFactor ratio within the same non-count family, and using positive gramsPerMl density for volume <-> weight), throwing nonPositiveQuantity, incompatibleUnits, missingDensity, nonPositiveDensity, or (for valid cross-unit inputs) arithmeticOverflow.** — `UnitConverter.convert`
```swift
public static func convert(
        _ quantity: Rational,
        from: CulinaryUnit,
        to: CulinaryUnit,
        gramsPerMl: Rational?
    ) throws(KitchenScaleError) -> Rational
  ensures switch \result { case .success(let r): quantity.isPositive && r.isPositive && (from == to ==> r == quantity) && (from != to ==> from.family != .count && to.family != .count); case .failure: true }
  ensures switch \result { case .success(let r): from.family == to.family && from != to ==> r.numerator * to.baseFactor.numerator * quantity.denominator * from.baseFactor.denominator == quantity.numerator * from.baseFactor.numerator * r.denominator * to.baseFactor.denominator; case .failure: true }
  ensures switch \result { case .success(let r): from.family == .volume && to.family == .weight ==> gramsPerMl != nil && gramsPerMl!.isPositive && r.numerator * to.baseFactor.numerator * quantity.denominator * from.baseFactor.denominator * gramsPerMl!.denominator == quantity.numerator * from.baseFactor.numerator * gramsPerMl!.numerator * r.denominator * to.baseFactor.denominator; case .failure: true }
  ensures switch \result { case .success(let r): from.family == .weight && to.family == .volume ==> gramsPerMl != nil && gramsPerMl!.isPositive && r.numerator * to.baseFactor.numerator * gramsPerMl!.numerator * quantity.denominator * from.baseFactor.denominator == quantity.numerator * from.baseFactor.numerator * r.denominator * to.baseFactor.denominator * gramsPerMl!.denominator; case .failure: true }
  ensures switch \result { case .success: true; case .failure(let e): (!quantity.isPositive && e == .nonPositiveQuantity) || (quantity.isPositive && from != to && (from.family == .count || to.family == .count) && e == .incompatibleUnits) || (quantity.isPositive && from.family != to.family && from.family != .count && to.family != .count && gramsPerMl == nil && e == .missingDensity) || (quantity.isPositive && from.family != to.family && from.family != .count && to.family != .count && gramsPerMl != nil && !gramsPerMl!.isPositive && e == .nonPositiveDensity) || (quantity.isPositive && from != to && from.family != .count && to.family != .count && (from.family == to.family || (gramsPerMl != nil && gramsPerMl!.isPositive)) && e == .arithmeticOverflow) }
```
- Back-translation: Unit conversion returns the exact converted value or the error matching the input problem. Identical units with a positive quantity cannot fail, since no failure case covers them. When overflow may be thrown for otherwise valid conversions is not specified.

