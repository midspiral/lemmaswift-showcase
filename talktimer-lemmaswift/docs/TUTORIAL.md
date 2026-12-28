# TalkTimer — Start-to-Finish LemmaSwift Tutorial

Welcome to the hands-on **LemmaSwift** tutorial. In this guide you will build and formally verify **TalkTimer**, a stage-ready iPhone talk timer written in **Swift 6 + SwiftUI**, proving **493 verification obligations across two LemmaSwift modules** in **Dafny 4.11** with **0 axioms** and **0 `dafny audit` findings**.

Unlike toy single-function demos, TalkTimer uses a realistic multi-module architecture for production iOS apps:

- **Verified Domain Core (`Sources/TalkTimerCore`, `opaque` Unicode)**: Pure Swift 6 value types (`struct`, `enum`), smart constructors with typed `throws(TalkTimerError)`, list editing, generic `EditHistory<State: Equatable>` undo/redo, adaptive rollover + projected-finish pacing math, and a `mutating` playback state machine.
- **Verified Text Codec (`Sources/TalkTimerCodec`, `asciiNoCR`)**: Pure ASCII `"M:SS"` duration and `"Title | M:SS"` outline parser/formatter with mathematically proven universal format→parse round-trip theorems.
- **Imperative Shell (`App/TalkTimerApp`)**: A thin iOS 17+ SwiftUI app importing both verified packages directly, handling `ContinuousClock` ticks, haptics, audio chimes, `isIdleTimerDisabled`, and local JSON persistence.

By the end of this tutorial, the exact Swift code proven by Dafny is the exact Swift code running on your iPhone.

---

## Chapter 0 — Setup & Architecture

### Prerequisites
- macOS 14+ (Apple Silicon) with Xcode (Swift 6.3+)
- **Dafny 4.11.0** on your `PATH` (`dafny --version`)
- **LemmaSwift** cloned and built alongside this repository:
  ```bash
  git clone https://github.com/midspiral/LemmaSwift.git
  swift build --package-path LemmaSwift/tools
  ```
- Optional (for regenerating `TalkTimer.xcodeproj`): `brew install xcodegen`

### Configuring `lemmaswift.toml`
Every LemmaSwift project starts with `lemmaswift.toml` at the repository root:

```toml
version = 1

[[modules]]
name = "TalkTimerCore"
sourceRoot = "Sources/TalkTimerCore"
proofRoot = "Proofs/TalkTimerCore"
integerModel = "swiftChecked"
textProfile = "opaque"
sources = [
  "TalkModels.swift",
  "TalkEditor.swift",
  "EditorHistory.swift",
  "PacingEngine.swift",
  "PlaybackSession.swift",
]
compilationSources = [
  "TalkModels.swift",
  "TalkEditor.swift",
  "EditorHistory.swift",
  "PacingEngine.swift",
  "PlaybackSession.swift",
  "CodableConformances.swift",
  "TalkPresets.swift",
]
proofFiles = ["TalkTimerProofs.dfy"]

[[modules]]
name = "TalkTimerCodec"
sourceRoot = "Sources/TalkTimerCodec"
proofRoot = "Proofs/TalkTimerCodec"
integerModel = "swiftChecked"
textProfile = "asciiNoCR"
sources = ["OutlineCodec.swift"]
proofFiles = ["CodecProofs.dfy"]
```

Notice four key choices here:
1. **`integerModel = "swiftChecked"`**: Every executable `+`, `-`, `*`, `/`, and array growth in our Swift code is proven free of 64-bit signed `Int` overflow traps.
2. **`textProfile = "opaque"`**: Talk and part titles (`"Verified Swift 6 Talk 🚀"`, accents, CJK, smart quotes) are modeled as arbitrary Unicode strings via canonical NFC sequences with **zero caller premises** and **zero axioms**.
3. **`sources` vs. `compilationSources`**:
   - `sources` lists the pure files verified by LemmaSwift.
   - `compilationSources` must include every selected source plus any unverified peer files needed for Swift compilation (`CodableConformances.swift` for `Date`-stamped `RehearsalRun` snapshots and `TalkPresets.swift` for `"MM:SS"` string formatting).
