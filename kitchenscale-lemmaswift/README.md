# KitchenScale (LemmaSwift Formally Verified Edition)

**KitchenScale** is an offline-first iOS 17+ SwiftUI iPhone app built with a formally verified Swift 6 domain core (`KitchenScaleCore`) checked end-to-end by **LemmaSwift** and **Dafny** under the **`swiftChecked`** 64-bit signed integer model (`[-2^63, 2^63 - 1]`) with **zero axioms**, **zero `//@ assume`**, and **0 `dafny audit` findings**.

---

## Architecture & Trust Boundary

```text
kitchenscale-lemmaswift/
├── Package.swift                     # Swift 6.0 package (KitchenScaleCore + KitchenScaleCoreTests)
├── lemmaswift.toml                   # Verified module config (integerModel = "swiftChecked", textProfile = "opaque")
├── project.yml / KitchenScale.xcodeproj  # XcodeGen iOS 17+ iPhone project (org.kitchenscale.lemmaswift.dev)
├── verify.sh                         # 6-gate automated verification & iOS Simulator build script
├── Sources/KitchenScaleCore/
│   ├── [VERIFIED BY LEMMASWIFT + DAFNY]
│   │   ├── Errors.swift              # Typed Swift 6 domain error enums
│   │   ├── Rational.swift            # Canonical reduced exact Rational + overflow-safe arithmetic & continued-fraction compare
│   │   ├── Units.swift               # 11 FDA culinary units + density-gated UnitConverter
│   │   ├── Recipe.swift              # Recipe scaling, limiting-ingredient solver, unit conversion, permutation reorder
│   │   ├── UndoHistory.swift         # Generic lossless UndoHistory<State: Equatable> (bounded depth 10,000)
│   │   ├── BakersMath.swift          # Mode 1 (total flour) & Mode 2 (target dough weight) baker's percentage solver + Recipe export
│   │   └── Timeline.swift            # Backward DAG + single-oven scheduler, Live Cook Mode +Delay ripple, minute decomposition
│   └── [UNVERIFIED PRESENTATION & DATA GLUE (compilationSources)]
│       ├── Formatting.swift          # Mixed-fraction/decimal/clock formatting, input parsing, LocalizedError strings, density presets
│       └── StarterData.swift         # Realistic offline starter recipes, baker's presets, and multi-dish meal plans
├── Proofs/KitchenScaleCore/          # Generated .dfy.gen, additions-only .dfy, and 3 standalone theorem libraries
│   ├── RationalProofs.dfy            # Bézout/Euclid GCD theorems, canonical equality, unit reversibility, recipe scaling theorems
│   ├── BakersMathProofs.dfy          # Exact weight conservation, true hydration identity, Mode 1 <-> Mode 2 bijection
│   └── TimelineProofs.dfy            # Critical event-point rack capacity theorem, unbounded-t lifting, DAG acyclicity, permutation transfer
├── Tests/KitchenScaleCoreTests/      # Native Swift 6 XCTest suite (17 test methods)
└── App/KitchenScaleApp/              # Unverified iOS 17+ SwiftUI 3-tab iPhone app + Application Support JSON persistence
```

### Explicit Trust Boundary
- **Formally verified (`sources`)**: All 7 domain logic files (`Errors.swift`, `Rational.swift`, `Units.swift`, `Recipe.swift`, `UndoHistory.swift`, `BakersMath.swift`, `Timeline.swift`). Every arithmetic operation is proven free of 64-bit signed integer overflow and division by zero under `swiftChecked`, and every domain invariant is verified by Dafny with `dafny audit` reporting **0 findings**.
- **Unverified glue (`compilationSources` + `App/`)**: String parsing/formatting (`Formatting.swift`, though numeric decomposition delegates to verified `Rational.mixedFractionParts()` and `TimelineScheduler.decomposeMinute(_:)`), static starter fixtures (`StarterData.swift`), JSON file I/O (`AppStore.swift`), and SwiftUI views (`App/KitchenScaleApp/*.swift`).

---

## Formally Proven Guarantees

