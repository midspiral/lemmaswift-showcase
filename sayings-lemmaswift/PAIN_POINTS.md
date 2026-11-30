# LemmaSwift Pain Points Report — `sayings-lemmaswift`

This report logs every concrete pain point encountered while building and formally verifying **Sayings** (a greenfield SwiftUI mobile app with `Codable` / `Identifiable` / `Sendable` / `CaseIterable` models, stratified random scheduling, quiet-window arithmetic, shuffle-bag rotation, and an Elm/TCA reducer) on LemmaSwift's `value-semantics-core` branch.

---

## What Worked Surprisingly Smoothly

Before listing pain points, several things that previously broke or required ugly workarounds worked on the **first try**:

- **Real SwiftUI model conformances**: `Identifiable`, `Codable`, `Equatable`, `Hashable`, `Sendable`, and `CaseIterable` on `Saying`, `QuietWindow`, `SchedulePolicy`, `ScheduledReminder`, `CadencePreset`, and `AppState` passed `NominalModels` with zero friction and serialized cleanly with `JSONEncoder`/`JSONDecoder`.
- **Arithmetic & quiet-hour proofs**: `nextPrngSeed`, `prngIndex`, `minuteOfDay`, `projectOutOfQuietHours` (including overnight `22:00-08:00` wrap-around), `computeWindowFireMinute` (stratified floor + min-gap + non-quiet), and all `drawNextSaying` bounds obligations verified automatically with zero manual proof hints.
- **Dafny caught a real missing invariant**: `markDelivered` failed verification until we strengthened `AppState.isValid` so every `deck` and `upcoming` saying ID is guaranteed to appear in `order` (eliminating orphan invalid entries in `sayings`).
- **Source-located diagnostics & clean Dafny naming**: every frontend rejection reported exact `file:line:column`, and Dafny staging errors mapped cleanly back to `Proofs/SayingsCore/... [Swift: <name>]` without mangled global parameter names.

---

## Pain Points Hit (Ranked by Impact)

### 1. [P0 — FIXED] Exponential expression blowup in `derivedLogicalBody`
- **Where hit**: `Scheduler.swift` (`drawNextSaying`), `AppReducer.swift` (`scheduleOne`, `reduce`).
- **What happened**: `derivedLogicalBody` in `LemmaSwift/tools/src/dafny.swift` previously inlined every `let`/`var` binding textually instead of emitting Dafny `var x := e; ...` let-expressions, duplicating `pruneDeck(...)` ~40x in `drawNextSaying` and causing `AppState_scheduleOne_ensures` to time out at 120s.
- **Fix applied**: Updated `derivedLogicalBody` with exact path-aware `countUses` so non-atomic locals used more than once along derived control paths emit `(var x := e; ...)` let-bindings while single-use temps stay cleanly inlined. `drawNextSaying`, `AppState_scheduleOne`, and `AppState_reduce` are now linear and verify in seconds.

### 2. [P0 — MITIGATED] `.map { ... }` inside complex `//@ pure` functions vs `by method` extensionality
- **Where hit**: `AppReducer.swift` (`.updatePolicy` and `.snooze` when `.map` was nested inside a multi-field datatype/tuple return of a 9-arm reducer).
- **What happened**: Dafny translates `seq(|s|, i => ...)` into two separate anonymous lambda allocations in `function` vs `by method`. When the sequence is buried inside a datatype field update inside a tuple return `(next, [syncNotifications(next.upcoming)])`, Z3 does not automatically trigger top-level sequence extensionality.
- **Clean pattern**: Putting `.map { ... }` in a 1-line `//@ pure` helper (`AppState.reprojectUpcoming`, `AppState.snoozeUpcoming`) makes `seq1 == seq2` a top-level return equality so `by method` verifies automatically with zero recursion, zero `//@ decreases`, and zero inductive lemmas! (Future compiler improvement: auto-hoist non-trivial `.map` closures in `by method` or emit an extensionality assertion on the sequence temp.)