4. **`proofFiles = ["TalkTimerProofs.dfy"]`**: Standalone authored Dafny proofs live alongside the auto-generated `.dfy` files and are automatically checked by `lemmaswift check`, audited by `dafny audit`, and tracked by `lemmaswift freshness`.

---

## Chapter 1 — Data Models & Smart Constructors (`TalkModels.swift`)

Open [`Sources/TalkTimerCore/TalkModels.swift`](../Sources/TalkTimerCore/TalkModels.swift).

### 1.1 Explicit Domain Bounds for `swiftChecked`
In Swift, adding two arbitrary `Int`s can trap at runtime on overflow. Under `swiftChecked`, LemmaSwift refuses to verify arithmetic unless it can prove the result stays in `Int.min ... Int.max`. Defining realistic domain limits in `TalkLimits` makes overflow proofs effortless:

```swift
public enum TalkLimits {
  public static let minPartDurationSeconds: Int = 1
  public static let maxPartDurationSeconds: Int = 14_400   // 4 hours per part
  public static let maxPartCount: Int = 100                // max planned talk: 400 hours
  public static let maxElapsedSeconds: Int = 86_400        // 24 hours max playback session
  public static let maxBonusSeconds: Int = 3_600
  public static let maxToleranceSeconds: Int = 3_600
}
```

### 1.2 Overflow-Safe Structural Invariants (`//@ verify` + `//@ pure`)
Each `TalkPart` carries a planned duration plus two pacing thresholds:
- `minExpectedSeconds`: advancing earlier than this triggers an **under-time / rushing** warning.
- `warnBeforeSeconds`: entering the final `warnBeforeSeconds` triggers an amber **wrap-up** warning.

We want `minExpectedSeconds + warnBeforeSeconds <= plannedSeconds` so the under-time zone and wrap-up zone never overlap. Notice how we write `isValid`:

```swift
//@ verify
//@ pure
public var isValid: Bool {
  plannedSeconds >= TalkLimits.minPartDurationSeconds
    && plannedSeconds <= TalkLimits.maxPartDurationSeconds
    && minExpectedSeconds >= 0
    && warnBeforeSeconds >= 0
    && minExpectedSeconds <= plannedSeconds
    && warnBeforeSeconds <= plannedSeconds - minExpectedSeconds
}
```

Why `warnBeforeSeconds <= plannedSeconds - minExpectedSeconds` instead of `minExpectedSeconds + warnBeforeSeconds <= plannedSeconds`?
Because `isValid` is **executable Swift code**! If a caller ever constructed a corrupted `TalkPart` with `minExpectedSeconds = Int.max` and `warnBeforeSeconds = 1`, `minExpectedSeconds + warnBeforeSeconds` would trap with a 64-bit overflow *inside `isValid` itself*! LemmaSwift under `swiftChecked` immediately catches that and guides you to the subtraction form, which is guaranteed overflow-free once `0 <= minExpectedSeconds <= plannedSeconds`.

### 1.3 SwiftUI-Ready Value Types (`Codable, Equatable, Hashable, Identifiable, Sendable`)
Because LemmaSwift whitelists standard Swift marker and synthesized protocols (`Codable`, `Equatable`, `Hashable`, `Identifiable`, `Sendable`), `TalkPart`, `TalkPlan`, and `CompletedPartRecord` conform directly inside `TalkTimerCore`—so SwiftUI's `ForEach(talk.parts)` and JSON persistence work straight out of the box with zero wrapper types!

### 1.4 Typed `throws(TalkTimerError)` Smart Constructors
Because Swift 6 typed throws (`throws(E)`) lowers cleanly to `Result<T, E>` in LemmaSwift, smart constructors like `TalkPart.make(...)` and `TalkPlan.make(...)` prove that any `.success(let v)` return satisfies `v.isValid`:

```swift
//@ verify
//@ ensures switch \result {
//@   case .success(let p): p.isValid && p.id == id && p.plannedSeconds == plannedSeconds;
//@   case .failure: true
//@ }
public static func make(...) throws(TalkTimerError) -> TalkPart
```

---

## Chapter 2 — Part-List Edits & Your First Dafny Proof (`TalkEditor.swift`)

Open [`Sources/TalkTimerCore/TalkEditor.swift`](../Sources/TalkTimerCore/TalkEditor.swift).

When a speaker drags a part from position `sourceIndex` to `destinationIndex` in SwiftUI, we want three ironclad guarantees:
1. Every part remains valid and all part `UUID`s stay pairwise distinct.
2. The moved part lands at `destinationIndex`.
3. **No part is lost, duplicated, or altered, and the talk's total duration does not change by a single second.**

### 2.1 Proving `perm` with Adjacent Swaps
`TalkEditor.movePart` uses a small verified helper `swapAdjacent(_:at:)` inside a loop:

```swift
//@ verify
//@ requires plan.isValid
//@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
//@ ensures switch \result { case .success(let next): 0 <= sourceIndex && sourceIndex < plan.parts.count && 0 <= destinationIndex && destinationIndex < plan.parts.count && next.isValid && next.parts.count == plan.parts.count && next.parts[destinationIndex] == plan.parts[sourceIndex] && perm(next.parts, plan.parts) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure: true }
public static func movePart(from sourceIndex: Int, to destinationIndex: Int, in plan: TalkPlan) throws(TalkTimerError) -> TalkPlan
```

In LemmaSwift specifications, `perm(a, b)` lowers to Dafny's `multiset(a) == multiset(b)`.

### 2.2 Proving Total Duration Conservation in `TalkTimerProofs.dfy`
How do we go from `perm(next.parts, plan.parts)` to **"total planned duration is strictly conserved"**? That requires mathematical induction over multisets—which is where standalone `proofFiles` shine!

Open [`Proofs/TalkTimerCore/TalkTimerProofs.dfy`](../Proofs/TalkTimerCore/TalkTimerProofs.dfy):

```dafny
ghost function SumPlanned(parts: seq<TalkPart>): int
  decreases |parts|
{
  if |parts| == 0 then 0
  else SumPlanned(parts[..|parts| - 1]) + (parts[|parts| - 1].plannedSeconds as int)
}

lemma PermutationConservesSumPlanned(a: seq<TalkPart>, b: seq<TalkPart>)
  requires Perm(a, b)
  ensures SumPlanned(a) == SumPlanned(b)
  decreases |a|
{
  if |a| == 0 {
    assert |multiset(b)| == |multiset(a)| == 0;
    assert |b| == 0;
  } else {
    var last := a[|a| - 1];
    var aPrefix := a[..|a| - 1];
    assert last in multiset(b);
    var idx :| 0 <= idx < |b| && b[idx] == last;
    var bWithout := b[..idx] + b[idx + 1..];
    MultisetRemoveIndex(b, idx);
    assert multiset(aPrefix) == multiset(a) - multiset{last};
    assert multiset(bWithout) == multiset(b) - multiset{last};
    PermutationConservesSumPlanned(aPrefix, bWithout);
    SumPlannedRemoveIndex(b, idx);
  }
}
```

Then `MovePartConservesTotalDuration` invokes the translated Swift method `TalkEditor_movePart` directly and concludes `SumPlanned(next.parts) == SumPlanned(plan.parts)` with **zero axioms**.

---

## Chapter 3 — Pacing Math & Rollover Conservation (`PacingEngine.swift`)

Open [`Sources/TalkTimerCore/PacingEngine.swift`](../Sources/TalkTimerCore/PacingEngine.swift).