### Module 1 — Exact Rational Math, Units, Recipe Scaling & Undo/Redo
- **Canonical reduced invariants**: Every `Rational` constructed via `make`/`makePositive`/`whole` satisfies `denominator > 0`, `numerator >= -Int.max`, `gcd(|numerator|, denominator) == 1`, and `0` is uniquely `0/1`.
- **Canonical Structural Equality (`CanonicalEqualityTheorem`)**: Proves via Bézout's identity and Euclid's lemma that two canonical `Rational` values are mathematically equal (`a.num * b.den == b.num * a.den`) if and only if they are structurally identical (`a == b`), validating Swift's synthesized `Equatable` and `Hashable` without floating-point epsilon hacks.
- **Zero-overflow arithmetic & comparison**: Every `+`, `-`, `*`, `/`, negation, and reciprocal checks exact 64-bit bounds and fails closed with `.arithmeticOverflow`; `compare(to:)` uses continued-fraction quotient/remainder recursion with zero multiplication, so it never overflows for any canonical `Rational` pair.
- **Exact identities**: `(1/3) * 3 == 1` (`OneThirdTimesThreeExact`), `(a * b) / b == a` (`MultiplyDivideRoundTripTheorem`), and `(a + b) - b == a` (`AddSubtractRoundTripTheorem`).
- **Unit conversion reversibility (`UnitConversionReversibilityTheorem`)**: Converting any positive quantity across any valid pair of volume, weight, or density-paired cross-family units and back recovers the exact original `Rational`.
- **Recipe ratio preservation & round-trip (`RecipeRatioPreservationAndRoundTripTheorem`, `RecipeLimitingExactnessTheorem`)**: Scaling preserves exact ingredient-to-ingredient ratios; scaling `a -> b -> a` recovers the structurally identical `Recipe`; scaling by limiting ingredient yields the exact available amount in the recipe's unit; reordering ingredients preserves a multiset permutation (`perm`).
- **Lossless Undo/Redo (`UndoHistoryRoundTripLaws`)**: Proves `record` -> `undo` restores the exact prior state and `undo` -> `redo` restores the exact recorded state.

### Module 2 — Baker's Math & Sourdough Levain Solver
- **Weight conservation (`BakersWeightConservationAndHydrationTheorem`)**: Proves `sum(addedFlours) + addedWater + levain + salt + enrichment == totalDoughWeight` in exact real arithmetic (and equals `targetDoughWeight` in Mode 2).
- **True hydration identity**: Proves `(addedWater + levainWater) / (sum(addedFlours) + levainFlour) == targetHydration` exactly, accounting for flour and water contributed by levain at any starter hydration.
- **Mode 1 ↔ Mode 2 consistency (`BakersMode1Mode2ConsistencyTheorem`)**: Proves solving Mode 1 for flour `F` giving dough weight `W` and solving Mode 2 for `W` recovers `totalFlour == F` uniquely.
- **Impossible-formula rejection**: Negative `addedWater` or `addedFlour`, invalid flour blends (`sum != 100%`), and non-positive weights/hydrations fail closed with typed `BakersMathError`.

### Module 3 — Multi-Dish Backward Cooking Timeline & Live `+Delay` Ripple
- **Fail-closed DAG validation (`DependencyCycleImpossibleInValidSchedule`)**: Rejects duplicate IDs, non-positive durations/oven temperatures, invalid rack capacities, unknown/self dependencies, and dependency cycles of any length.
- **Duration, deadline, and DAG precedence**: Proves `endMinute - startMinute == durationMinutes`, `endMinute <= targetServeMinute`, and `endMinute(dep) <= startMinute(step)` for all dependencies.
- **Single-oven temperature & universal rack capacity (`CriticalPointRackCapacityLemma`, `UnboundedRackCapacityTheorem`)**: Proves no two overlapping oven steps have differing temperatures and that at **every integer minute `t ∈ ℤ`**, active oven steps `<= ovenRackCapacity`.
- **Live `+Delay` ripple safety**: Proves completed steps never move, in-progress steps keep their `startMinute` (and non-delayed in-progress steps never move), `projectedServeMinute` increases monotonically, and all duration, precedence, oven-temperature, and rack-capacity invariants continue to hold.
- **Previous-day time decomposition (`decomposeMinute`)**: Proves `dayOffset * 1440 + hour24 * 60 + minuteOfHour == minute` with `0 <= hour24 < 24` and `0 <= minuteOfHour < 60` for negative previous-day minutes (`-1d ...`).

---

## Running Verification & Opening in Xcode

### Run All 6 Verification Gates
```bash
./verify.sh
```
This executes:
1. `lemmaswift check --timeout 30 --config lemmaswift.toml`
2. `dafny audit Proofs/KitchenScaleCore/dfyconfig.toml` (enforcing strictly 0 findings)
3. `lemmaswift freshness --config lemmaswift.toml`
4. `xcrun swift test` (native Swift 6 XCTest suite)
5. Swift 6 compilation & linking of `KitchenScaleCore` and `App/KitchenScaleApp` against the iOS 17 Simulator SDK (`arm64-apple-ios17.0-simulator`)
6. `xcodegen generate --spec project.yml --project .`

### Open in Xcode
```bash
open KitchenScale.xcodeproj
```
Select the **KitchenScale** scheme targeting any iOS 17+ iPhone Simulator and press **Run (`⌘R`)**.

See [`PROCESS_LOG.md`](PROCESS_LOG.md) for a candid engineering record of bugs LemmaSwift caught, every subset/SMT friction point encountered, and full quantitative metrics.