### 3. [Design Tradeoff — Intentional] `//@ pure` postconditions (`ensures`) live on companion `lemma *_ensures`
- **Where hit**: `AppState.planUpcomingBatch` calling `scheduleOne`, `drawNextSaying` calling `nextPrngSeed`, `reprojectUpcoming` calling `projectOutOfQuietHours`.
- **Why this is intentional**: In Dafny, a `function` body is a single expression and cannot hold arbitrary multi-step induction, `forall`, or case-split proofs — `AppState_reduce_ensures` itself could not have been proved inline on `function AppState_reduce`. Emitting `ensures` on a companion `lemma <name>_ensures(...)` keeps the generated `function` valid even when postconditions require non-trivial proofs, and authors (or an AI prover) can add `<name>_ensures(...)` calls in `.dfy` whenever a caller needs those facts.

### 4. [P1 — FIXED] Definite-initialization `let x: T` rejected
- **Where hit**: `Scheduler.swift` (`let floored: Int`, `let chosenIdx: Int`) and `AppReducer.swift` (`let effectiveLast: Int?`).
- **Fix applied**: Added `.declare(id, type)` to IR/statements/transform/dafny, trusting `swiftc -typecheck`'s definite-initialization analysis. Idiomatic `let floored: Int` across `if`/`else` branches now translates and verifies directly.

### 5. [P1 — FIXED] `if let` as an expression inside closures rejected
- **Where hit**: `Scheduler.swift` (`eligibleSayingIds`, `pruneDeck`) and `AppReducer.swift` (`AppState.isValid`).
- **Fix applied**: Extended `ifExpression` in `expressions.swift` to support `OptionalBindingConditionSyntax` (`if let`/`if var`, including shorthand and comma-separated conditions) and single-`return` closure arms, lowering directly to `.optionalMatch`.

### 6. [P2 — FIXED] `asciiNoCR` text model was too restrictive for user-authored content
- **Where hit**: `SayingsStore.swift` (formerly needed `sanitizeASCII`), `ContentView.swift`.
- **Fix applied**: Added `textProfile = "opaque"` (documented in `LemmaSwift/Docs/DESIGN_OPAQUE.md`), representing any valid Swift Unicode `String` by its canonical NFC scalar sequence (`datatype SwiftText = OpaqueText(canonical: string)`), with NFC literal normalization at translation time, zero Unicode tables, zero Dafny axioms / 0 audit findings, and fail-closed rejection of `.count`/`+`/`.hasPrefix`/`.hasSuffix`.
- **Result**: `SayingsCore` now runs on `textProfile = "opaque"`, `sanitizeASCII` was deleted from `SayingsStore.swift`, and smart quotes (`“...”`), em-dashes (`—`), accents (`Sen no Rikyū`, `café` == `cafe\u{0301}`), CJK (`一期一会`), and emoji (`✨`) work natively end-to-end.

### 7. [P2] Small ergonomics: `for` loop index warnings, `DropFirst` termination, `Dictionary.values`, Dafny lambda matching
- **Unused loop index warning**: `for step in 0..<count` where `step` is only used in `//@ invariant ... <= baseCount + step` produces Swift `#NoUsage` warnings in both `swift build` and specification helper clones (breaking `-warnings-as-errors`).
- **Structural recursion through `dropFirst`**: `Array(xs.dropFirst())` lowers to `DropFirst(xs, 1)` rather than `xs[1..]`, so Dafny cannot auto-infer `decreases |xs|` and requires manual `//@ decreases xs.count`.
- **`Dictionary.values` not modeled**: Expressing "every saying in `sayings` is valid" could not be written as `sayings.values.allSatisfy { $0.isValid }`.
- **Dafny lambda equality in `SeqFilter` proofs**: In `AppState_reduce_ensures` (`.deleteSaying`), Dafny required explicitly matching `after.order == SeqFilter(self.order, pId)` before Z3 connected our proof predicate `pId` with the generated lambda `(x22: int) => (x22 != id)`.
- **Mobile platform types at the boundary**: `Date`, `UUID`, `Calendar`/`TimeZone`, and `Double` remain outside the verified core (appropriate for keeping the verifier sound, and cleanly bridged in `SayingsStore.swift` via integer epoch minutes and monotonic `Int` IDs).