TalkTimer warns speakers about **both** talking too much and talking too little:
- **`PartPaceStatus`**: `.onTrack` → `.wrapUp` → `.overtime` (proven **monotone** in `PartPaceStatusMonotone` as elapsed time increases).
- **`PartCompletionVerdict`**: `.underTime` (finished below `minExpectedSeconds`), `.onTarget`, or `.overTime` (proven **exhaustive and disjoint** in `CompletionVerdictTrichotomy`).
- **`SchedulePaceStatus`**: `.ahead(seconds:)` (*"Slow down"*), `.onSchedule`, or `.behind(seconds:)` (*"Speed up"*).

### Adaptive Rollover & Exact Budget Conservation
In **Adaptive Rollover** mode, if you bank `30s` by finishing earlier parts early (or accumulate `30s` of debt), `PacingEngine.rolloverAdjustment` splits `delta = -completedDriftSeconds` evenly across the `m` remaining parts with quotient `q = delta / m` and remainder `r = delta - q * m` absorbed by the current part:

$$\text{adj}_{\text{current}} + (m - 1) \cdot \text{adj}_{\text{other}} = (q + r) + (m - 1) q = \Delta = -\text{completedDrift}$$

In `TalkTimerProofs.dfy`, `UnclampedRolloverConservesTalkBudget` proves that whenever no remaining part hits the 1-second floor:

$$\text{completedActual} + \sum_{j=k}^{n-1} \text{effectiveBudget}(j) = \sum_{i=0}^{n-1} \text{planned}(i)$$

### Practical Tip: Isolating Nonlinear Arithmetic with `//@ opaque`
`rolloverAdjustment` uses integer division (`delta / remainingPartCount`) and multiplication (`quotient * remainingPartCount`). If every mutating state-machine method unfolded that nonlinear division directly into Z3, verification times would spike.

Notice how `PacingEngine.swift` avoids this cleanly using `//@ opaque`:
- Both `rolloverAdjustment` and `effectivePartBudget` are marked `//@ pure` + `//@ opaque`, emitting Dafny `function {:opaque}` declarations whose `//@ ensures` bounds (`1 <= \result <= 1_443_600`) remain visible to every caller while hiding the nonlinear division body.
- Imperative callers in `PlaybackSession` call `PacingEngine.effectivePartBudget` directly (no wrapper method needed!) and verify in a fraction of a second.
- Flagship algebraic lemmas in `TalkTimerProofs.dfy` (`RolloverAdjustmentsSumToNegativeDrift`, `UnclampedRolloverConservesTalkBudget`) explicitly opt in with `reveal PacingEngine_rolloverAdjustment();` and `reveal PacingEngine_effectivePartBudget();`.

---

## Chapter 4 — State Machines, `\old`, and Alert Deduplication (`PlaybackSession.swift`)

Open [`Sources/TalkTimerCore/PlaybackSession.swift`](../Sources/TalkTimerCore/PlaybackSession.swift).

### 4.1 Pure Monotonic Time Injection
`PlaybackSession` never calls `Date()` or `ContinuousClock.now`. Instead, every transition receives an explicit integer timestamp `nowSeconds: Int`. This makes the state machine 100% deterministic and trivial to reason about in Dafny and unit tests.

### 4.2 Global Time Conservation
`PlaybackSession.isValid` tracks exact recursive sums `sumCompletedActual(completedParts)` and `sumCompletedPlanned(completedParts)` and enforces:

```swift
completedActualSeconds == PlaybackSession.sumCompletedActual(completedParts)
  && completedActualSeconds + currentPartElapsedSeconds == totalElapsedSeconds
```

Every `mutating` method (`start`, `tick`, `pause`, `resume`, `advancePart`, `rewindPart`, `extendCurrentPart`, `finishEarly`, `reset`) proves it preserves `isValid`:
- **`pause` / `resume`**: `resume` proves `totalElapsedSeconds == \old(totalElapsedSeconds)` and `currentPartElapsedSeconds == \old(currentPartElapsedSeconds)` — pausing for 10 minutes adds **0 seconds** to your talk.
- **`rewindPart` (Undo accidental double-tap)**: pops the last `CompletedPartRecord`, folds any seconds spent on the accidentally-entered part back into the previous part, and proves exact time conservation (`RewindAfterAdvanceConservesTotalTime`).

