# Formally Verified Guarantees in Decido

Decido's decision-making core (`Sources/DecisionCore`) is formally verified with **LemmaSwift** and **Dafny** under the `swiftChecked` integer model (64-bit signed `Int` overflow checking) and `opaque` text profile.

- **Verification status**: `135 verified, 0 errors` (`lemmaswift check --timeout 30 --config lemmaswift.toml`)
- **Proof audit**: `0 findings` (`dafny audit Proofs/DecisionCore/dfyconfig.toml` — zero axioms, zero `assume`, zero skipped bodies)
- **Proof freshness**: Verified fresh against all Swift sources (`lemmaswift freshness`)

---

## 1. Flagship Algebraic & Behavioral Theorems (`Proofs/DecisionCore/DecisionProofs.dfy`)

These standalone Dafny theorems are proved directly over the LemmaSwift-translated Swift 6 declarations with zero axioms:

| Theorem | What It Guarantees |
| :--- | :--- |
| **`CompareTalliesSwapSymmetry`** | Swapping Option A and Option B always reverses the winner (`optionA ↔ optionB`, `tie ↔ tie`), preserves the exact `reason`, `scoreMargin`, and `bothHaveDealBreakers` flag, and maps the balance meter to its exact complement (`balanceA(A, B) + balanceA(B, A) == 100`). Decido has zero built-in Option A / Option B bias. |
| **`DealBreakerVetoDominance`** | If Option A has strictly fewer Deal Breaker vetoes than Option B, Option A unconditionally wins with reason `.dealBreakerVeto` and `balancePercentA == 95`, regardless of how many regular pros or Must-haves Option B accumulates. |
| **`MustHaveAdvantageDominance`** | When both options have the same number of Deal Breakers and Option A has strictly more Must-haves than Option B, Option A unconditionally wins with reason `.mustHaveAdvantage` and `65 <= balancePercentA <= 90`. |
| **`ToggleKindInvolution`** | For any canonical factor, flipping Pro ↔ Con (`toggledKind()`) twice returns the exact original factor (mapping `.dealBreaker ↔ .must` cleanly without losing text, notes, ID, or weight). |
| **`SwapOptionsInvolution`** | Swapping Option A and Option B (`DecisionEditor.swapOptions`) twice returns the exact original `Decision`. |
| **`MoveFactorConservesAllMetrics`** | Drag-and-drop reordering (`DecisionEditor.moveFactor`) is proved to be an exact multiset permutation (`Perm`) of the option's factor list, strictly conserving total signed score (`SignedScoreSum`), Deal Breaker count (`DealBreakerSum`), and Must-have count (`MustHaveSum`). |
| **`RecordUndoRedoRoundTrip`** | For any valid `DecisionHistory<T>` with non-full `past` and a distinct edit `nextState`, `record(nextState)` followed by `undo()` restores the exact original `current` and `past`, and a subsequent `redo()` recovers `nextState`, `past`, and empty `future`. |

---

## 2. Per-Module Verified Contracts (`Sources/DecisionCore`)

Every `//@ verify` function and loop below is also proved to **terminate** (`decreases`), stay strictly **within array bounds**, and **never overflow or underflow 64-bit `Int`** (`swiftChecked`).

### `DecisionModels.swift`
- **`Importance.weight`**: Guaranteed in `1...5` (`low = 1`, `medium = 2`, `high = 3`, `must = 5`, `dealBreaker = 5`).
- **`OptionSide.opposite`**: Guaranteed never to equal `self`.
- **`DecisionFactor.signedWeight`**: Bounded in `-5...5`, equaling `+weight` for `.pro` and `-weight` for `.con`.
- **`DecisionFactor.withImportance(_:)`**: Preserves `id`, `text`, and `notes`, sets the requested tier, always produces a canonical factor (`isCanonical`), and guarantees `.dealBreaker ==> isDealBreakerVeto` and `.must ==> isMustHave`.
- **`DecisionFactor.toggledKind()`**: Preserves `id`, `text`, and `notes`, strictly flips `kind`, and always produces a canonical factor.

