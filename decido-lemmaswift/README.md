# Decido

An iOS SwiftUI app for weighing two options with mixed pros and cons across a five-tier importance scale (`Deal Breaker`, `Low`, `Medium`, `High`, `Must`), backed by a formally verified Swift 6 `DecisionCore` package proved with **LemmaSwift** and **Dafny** (`swiftChecked`, zero `dafny audit` findings).

- **Bundle Identifier (Dev)**: `org.lemmaswift.dev.decido`
- **Minimum iOS Deployment Target**: iOS 17.0

## Five-Tier Importance & Decision Rules

Each option holds a single mixed, reorderable list of pros and cons. Every factor is assigned one of five importance tiers:

| Tier | Polarity | Weight | Rule |
| :--- | :--- | :--- | :--- |
| **Deal Breaker** | Con (Veto) | `−5` + Veto | Disqualifies the option unless the other option also has deal breakers. |
| **Low** | Pro or Con | `±1` | Light preference and tie-breaker. |
| **Medium** | Pro or Con | `±2` | Meaningful everyday factor. |
| **High** | Pro or Con | `±3` | Major weighted factor. |
| **Must** | Pro (Priority) | `+5` + Must | Prioritized ahead of regular weighted points when deal breakers are tied. |

### Lexicographic Verdict Order
1. **Fewer Deal Breakers** wins (`dealBreakerVeto`).
2. **More Must-Haves** wins (`mustHaveAdvantage`).
3. **Higher Net Weighted Score** (`proPoints - conPoints`) wins (`weightedScoreLead`).
4. Otherwise **Dead Heat** (`tied`, 50% / 50%).

## App Highlights
- **Multi-Decision Library**: Persists decisions locally as JSON in Application Support, with starter examples, duplication, and swipe-to-delete.
- **Live Animated Balance Meter**: Always-visible dual-color equilibrium bar (`balancePercentA + balancePercentB == 100`) with verdict badge and dual-deal-breaker warning.
- **Zero-Friction Mixed Pro/Con Editing**: Inline quick-add composer with 5-tier importance pills, one-tap `+`/`−` Pro↔Con polarity toggle, inline importance menu, drag-to-reorder, swipe-to-delete, and verified Undo/Redo + Swap A↔B.
- **Insights & "What Would Flip It?"**: Side-by-side tier breakdown, minimal point/must/deal-breaker flip threshold, and single-factor tipping points showing every individual factor whose removal immediately shifts the verdict.

## Formally Verified Guarantees (`DecisionCore`)
- **Overflow-Free Arithmetic (`swiftChecked`)**: Every tally, balance meter calculation, editor mutation, and sensitivity scan is proved free of 64-bit `Int` overflow.
- **Exact Option-Swap Symmetry (`CompareTalliesSwapSymmetry`)**: Swapping Option A and Option B reverses the winner, preserves reason and score margin, and maps `balancePercentA` to `100 - balancePercentA`.
- **Lexicographic Dominance (`DealBreakerVetoDominance`, `MustHaveAdvantageDominance`)**: Deal breakers strictly dominate must-haves, and must-haves strictly dominate regular weighted scores.
- **Drag-and-Drop Score Conservation (`MoveFactorConservesAllMetrics`)**: Reordering factors is proved to be an exact multiset permutation that conserves net score, deal-breaker count, and must-have count.
- **Canonical Toggle & Swap Involutions (`ToggleKindInvolution`, `SwapOptionsInvolution`)**: Flipping Pro↔Con twice or swapping options twice returns the exact original state.
- **Exact Undo/Redo Round-Trip (`RecordUndoRedoRoundTrip`)**: Verified inverse laws for bounded `DecisionHistory<State>`.
- **Sound Sensitivity Analysis (`SensitivityAnalyzer.analyze`)**: Every reported single-factor tipping point is proved to reference a valid factor index and strictly change the verdict when removed.

## Running Verification & Building

```bash
./verify.sh
open Decido.xcodeproj
```

`verify.sh` runs:
1. `lemmaswift check` (`swiftChecked` + `opaque`)
2. `dafny audit` (0 findings)
3. `lemmaswift freshness`
4. `swift test` (`DecisionCoreTests`)
5. Swift 6 compilation & linking of `DecidoApp` against the iOS 17 Simulator SDK
6. `xcodegen generate` to refresh `Decido.xcodeproj`
