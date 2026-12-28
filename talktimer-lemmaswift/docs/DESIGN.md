# TalkTimer — Product, Architecture & Verification Design

**Repository**: `talktimer-tutorial-lemmaswift`  
**Platform**: iPhone (iOS 17.0+, Swift 6, SwiftUI)  
**Verification**: [LemmaSwift](https://github.com/midspiral/LemmaSwift) (`swiftChecked` + `opaque` Unicode text, Dafny 4.11, 0 `dafny audit` findings)

---

## 1. Vision & Goals

**TalkTimer** is a stage-ready iPhone talk rehearsal and presentation timer built from the ground up as an end-to-end **LemmaSwift tutorial case study**.

A speaker can:
1. Quickly assemble an ordered **part list** for any talk (e.g., *Hook 1:30*, *Problem 3:00*, *Live Demo 6:00*, *Takeaways 2:00*, *Q&A 3:00*), optionally set a total talk slot budget, and reorder or tune parts in seconds.
2. Play the talk back on an iPhone on a podium or in hand, receiving unmistakable visual, haptic, and optional audio cues whenever they are **running over time** *or* **running too fast (under time)**—both for the current part and relative to the overall talk schedule.
3. Review a post-talk **Rehearsal Summary** comparing planned vs. actual time per part, and optionally sync planned targets to actual timings in one tap.

### Tutorial Goals
As a companion to [`docs/TUTORIAL.md`](TUTORIAL.md), every architectural choice balances two goals:
- **Real iPhone polish**: A genuinely useful, distraction-free speaker tool—not a toy demo.
- **High-signal formal verification**: Every verified invariant prevents a real, concrete timer bug (overflow, lost seconds across pause/resume/rewind, broken total duration after reordering, overlapping pace thresholds, or buzzing the speaker's hand every second in overtime).

---

## 2. User Experience & Screens

The iPhone app has four focused surfaces:

### 2.1 Talks Library (`TalksLibraryView`)
- Clean list of saved talks showing title, part count, total planned duration, pacing mode pill (`Fixed` / `Adaptive`), and optional target slot indicator (e.g., `14:30 / 15:00 slot`).
- Quick actions:
  - Tap a talk to open the **Part-List Editor**, or tap the inline **Play** button to launch straight into **Stage Playback**.
  - Create a new blank talk or start from built-in presets:
    - **Lightning Talk (5:00)** — *Hook (0:45), Core Idea (1:45), Demo (1:30), Takeaway (1:00)*
    - **Conference Talk (20:00)** — *Opening (2:00), Context (3:00), Deep Dive (6:00), Live Demo (5:00), Wrap-Up (2:00), Q&A (2:00)*
    - **Academic Seminar (45:00)** — *Motivation (5:00), Background (8:00), Approach (12:00), Evaluation (10:00), Discussion (10:00)*
  - Swipe to delete or duplicate a talk.

### 2.2 Part-List Editor (`TalkEditorView` & `PartEditorSheet`)
- **Talk header**: Editable talk title (full Unicode/emoji supported), optional **Talk Slot Budget** toggle, **Pacing Mode** picker (`Fixed` vs. `Adaptive Rollover`), and **Schedule Tolerance** (how far ahead/behind triggers an overall pace warning, default `30s`).
- **Budget rollup bar**: Live total duration of all parts, plus visual comparison against the optional slot budget (under / exact / over).
- **Ordered part list**:
  - Each row displays accent bar, part title, planned duration (`MM:SS`), subtle min/wrap-up bounds (e.g., `min 2:15 · warn -0:30`), and optional speaker cue note.
  - Native drag-to-reorder, swipe-to-delete, duplicate, and tap-to-edit.
  - **Quick-add bar** at the bottom for adding a part with one tap + preset duration chips (`30s`, `1m`, `2m`, `3m`, `5m`, `10m`) and `±15s` / `±30s` steppers.
- **Part editor sheet**:
  - Title, optional stage cue note, color accent picker.
  - Planned duration wheel/steppers.
  - Customizable warning windows with smart defaults and automatic valid-range clamping:
    - **Under-time minimum** (`minExpectedSeconds`, default 75% of planned duration when `>= 20s`): advancing before this threshold triggers a *"Too fast / under-time"* cue.
    - **Wrap-up warning** (`warnBeforeSeconds`, default `min(30s, planned / 4)`): entering this final window triggers an amber *"Wrap up soon"* cue.

### 2.3 Stage Playback Screen (`StagePlaybackView`)
Built for instant legibility from arm's length on a dark podium (high-contrast dark canvas with ambient full-screen color tinting):

- **Top bar**:
  - Talk title, part index (`Part 2 of 5`), and **Overall Schedule Pace Pill**:
    - Cool blue/cyan: **`1:15 ahead · Slow down`** (when cumulative pace is ahead beyond tolerance)
    - Emerald green: **`On schedule`**
    - Warm coral/red: **`0:48 behind · Speed up`** (when cumulative pace is behind beyond tolerance)
  - Subtle **Total Talk Remaining** counter + Finish button.
- **Segmented Proportional Timeline (`SegmentedTimelineBar`)**:
  - Horizontal bar partitioned proportionally to each part's planned duration, color-coded by part accent, highlighting completed parts, active part progress, and overtime spill.
- **Hero Stage Area**:
  - Current part title (large, bold) + optional speaker cue note.
  - **Giant monospaced countdown / overtime readout** (tap timer to toggle Countdown vs. Elapsed view):
    - On track: crisp white/emerald (`2:14`)
    - Wrap-up window: amber glow (`0:24`)
    - Overtime: pulsing crimson with leading plus (`+0:18`)
  - Transient **Rushing / Under-time Toast** if the speaker just advanced a part significantly early (e.g., *"Finished 'Problem' 0:50 early — pace yourself"*).
  - In **Adaptive Rollover** mode, a subtle sub-caption displays the adjustment (e.g., *`Adjusted 4:00 -> 4:20 (+0:20 banked)`*).
- **Up Next Strip**: Preview of the next part's title and planned (or adjusted) duration.
- **Thumb-Friendly Bottom Controls**:
  - Large primary **Next Part** (or **Finish Talk** on the final part) button.
  - Secondary row: **Undo / Previous Part** (recovers from an accidental double-tap without losing time), **Pause / Resume**, and **`+30s`** quick live extend.
- **iPhone-Native Stage Polish**:
  - **Keep Screen Awake**: Automatically sets `UIApplication.shared.isIdleTimerDisabled = true` while playback is active and restores it on exit/finish.
  - **Distinct Haptic Patterns**:
    - *Wrap-up warning*: Single firm double-pulse (`warning` feel).
    - *Overtime crossed*: Strong triple-pulse (`error` feel).
    - *Too fast / Under-time*: Light rhythmic double-tap so the speaker knows to slow down without feeling panicked.
    - *Part advance*: Crisp mechanical click.
  - **Optional Audio Chimes**: Soft toggleable stage chimes respecting the mute toggle.
  - **Landscape & Stand Support**: Responsive layout so the iPhone works upright on a MagSafe stand or sideways on a lectern.

### 2.4 Rehearsal Summary (`RehearsalSummaryView`)
- Total planned vs. total actual duration and net variance (`-0:35 under` / `+1:12 over`).
- Per-part breakdown cards with dual bars (planned vs. actual) and color-coded verdict badge (`Under-time`, `On Target`, `Overtime`).
- Actions:
  - **Rehearse Again** (resets into playback).
  - **Sync Targets to Actuals** (creates an updated plan via the verified editor so future rehearsals reflect real timing).
  - **Save to History** (persisted locally on the talk for comparing rehearsals).

---

## 3. Pacing & Warning Mathematics

This is the core domain logic verified by LemmaSwift.

### 3.1 Time Representation & Overflow Bounds (`TalkLimits`)
All verified calculations use 64-bit Swift `Int` whole seconds under `integerModel = "swiftChecked"`. Every input is constrained to realistic talk bounds so every sum, difference, and ratio is **provably free of 64-bit integer overflow**:

| Constant | Value | Rationale |
| --- | ---: | --- |
| `minPartDurationSeconds` | `1` | Allows short cues & fast live testing |
| `maxPartDurationSeconds` | `14_400` | 4 hours per part |
| `maxPartCount` | `100` | Max planned talk: `1,440,000`s (400 hours) |
| `maxElapsedSeconds` | `86_400` | 24 hours max playback session |
| `maxBonusSeconds` | `3_600` | Up to 1 hour of live `+30s` extensions per part |
| `maxToleranceSeconds` | `3_600` | Schedule drift tolerance cap |

The iOS presentation layer uses `ContinuousClock` to track sub-second fractions smoothly across pauses/resumes and feeds monotonic integer seconds into `TalkTimerCore`.

### 3.2 Part Threshold Invariant
Every `TalkPart` satisfies:

$$1 \le \text{plannedSeconds} \le 14{,}400$$
$$0 \le \text{minExpectedSeconds}, \quad 0 \le \text{warnBeforeSeconds}$$
$$\text{minExpectedSeconds} + \text{warnBeforeSeconds} \le \text{plannedSeconds}$$

Because `minExpectedSeconds <= plannedSeconds - warnBeforeSeconds`, the four timing regions of a part are **strictly ordered and never overlap**:

```text
0              minExpected        planned - warnBefore        planned           +∞
|--- under-time ---|--- sweet spot ---|--- wrap-up (amber) ---|--- overtime (red) --->
```

When a user edits a part's `plannedSeconds`, a verified helper (`TalkPart.clampedThresholds`) preserves the invariant automatically.

### 3.3 Pacing Modes: Fixed vs. Adaptive Rollover
Suppose a talk has $n$ parts with planned durations $p_0, \dots, p_{n-1}$ (total $T = \sum_{i=0}^{n-1} p_i$), and the speaker is currently on part $k$ ($0 \le k < n$) having completed parts $0 \dots k-1$ with actual durations $a_0, \dots, a_{k-1}$.

- **Completed drift**:
  $$D_{\text{done}} = \sum_{i=0}^{k-1} a_i - \sum_{i=0}^{k-1} p_i$$
  - $D_{\text{done}} < 0$: **Ahead of schedule** (banked $-D_{\text{done}}$ seconds).
  - $D_{\text{done}} > 0$: **Behind schedule** ($D_{\text{done}}$ seconds in debt).
- **Effective budget for remaining parts $j \in [k, n)$** (with $m = n - k$ remaining parts and adjustment pool $\Delta = -D_{\text{done}}$):
  - **`.fixed` mode**:
    $$\text{effective}(j) = p_j + (\text{bonusSeconds if } j = k \text{ else } 0)$$
  - **`.rollover` mode**:
    Split $\Delta$ across the $m$ remaining parts using integer quotient $q = \Delta / m$ and remainder $r = \Delta - q \cdot m$ (where the remainder $r$ is absorbed by the current part $k$):
    $$\text{rawEffective}(k) = p_k + q + r, \qquad \text{rawEffective}(j) = p_j + q \;\; (j > k)$$
    $$\text{effective}(j) = \max(1, \text{rawEffective}(j)) + (\text{bonusSeconds if } j = k \text{ else } 0)$$

**Key Proven Theorem (Rollover Budget Conservation)**:
Whenever no remaining part is squeezed below the 1-second floor (and `bonusSeconds == 0`):
$$\sum_{i=0}^{k-1} a_i + \sum_{j=k}^{n-1} \text{effective}(j) = \sum_{i=0}^{n-1} p_i = T$$
And unconditionally (even when clamped): every remaining part has $\text{effective}(j) \ge 1$.

### 3.4 Live Status & Under/Over-Time Warnings
1. **Current-Part Live Pace (`PartPaceStatus`)**:
   Let $B = \text{effective}(k)$, $w = \min(\text{part.warnBeforeSeconds}, B)$, and $e = \text{currentPartElapsed}$:
   - `.onTrack`: $e < B - w$
   - `.wrapUp`: $B - w \le e < B$
   - `.overtime`: $e \ge B$
2. **Part Completion Verdict (`PartCompletionVerdict`)** (evaluated on `advancePart` / `finishEarly`):
   - `.underTime`: $e < \text{part.minExpectedSeconds}$ (triggers the **rushing / under-time** alert!)
   - `.onTarget`: $\text{part.minExpectedSeconds} \le e \le B$
   - `.overTime`: $e > B$
3. **Overall Schedule Pace (`SchedulePaceStatus`)**:
   Live projected drift combines completed drift plus any current-part overtime (without falsely counting an unstarted part as "ahead"):
   $$D_{\text{live}} = D_{\text{done}} + \max(0, e - p_k)$$
   With talk-level `scheduleToleranceSeconds` ($\tau \ge 0$):
   - `.ahead(seconds: -D_live)`: $D_{\text{live}} < -\tau$ (*"Ahead of schedule — slow down"*)
   - `.behind(seconds: D_live)`: $D_{\text{live}} > \tau$ (*"Behind schedule — speed up"*)
   - `.onSchedule`: $-\tau \le D_{\text{live}} \le \tau$

### 3.5 Edge-Triggered Alerts (No Haptic Spam)
`PlaybackSession` maintains per-part and per-talk alert latches (`firedPartWrapUp`, `firedPartOvertime`, `firedTalkWrapUp`, `firedTalkOvertime`).
- `tick(at:)` returns `[PlaybackAlert]`, emitting each latch-guarded alert **at most once** when the threshold is crossed.
- `advancePart(at:)` resets per-part latches for the new part and emits `.partUnderTime(partId:shortBySeconds:)` if the completed part finished under `minExpectedSeconds`.
- `extendCurrentPart(by:)` increases `currentPartBonusSeconds` and re-arms `firedPartOvertime` only if the extended budget moves the speaker strictly back out of overtime (`currentPartElapsed < newEffectiveBudget`).

---

## 4. Architecture: Verified Core / Imperative Shell

```mermaid
flowchart LR
    subgraph Shell["App/TalkTimerApp (iOS SwiftUI Shell — Unverified)"]
        UI["SwiftUI Views\n(Library, Editor, Stage, Summary)"]
        Ctrl["StageController\n(ContinuousClock, Haptics,\nChimes, IdleTimer)"]
        Store["TalkStore\n(JSON Persistence)"]
    end

    subgraph Core["Sources/TalkTimerCore (Swift 6 Package — Verified by LemmaSwift)"]
        Models["TalkModels.swift\n(Types, Bounds, Smart Inits)"]
        Editor["TalkEditor.swift\n(CRUD, Reorder, Sync Actuals)"]
        Pacing["PacingEngine.swift\n(Drift, Rollover, Pace Status)"]
        Session["PlaybackSession.swift\n(State Machine, Alerts)"]
        Helpers["compilationSources\n(Codable, Formatting, Presets)"]
    end

    subgraph Proofs["Proofs/TalkTimerCore (Dafny 4.11)"]
        Gen["*.dfy.gen & *.dfy\n(Auto-generated + Merged)"]
        Custom["TalkTimerProofs.dfy\n(Authored Inductive Lemmas)"]
    end

    UI --> Store
    UI --> Ctrl
    Store --> Editor
    Ctrl --> Session
    Session --> Pacing
    Editor --> Models
    Pacing --> Models
    Core -. "lemmaswift check\n+ dafny audit (0 findings)" .-> Proofs
```

### Playback State Machine

```mermaid
stateDiagram-v2
    [*] --> idle : init(plan)
    idle --> running : start(at)
    running --> running : tick(at) / advancePart(at) / rewindPart(at) / extendCurrentPart(by)
    running --> paused : pause(at)
    paused --> running : resume(at)
    paused --> paused : advancePart(at) / rewindPart(at) / extendCurrentPart(by)
    running --> finished : advancePart(last) / finishEarly(at)
    paused --> finished : advancePart(last) / finishEarly(at)
    finished --> idle : reset()
```

### Boundary Rules
- **Verified Core (`Sources/TalkTimerCore`)**:
  - 100% pure value semantics (`struct` and `enum`), deterministic, zero I/O, zero `Date()` or `ContinuousClock` calls, zero floating-point arithmetic.
  - Verified with `integerModel = "swiftChecked"` and `textProfile = "opaque"` (full Unicode strings for titles/notes with zero caller premises).
  - Directly imported by the iOS app target—the exact Swift code that runs on the user's iPhone is the exact Swift code verified by Dafny.
- **Unverified Support Files (`compilationSources`)**:
  - `CodableConformances.swift`: empty protocol conformance extensions (`Codable`, `Identifiable`, `Sendable`) so SwiftUI views and JSON storage use verified types directly with zero wrapper boilerplate.
  - `TalkPresets.swift`: formatted `"MM:SS"` / `"+MM:SS"` display strings (uses Swift string formatting) and built-in starter talk presets built via the verified constructors.
- **Imperative Shell (`App/TalkTimerApp`)**:
  - `@Observable` `TalkStore` persists talks and rehearsal runs as JSON in the app's Documents directory.
  - `@Observable` `StageController` bridges `ContinuousClock` -> monotonic integer `nowSeconds` -> `PlaybackSession`, dispatches returned `[PlaybackAlert]` values to `UINotificationFeedbackGenerator` / `UIImpactFeedbackGenerator` and optional chimes, and manages `isIdleTimerDisabled`.

---

## 5. Verification Plan & Proof Matrix

All verification lives in a single configured LemmaSwift module (`TalkTimerCore`) in `lemmaswift.toml`:

```toml
version = 1

[[modules]]
name = "TalkTimerCore"
sourceRoot = "Sources/TalkTimerCore"
proofRoot = "Proofs/TalkTimerCore"
integerModel = "swiftChecked"
textProfile = "opaque"
sources = ["TalkModels.swift", "TalkEditor.swift", "PacingEngine.swift", "PlaybackSession.swift"]
compilationSources = ["TalkModels.swift", "TalkEditor.swift", "PacingEngine.swift", "PlaybackSession.swift", "CodableConformances.swift", "TalkPresets.swift"]
proofFiles = ["TalkTimerProofs.dfy"]
```

### Key Formal Properties to Prove

| Module File | Declarations | Proven Theorems & Invariants |
| --- | --- | --- |
| `TalkModels.swift` | `TalkPart`, `TalkPlan`, `clampedThresholds`, `totalPlannedSeconds` | Smart constructors enforce valid durations, non-overlapping thresholds (`minExpected + warnBefore <= planned`), distinct part `UUID`s, and 64-bit overflow-free `totalPlannedSeconds`. |
| `TalkEditor.swift` | `appendPart`, `updatePart`, `removePart`, `movePart`, `applyActualDurations` | **Plan validity preservation** across all edits; **`movePart` is an exact permutation** (`perm`) that **strictly conserves `totalPlannedSeconds`** (proved via inductive multiset-sum lemma in `TalkTimerProofs.dfy`); `removePart` reduces `totalPlannedSeconds` by exactly the removed part's duration; `appendPart` rejects duplicate `UUID`s via typed `throws(TalkTimerError)`. |
| `PacingEngine.swift` | `completedPlannedSeconds`, `completedActualSeconds`, `completedDriftSeconds`, `effectivePartBudget`, `partPaceStatus`, `schedulePaceStatus`, `completionVerdict` | **Mutual exclusion & exhaustiveness** of pace statuses; **monotonicity** of `partPaceStatus` as elapsed time grows; **positive effective budget** (`>= 1`) in both `.fixed` and `.rollover` modes; **exact talk-budget conservation** under unclamped rollover (proved in `TalkTimerProofs.dfy`); overflow-free drift arithmetic. |
| `PlaybackSession.swift` | `init`, `start`, `tick`, `pause`, `resume`, `advancePart`, `rewindPart`, `extendCurrentPart`, `finishEarly`, `reset` | **Global Time Conservation**: `sumActual(completedParts) + currentPartElapsed == totalElapsedSeconds` holds inductively across *every* transition (`tick`, `pause`, `resume`, `advancePart`, `rewindPart`, `finishEarly`); **pause invariance** (pausing and resuming never adds paused wall time); **at-most-once alert firing** (latches prevent duplicate wrap-up/overtime alerts within a part or talk); **under-time alert soundness** (emitted iff advancing with `actual < minExpected`). |

### Verification Gate (`verify.sh`)
Every build must pass all five checks cleanly:
1. `lemmaswift check --config lemmaswift.toml` (Swift 6 typecheck + SourceKit + Dafny verification, 0 errors)
2. `dafny audit Proofs/TalkTimerCore/dfyconfig.toml` (**0 findings** — zero axioms, zero `assume`)
3. `lemmaswift freshness --config lemmaswift.toml` (manifest matches generated proofs)
4. `swift test` (native Swift 6 test suite for `TalkTimerCore`)
5. `xcodebuild -project TalkTimer.xcodeproj -scheme TalkTimer -destination 'generic/platform=iOS Simulator' build` (zero-warning iOS app build)

---

## 6. Repository Layout

```text
talktimer-tutorial-lemmaswift/
├── README.md
├── docs/
│   ├── DESIGN.md                     # This document
│   └── TUTORIAL.md                   # Step-by-step LemmaSwift tutorial (Chapters 0–6)
├── lemmaswift.toml
├── Package.swift
├── project.yml                       # XcodeGen specification for TalkTimer.xcodeproj
├── verify.sh                         # End-to-end verification + test + iOS build script
├── Sources/
│   └── TalkTimerCore/
│       ├── TalkModels.swift
│       ├── TalkEditor.swift
│       ├── PacingEngine.swift
│       ├── PlaybackSession.swift
│       ├── TalkPresets.swift
│       └── CodableConformances.swift
├── Proofs/
│   └── TalkTimerCore/
│       ├── TalkTimerProofs.dfy
│       ├── dfyconfig.toml
│       ├── proof-manifest.json
│       └── *.dfy / *.dfy.gen
├── Tests/
│   └── TalkTimerCoreTests/
│       └── TalkTimerCoreTests.swift
└── App/
    └── TalkTimerApp/
        ├── TalkTimerApp.swift
        ├── State/
        │   ├── TalkStore.swift
        │   └── StageController.swift
        ├── Views/
        │   ├── TalksLibraryView.swift
        │   ├── TalkEditorView.swift
        │   ├── PartEditorSheet.swift
        │   ├── StagePlaybackView.swift
        │   ├── SegmentedTimelineBar.swift
        │   └── RehearsalSummaryView.swift
        └── Resources/
            └── Assets.xcassets
```

---

## 7. Tutorial Outline (`docs/TUTORIAL.md`)

`docs/TUTORIAL.md` walks a Swift developer from zero to a formally verified iPhone app:

- **Chapter 0 — Setup & Philosophy**: Installing LemmaSwift & Dafny, configuring `lemmaswift.toml`, choosing `swiftChecked` + `opaque` strings, and designing the Verified Core / Imperative Shell boundary.
- **Chapter 1 — Data Models & Smart Constructors (`TalkModels.swift`)**: Writing your first `//@ verify` and `//@ pure` declarations, `UUID` uniqueness, typed `throws(TalkTimerError)`, and overflow-safe sums.
- **Chapter 2 — Part-List Edits & Your First Dafny Proof (`TalkEditor.swift`)**: Using `perm(a, b)` for `movePart`, running `lemmaswift regen`, authoring an inductive multiset-sum lemma in `TalkTimerProofs.dfy`, and verifying with `dafny audit`.
- **Chapter 3 — Pacing Math & Rollover Conservation (`PacingEngine.swift`)**: Proving status exhaustiveness, monotonicity, and budget conservation across Fixed and Adaptive Rollover modes.
- **Chapter 4 — State Machines, `\old`, and Alert Deduplication (`PlaybackSession.swift`)**: Verifying `mutating` methods, proving global time conservation across pause/resume/advance/rewind, and eliminating haptic spam.
- **Chapter 5 — Watching LemmaSwift Catch Real Bugs**: Three hands-on "break it on purpose" labs (duplicate alert firing, lost seconds on rewind, and 64-bit integer overflow) showing exact LemmaSwift diagnostics.
- **Chapter 6 — Shipping on iPhone (`App/TalkTimerApp`)**: Wiring `TalkTimerCore` into SwiftUI via XcodeGen, building the monotonic clock + haptics shell, and running `./verify.sh`.