### 4.3 Eliminating Haptic Spam with Alert Latches
A notorious timer bug is firing a haptic buzz on every 1-second tick once a speaker crosses into overtime. `PlaybackSession` maintains four latches (`firedPartWrapUp`, `firedPartOvertime`, `firedTalkWrapUp`, `firedTalkOvertime`), and `tick(at:)` formally proves:

```swift
//@ ensures \old(firedPartWrapUp) ==> (firedPartWrapUp && \result.allSatisfy { !PlaybackSession.isPartWrapUpAlert($0) })
//@ ensures \old(firedPartOvertime) ==> (firedPartOvertime && \result.allSatisfy { !PlaybackSession.isPartOvertimeAlert($0) })
//@ ensures \old(firedTalkWrapUp) ==> (firedTalkWrapUp && \result.allSatisfy { !PlaybackSession.isTalkWrapUpAlert($0) })
//@ ensures \old(firedTalkOvertime) ==> (firedTalkOvertime && \result.allSatisfy { !PlaybackSession.isTalkOvertimeAlert($0) })
```

And if the speaker taps **`+30s`** (`extendCurrentPart(by: 30)`), `firedPartOvertime` is cleared **only** if the extended budget moves them strictly back out of overtime (`currentPartElapsedSeconds < newBudget`) so they get warned again if they overrun the extension too.

---

## Chapter 5 — Hands-On Labs: Watching LemmaSwift Catch Real Bugs

Try introducing each of these three realistic bugs temporarily and running:

```bash
../LemmaSwift/tools/.build/debug/lemmaswift check --config lemmaswift.toml
```

*(Revert each edit after observing the counterexample!)*

### Lab 1 — Haptic Spam Regression (Missing Alert Latch)
In `Sources/TalkTimerCore/PlaybackSession.swift`, inside `tick(at:)`, comment out the `if !firedPartOvertime` guard:
```swift
if status == .overtime {
  firedPartOvertime = true
  firedPartWrapUp = true
  alerts.append(.partOvertime(partId: part.id, overtimeSeconds: currentPartElapsedSeconds - budget))
}
```
Run `lemmaswift check`. Dafny immediately rejects `tick` on the postcondition:
`ensures \old(firedPartOvertime) ==> ... \result.allSatisfy { !PlaybackSession.isPartOvertimeAlert($0) }` — catching the repeated-buzz bug before you ever build the app!

### Lab 2 — Lost Time on Accidental-Tap Undo
In `Sources/TalkTimerCore/PlaybackSession.swift`, inside `rewindPart(at:)`, change:
```swift
currentPartElapsedSeconds = previous.actualSeconds + currentPartElapsedSeconds
```
to:
```swift
currentPartElapsedSeconds = previous.actualSeconds
```
(forgetting the seconds spent on the accidentally-entered part before hitting Undo). Run `lemmaswift check`. Dafny immediately flags `PlaybackSession.isValid` failing `completedActualSeconds + currentPartElapsedSeconds == totalElapsedSeconds`!

### Lab 3 — 64-Bit Overflow in Executable `isValid`
In `Sources/TalkTimerCore/TalkModels.swift`, inside `TalkPart.isValid`, change:
```swift
&& minExpectedSeconds <= plannedSeconds
&& warnBeforeSeconds <= plannedSeconds - minExpectedSeconds
```
back to:
```swift
&& minExpectedSeconds + warnBeforeSeconds <= plannedSeconds
```
Run `lemmaswift check`. Under `swiftChecked`, Dafny immediately fails the generated 64-bit bounds assertion `-9223372036854775808 <= tmp <= 9223372036854775807` because `minExpectedSeconds` and `warnBeforeSeconds` are arbitrary `Int`s until bounded!

---

## Chapter 6 — Generics & Multi-Module Text Codecs (`EditorHistory.swift` & `OutlineCodec.swift`)

