# TalkTimer — Verified iPhone Talk Timer (LemmaSwift Tutorial)

A stage-ready **iPhone talk timer** built with **Swift 6 + SwiftUI** and formally verified end-to-end across **two LemmaSwift modules** with **[LemmaSwift](https://github.com/midspiral/LemmaSwift)** and **Dafny 4.11** — **493 verified proof obligations**, **0 axioms**, and **0 `dafny audit` findings**.

- **Read the Design**: [`docs/DESIGN.md`](docs/DESIGN.md)
- **Follow the Tutorial**: [`docs/TUTORIAL.md`](docs/TUTORIAL.md) (Chapters 0–7, including hands-on "break it and watch LemmaSwift catch it" labs)

---

## What It Does

- **Fast Part-List Builder + Verified Undo/Redo & Outline Import/Export**: Assemble talks from ordered parts (with *5m Lightning*, *20m Conference*, and *45m Seminar* templates), quick duration chips, drag-to-reorder, speaker cue notes, color accents, optional total slot budgets, **Undo/Redo** backed by verified `EditHistory<TalkPlan>`, and one-tap **Import/Copy Outline** (`Title | M:SS`) backed by verified `OutlineCodec`.
- **Over-Time *and* Under-Time Warnings + Projected Finish**:
  - Per-part **wrap-up** (amber) and **overtime** (crimson) live visual + haptic cues.
  - Per-part **too-fast / under-time** detection when advancing early below a part's minimum target, plus a live cumulative **Overall Schedule Pace** badge and **Projected Finish Time**.
  - Selectable **Fixed** or **Adaptive Rollover** pacing (banked time or debt automatically rebalances remaining parts).
- **Stage-Ready iPhone UX**: High-contrast dark podium canvas, proportional segmented timeline, tap-to-toggle countdown/elapsed giant timer, `+30s` live extension, **Undo** for accidental double-taps, optional chimes, distinct haptics, screen-awake lock (`isIdleTimerDisabled`), and a post-talk **Rehearsal Summary** with one-tap **Sync Targets to Actuals**.

---

## Formally Proven Guarantees (493 Obligations · 0 Audit Findings)

### Module 1 — `TalkTimerCore` (`swiftChecked` + `opaque` Unicode · **211 verified**)

| File | Key Verified Properties |
| --- | --- |
| [`TalkModels.swift`](Sources/TalkTimerCore/TalkModels.swift) | Overflow-safe invariants, non-overlapping under-time/wrap-up thresholds (`minExpected + warnBefore <= planned`), distinct part `UUID`s, typed `throws(TalkTimerError)`. |
| [`TalkEditor.swift`](Sources/TalkTimerCore/TalkEditor.swift) | Plan validity preservation across CRUD; `movePart` proven an exact multiset permutation (`perm`) that strictly conserves total talk duration. |
| [`EditorHistory.swift`](Sources/TalkTimerCore/EditorHistory.swift) | Generic `EditHistory<State: Equatable>` bounded undo/redo stack with exact inverse laws (`UndoThenRedoIsExactInverse`, `RedoThenUndoIsExactInverse`, `RecordThenUndoRestoresPreviousState`). |
| [`PacingEngine.swift`](Sources/TalkTimerCore/PacingEngine.swift) | Monotone `PartPaceStatus`, exhaustive completion verdicts, positive rollover budgets (`>= 1s`), exact talk-budget conservation under unclamped rollover, and monotone `projectedTotalSeconds >= totalElapsed`. |
| [`PlaybackSession.swift`](Sources/TalkTimerCore/PlaybackSession.swift) | Global time conservation (`sum(completed.actual) + currentPartElapsed == totalElapsed`) across `tick`, `pause`, `resume`, `advancePart`, `rewindPart`, and `finishEarly`; pause invariance; at-most-once alert latches (no haptic spam). |
| [`TalkTimerProofs.dfy`](Proofs/TalkTimerCore/TalkTimerProofs.dfy) | Standalone Dafny theorems: `PermutationConservesSumPlanned`, `MovePartConservesTotalDuration`, `UnclampedRolloverConservesTalkBudget`, `PartPaceStatusMonotone`, `ProjectedTotalMonotone`, `PauseResumePreservesExactTime`, `RewindAfterAdvanceConservesTotalTime`, `AlertLatchesPreventDuplicatePartAlerts`, `UndoThenRedoIsExactInverse`, `RedoThenUndoIsExactInverse`. |

### Module 2 — `TalkTimerCodec` (`swiftChecked` + `asciiNoCR` · **282 verified**)

| File | Key Verified Properties |
| --- | --- |
| [`OutlineCodec.swift`](Sources/TalkTimerCodec/OutlineCodec.swift) | Overflow-free ASCII `"M:SS"` duration & `"Title \| M:SS"` outline formatter/parser with typed `throws(OutlineCodecError)` and quantifier-free canonical specifications. |
| [`CodecProofs.dfy`](Proofs/TalkTimerCodec/CodecProofs.dfy) | Universal round-trip proofs: `DigitCharRoundTrip`, `FormatTwoDigitsEvalRoundTrip`, `FormatMinutesEvalRoundTrip`, **`FormatThenParseDurationRoundTrip`** (over all `1...14,400`s), and **`FormatThenParseOutlineLineRoundTrip`**. |

---

## Quickstart

### 1. Run the Full Verification & Build Gate
With `LemmaSwift` built beside this repository (or set `LEMMASWIFT=/path/to/lemmaswift`) and `dafny` 4.11 on your `PATH`:

```bash
./verify.sh
```

`verify.sh` runs:
1. `lemmaswift check --timeout 30 --config lemmaswift.toml` (Swift 6 typecheck + SourceKit + Dafny verification for both modules)
2. `dafny audit` on both `Proofs/TalkTimerCore/dfyconfig.toml` and `Proofs/TalkTimerCodec/dfyconfig.toml` (strictly **0 findings**)
3. `lemmaswift freshness --config lemmaswift.toml`
4. `swift test` (11 native Swift 6 Swift Testing tests)
5. iOS 17+ Simulator build of `App/TalkTimerApp` linked against `TalkTimerCore` + `TalkTimerCodec`
6. `xcodegen generate` project generation check

### 2. Run on Your iPhone
```bash
xcodegen generate
open TalkTimer.xcodeproj
```

Select your Team (and a unique Bundle Identifier if needed) under **TalkTimer → Signing & Capabilities**, choose your connected iPhone, and press **⌘R**.

---

## License

MIT License — see [`LICENSE`](LICENSE).