### `ScoringEngine.swift`
- **`OptionTally.isValidTally`**: Overflow-safe structural invariant bounding factor counts (`proCount + conCount <= 100`), point sums (`<= count * 5`), `netScore == proPoints - conPoints`, and tier counts.
- **`ScoringEngine.evaluateOption(_:)`**: For any option within capacity (`<= 100` factors), terminates and returns a valid `OptionTally` accounting for every factor (`proCount + conCount == factors.count`).
- **`ScoringEngine.compareTallies(_:_:)`** & **`evaluateDecision(_:)`**:
  - `scoreMargin >= 0`
  - `0 <= balancePercentA <= 100` and `balancePercentA + balancePercentB == 100`
  - **Directional agreement between verdict and balance meter**:
    - `winner == .optionA ==> balancePercentA > 50`
    - `winner == .optionB ==> balancePercentA < 50`
    - `winner == .tie ==> balancePercentA == 50`
  - `(winner == .tie) == (reason == .tied)`
  - `bothHaveDealBreakers == (tallyA.dealBreakerCount > 0 && tallyB.dealBreakerCount > 0)`

### `DecisionEditor.swift`
- **Isolation**: Every single-option edit (`appendFactor`, `updateFactor`, `setImportance`, `toggleKind`, `removeFactor`, `moveFactor`) leaves the opposite option completely unchanged.
- **Capacity & UUID Uniqueness**: `appendFactor` rejects exceeding 100 factors (`.tooManyFactors`) and duplicate IDs (`.duplicateFactorId`); all editing operations preserve pairwise distinct factor UUIDs on the edited option.
- **Order & Bounds Safety**: Out-of-bounds indices safely throw `.indexOutOfBounds`; `removeFactor` shifts only trailing elements while preserving relative order; `moveFactor` places the moved item at `destinationIndex` and proves `perm(after, before)`.

### `SensitivityAnalyzer.swift` ("What Would Flip It?")
- **`flipThreshold(for:)`**: Total, overflow-free computation of the exact tier gap separating the trailing option from the leader (Deal Breaker delta, Must-have delta, or `pointsToTie` / `pointsToWin = pointsToTie + 1`).
- **`minimalWeightCombo(for:)`**: For any point target in `0...1_001`, returns `(highs, meds, lows)` satisfying `highs * 3 + meds * 2 + lows == points` with at most one Medium and one Low factor.
- **`analyze(_:)` (Single-Factor Flip Soundness)**: Scans every factor on Option A and Option B, terminates cleanly, and proves that **every reported `SingleFactorFlip`**:
  1. Refers to an in-bounds index and matching factor UUID on its reported side, and
  2. Actually changes the verdict (`newWinner != baseline.winner`) when that factor is removed.

### `DecisionHistory.swift`
- **`make(initial:maxDepth:)`**: Clamps capacity into `1...50` and initializes empty `past` and `future` stacks.
- **`record(_:)`**: Preserves capacity bounds; recording an identical state is a guaranteed no-op; recording a distinct state clears `future` and places the prior `current` on top of `past`.
- **`undo()` / `redo()`**: Empty stack is a guaranteed no-op returning `false`; non-empty stack returns `true`, moves the top state into `current`, and pushes the displaced `current` onto the opposite stack without exceeding `maxDepth`.

---

## 3. Trust Boundary (What Is Outside the Formal Proof)

To keep the proof claim honest and exact, the following layers live outside the LemmaSwift/Dafny boundary and are covered by Swift 6 strict typechecking/concurrency and Xcode/unit testing instead:
- **SwiftUI Views & Layout** (`App/DecidoApp/Views/`): Rendering, animations, gestures, and accessibility.
- **Persistence & App Store Glue** (`App/DecidoApp/State/DecisionStore.swift`, `Sources/DecisionCore/DecisionRecord.swift`, `DecisionPresets.swift`): `JSONEncoder`/`JSONDecoder`, filesystem I/O, `Date` timestamps, and `@Observable` UI bindings.
- **Swift Runtime & Compiler / Dafny Tooling**: Standard library implementations, `UUID` generation, and the LemmaSwift Swift-to-Dafny translation itself.

---

## 4. Reproducing All Verification Checks

Run the full pipeline from the project root:

```bash
./verify.sh
```

This checks LemmaSwift + Dafny verification, runs `dafny audit` (requiring 0 findings), verifies proof freshness, executes `DecisionCoreTests` (`10/10`), compiles and links `DecidoApp` against the iOS 17 Simulator SDK under Swift 6, and regenerates `Decido.xcodeproj`.