### 6.1 Generic Bounded Undo/Redo (`Sources/TalkTimerCore/EditorHistory.swift`)
Open [`Sources/TalkTimerCore/EditorHistory.swift`](../Sources/TalkTimerCore/EditorHistory.swift).

LemmaSwift supports `Equatable`-constrained generic value types (`struct EditHistory<State: Equatable>: Equatable`), lowered directly to Dafny `datatype EditHistory<State(==)>`. By giving `undo()` and `redo()` exact prefix-slice postconditions, [`Proofs/TalkTimerCore/TalkTimerProofs.dfy`](../Proofs/TalkTimerCore/TalkTimerProofs.dfy) proves:
- `RecordThenUndoRestoresPreviousState<T(==)>`
- `UndoThenRedoIsExactInverse<T(==)>` (`h2 == h0` bit-for-bit!)
- `RedoThenUndoIsExactInverse<T(==)>`

Notice one subtle Swift 6 detail: `extension EditHistory: Sendable where State: Sendable {}` is placed in the **same file** (`EditorHistory.swift`) as an empty conditional conformance extension, satisfying both Swift 6 strict concurrency and LemmaSwift's nominal conformance check.

### 6.2 Multi-Module Text Profiles (`Sources/TalkTimerCodec/OutlineCodec.swift`)
Why use **two** modules in `lemmaswift.toml`?
- `TalkTimerCore` stays on `textProfile = "opaque"` so speakers can freely use emojis, accents, and CJK in talk/part titles with zero caller premises.
- `TalkTimerCodec` opts into `textProfile = "asciiNoCR"` strictly for parsing and formatting `"M:SS"` durations and `"Title | M:SS"` outline lines (with `TalkStore` sanitizing clipboard/pasted text to ASCII at the boundary).

In [`Proofs/TalkTimerCodec/CodecProofs.dfy`](../Proofs/TalkTimerCodec/CodecProofs.dfy), we prove:
- `FormatThenParseDurationRoundTrip`: for **every** duration `1 <= s <= 14_400`, `parseDuration(formatDuration(s)) == .success(s)`.
- `FormatThenParseOutlineLineRoundTrip`: for **every** valid trimmed ASCII title without `'|'` and every valid duration, `parseOutlineLine(formatOutlineLine(title, s)) == .success(ParsedOutlinePart(title, s))`.

> **Proof-Engineering Tip (Quantifier-Free Specs)**: Rather than putting 3- or 4-nested `forall` quantifiers in `parseDuration` / `parseOutlineLine` postconditions (which causes SMT trigger explosion), we define pure deterministic spec helpers (`canonicalColonSeconds`, `firstPipeIndex`, `canonicalOutlinePart`) so every method verifies in milliseconds!

---

## Chapter 7 — Shipping on iPhone (`App/TalkTimerApp`)

Because `TalkTimerCore` is a standard Swift Package (`Package.swift`), wiring it into a native iPhone app takes zero translation layers:

1. [`project.yml`](../project.yml) declares a single-target iOS 17+ SwiftUI app (`TalkTimer`) depending on the local `TalkTimerCore` package.
2. [`App/TalkTimerApp/State/StageController.swift`](../App/TalkTimerApp/State/StageController.swift) bridges `ContinuousClock` → monotonic integer seconds → `session.tick(at:)`, plays distinct haptic patterns for `.partWrapUp`, `.partOvertime`, and `.partUnderTime`, and keeps the screen awake (`UIApplication.shared.isIdleTimerDisabled = true`) during live playback.
3. [`App/TalkTimerApp/State/TalkStore.swift`](../App/TalkTimerApp/State/TalkStore.swift) persists talks and `RehearsalRun` history as JSON while routing every part addition, update, deletion, reorder, and actual-sync through the verified `TalkEditor`.

### Running the Full Verification Gate & Launching on iPhone

Run all 5 verification & build checks in one command:

```bash
./verify.sh
```

Then open and run on your iPhone or iOS Simulator in Xcode:

```bash
xcodegen generate
open TalkTimer.xcodeproj
```

Select an iPhone Simulator (or your connected iPhone) and press **⌘R**!
