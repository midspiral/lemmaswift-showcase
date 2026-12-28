# KitchenScale Case Study: Plain Swift 6 vs. LemmaSwift — Critical Comparison

> **Experiment:** Two isolated engineering agents implemented the exact same offline iOS 17+ iPhone app (**KitchenScale**) from a single neutral specification ([`SPEC.md`](SPEC.md)) with full API design freedom (**Option A**).
> - **Arm A — Plain Swift 6:** `kitchenscale-swift/` (`KitchenScale.xcodeproj`, bundle ID `org.kitchenscale.swift.dev`)
> - **Arm B — LemmaSwift (`main` @ `61d16d9`):** [`kitchenscale-lemmaswift/`](README.md) (`KitchenScale.xcodeproj`, bundle ID `org.kitchenscale.lemmaswift.dev`, `integerModel = "swiftChecked"`, `textProfile = "opaque"`, `dafny audit` = 0 findings)
> - **Platform:** arm64 macOS 26.0, Xcode 27.3 / Apple Swift 6.4.4, Dafny 4.11.0, iOS 17.0 Simulator SDK.

---

## 1. Executive Verdict

This was **not** a strawman matchup: the Plain Swift agent built a disciplined, high-craft Swift 6 implementation (type-level `PositiveRational`, 128-bit overflow-free intermediate math, validated `Codable`, event-segment oven scheduling, 38 Swift Testing tests), and the LemmaSwift agent pushed formal verification all the way through all three domains under `swiftChecked` with **1,637 verified Dafny obligations and 0 `dafny audit` findings** (zero axioms, zero `//@ assume`, zero `//@ extern`).

The result is sharply nuanced — **each approach caught serious failure modes the other missed**:

- **Where LemmaSwift genuinely won:**
  1. Caught **6 concrete defects statically before a single test ran** (including a division-by-zero branch in `Rational.compare`, an unchecked 64-bit subtraction overflow in `delayStep`, and 2 corrupted-schedule invariant gaps).
  2. Forced `delayStep` to validate its input schedule fail-closed — **Plain Swift silently accepted corrupted schedules** (`end - start != duration`, pre-existing conflicting `.completed` oven steps, `startMinute = Int.min`) and returned broken schedules with live invariant violations.
  3. Eliminated unchecked signed arithmetic traps in the verified core — **Plain Swift crashed with `SIGTRAP` (`exit 133`)** on `MealSchedule.delayFromTargetMinutes` under extreme signed bounds.
  4. Proved universal properties over all inputs (Bézout canonical equality, exact Baker's Math weight conservation and true hydration, Mode 1 ↔ Mode 2 bijection, unbounded-`ℤ` oven rack capacity, and `delayStep` preservation).
- **Where Plain Swift genuinely won (and exposed real LemmaSwift weaknesses):**
  1. **~7.5× faster to build** (~16 min vs. ~2 hours) and **~35× faster verification gate** (`13.9s` vs. `8m 16s`), with **0 ms solver flakiness** vs. borderline Z3 timeouts on `TimelineScheduler_delayStep`.
  2. **Stronger Swift type-system & `Codable` trust boundary:** Plain Swift rejected corrupted JSON (`{"numerator":1,"denominator":0}`) at decode time via custom `init(from:)` and `PositiveRational`. LemmaSwift's `Rational` used a public unchecked initializer + synthesized `Codable`, allowing corrupted JSON to **bypass `//@ requires isCanonical` and crash Swift with `Fatal error: Division by zero` (`exit 133`)** at runtime.
  3. **Better exact arithmetic:** Swift stdlib `multipliedFullWidth` / `dividingFullWidth` prevented false 64-bit overflows (`(2^62+1)/2 + (2^62+1)/2`, `Rational(Int64.min, 2)`) where LemmaSwift threw `.arithmeticOverflow`.
  4. **Higher culinary & UX polish:** Smarter oven scheduling (Garlic Bread finishes hot at **7:00 PM** vs. **5:40 PM** in LemmaSwift — 80 minutes early!), exact integer decimal formatting (`0.004 kg` vs. `"0 kg"` in LemmaSwift's unverified `Double`/`NumberFormatter` glue), and preserved flour densities on Baker's Math recipe export.

---

## 2. Quantitative Side-by-Side Scorecard

| Dimension | Plain Swift 6 (`kitchenscale-swift`) | LemmaSwift (`kitchenscale-lemmaswift`) |
| --- | --- | --- |
| **End-to-End Engineering Time** | **~16 min** | **~121 min** (~7.5× slower; 15 verification iterations) |
| **Core Swift LOC** | `3,098` (13 files) | `2,378` verified (`1,741` body + `446` `//@` contracts, 7 files) + `490` unverified glue (`Formatting.swift`, `StarterData.swift`) |
| **Authored Dafny Proof LOC** | `0` | `2,797` (`2,658` standalone `proofFiles` + `139` inline additions; `5,247` generated `.dfy.gen`) |
| **Verification-to-Executable Ratio** | `0.38×` (`1,167` test LOC / `3,098` core LOC) | **`1.86×`** (`3,243` spec+proof LOC / `1,741` verified Swift LOC) + `502` test LOC |
| **SwiftUI App LOC** | `2,574` (10 files) | `2,161` (5 files) |
| **Total Authored LOC** | `6,839` | `8,328` (excluding `.dfy.gen`) |
| **Unit / Property Tests** | **38 tests / 7 suites** (Swift Testing, `0.007s`) | **17 tests** (XCTest, `0.004s`) |
| **Formal Proof Obligations** | None | **1,637 verified, 0 errors** (`dafny verify --verification-time-limit 60`, `70.23s`); **`dafny audit`: 0 findings** |
| **Full `./verify.sh` Runtime** | **`13.9s`** (independent rerun: `46s` cold / `14s` warm) | **`8m 16s`** (`check` 4m15s + `freshness` 3m35s) — *see Z3 flakiness note below* |
| **iOS 17 Simulator Link & XcodeGen** | **Pass** (0 warnings, `arm64` Mach-O) | **Pass** (0 warnings, `arm64` Mach-O) |
| **200-Meal Random Fuzzing (Valid Inputs)** | `200 / 200` schedules, `200 / 200` delays, **0 failures** | `200 / 200` schedules, `200 / 200` delays, **0 failures** |
| **200-Meal Schedule Quality (Same Inputs)** | Avg span **143.0m**, avg oven early finish **56.4m** | Avg span **146.9m**, avg oven early finish **60.6m** |

---

## 3. Independent Adversarial Cross-Testing Results

We compiled an independent 20-check adversarial suite plus targeted crash probes against both unmodified `KitchenScaleCore` modules.

| # | Adversarial Test Case | Plain Swift 6 | LemmaSwift | Winner & Root Cause |
| --- | --- | --- | --- | --- |
| **1a** | False-overflow addition `(2^62+1)/2 + (2^62+1)/2` | **PASS** (`4611686018427387905`) | **FAIL** (`arithmeticOverflow`) | **Plain Swift** — uses 128-bit `multipliedFullWidth` / `dividingFullWidth` (unmodeled in LemmaSwift) |
| **1b** | Reducible `Int64.min` numerator `make(Int64.min, 2)` | **PASS** (`-4611686018427387904/1`) | **FAIL** (`arithmeticOverflow`) | **Plain Swift** — uses `Int64.magnitude` (`UInt64`) before range check |
| **1c** | Overflow-free compare near `Int64.max` | **PASS** (`multipliedFullWidth`) | **PASS** (continued-fraction `comparePositive`) | **Tie** — LemmaSwift's algorithm is clever, though forced by missing `multipliedFullWidth` |
| **2a** | Corrupted JSON `{"numerator":1,"denominator":0}` via `JSONDecoder` | **PASS** (`DecodingError`) | **FAIL — SILENTLY DECODES**, then **`compare(to:)` / `adding` CRASH (`Fatal error: Division by zero`, exit 133)** | **Plain Swift** — custom `Codable` `init(from:)` enforces invariants at decode time; LemmaSwift cannot verify `Codable` `init(from:)` |
| **2b** | Unreduced JSON `{"numerator":2,"denominator":4}` equality vs `1/2` | **PASS** (normalizes to `1/2`, `==` is `true`) | **FAIL** (stays `2/4`, `2/4 == 1/2` is **`false`**) | **Plain Swift** — synthesized `Codable` + synthesized `Equatable` breaks LemmaSwift's canonical assumption |
| **2c** | Corrupted JSON `{"numerator":Int.min,"denominator":1}` → `negated()` | **PASS** (rejected at decode) | **FAIL — CRASH (`SIGTRAP`, exit 133)** | **Plain Swift** — precondition `isCanonical` bypassed across unverified JSON boundary |
| **3a** | Parse 7-digit decimal `"0.1234567"` | **PASS** (`1234567/10000000`) | **FAIL** (threw `nonPositiveQuantity`) | **Plain Swift** — LemmaSwift's unverified parser hardcoded `fracStr.count <= 6` |
| **3b** | Reject malformed `"1 +1/2"` | **FAIL** (accepted as `3/2`) | **FAIL** (accepted as `3/2`) | **Both fail** — `Int("+1")` in Swift accepts a leading `+` |
| **3c** | Reject malformed `"1.+5"` | **PASS** (`invalidQuantityFormat`) | **FAIL** (accepted as `21/20`) | **Plain Swift** — checks `isASCIIWholeDigit` instead of bare `Int(...)` |
| **3d** | Tiny positive metric formatting `1/250 kg` (`0.004 kg`) | **PASS** (`"0.004 kg"`) | **FAIL** (**`"0 kg"`**) | **Plain Swift** — exact integer long-division with adaptive decimals vs. unverified `Double`/`NumberFormatter` |
| **4b** | Exported Baker's Math flour converts `g → cup` | **PASS** (`1.57 cup`) | **FAIL** (`missingDensity`) | **Plain Swift** — infers flour densities during export; LemmaSwift left `gramsPerMl: nil` |
| **5a** | Roast Chicken (425°F) + Potatoes (425°F) + Garlic Bread (375°F) | **PASS — Garlic Bread `[1130, 1140)` (hot at 7:00 PM)** | **PASS (valid), Garlic Bread `[1050, 1060)` (80m early!)** | **Plain Swift** — heuristic oven priority vs. proof-friendly array-order sink scan |
| **5c** | Corrupted input schedule to `delayStep` (`end - start != duration`) | **FAIL — ACCEPTED**, returned invalid schedule | **PASS** (`invalidScheduleState`) | **LemmaSwift** — Dafny required validating schedule consistency before proving postconditions |
| **5d** | Corrupted input schedule to `delayStep` (conflicting `.completed` oven steps) | **FAIL — ACCEPTED**, returned invalid schedule | **PASS** (`delayConflictsWithActiveStep`) | **LemmaSwift** — `delayPlaceFixedSteps` checked pairwise fixed-step conflicts |
| **5e** | Corrupted input schedule (`startMinute = Int.min, endMinute = 10`) | **FAIL — ACCEPTED**, silently rewrote `endMinute` | **PASS** (`scheduleOverflow`) | **LemmaSwift** — `swiftChecked` caught unchecked `endMinute - startMinute` overflow statically |
| **5f** | Extreme `MealSchedule.delayFromTargetMinutes` (`target = Int.min + 100, proj = 100`) | **FAIL — CRASH (`SIGTRAP`, exit 133)** | *(N/A — no unchecked computed property)* | **LemmaSwift** — `swiftChecked` catches every unchecked subtraction in verified code |
| **5g** | `UndoHistory` edge cases (`maxDepth: 0` vs duplicate no-op recording) | **Minor quirk:** `maxDepth: 0` treated as unlimited | **Minor quirk:** recording identical state pushes duplicate onto `past` | Mixed minor ergonomics |

---

## 4. Deep Dive: How LemmaSwift Reshaped the Swift Codebase

Comparing the two cores side-by-side under **Option A** exposes exactly how formal verification bends idiomatic Swift 6 design:

1. **Algorithms bent for proof tractability (and runtime overhead):**
   - **Runtime Skolem witness arrays in production Swift:** In [`Timeline.swift:980-988`](Sources/KitchenScaleCore/Timeline.swift#L980-L988), LemmaSwift's `delayStep` allocates and maintains `placedIndices: [Int]` and `placedTopoPos: [Int]` at runtime *solely* to replace triggerless Dafny `exists` loop invariants — those arrays are never read by the Swift application logic.
   - **Simpler scheduling & sorting algorithms:** Plain Swift used Swift stdlib `.sorted(by:)`, `Set`/`Dictionary` in-degree queues, and event-segment partitioning (`O(M^2)`). LemmaSwift wrote manual `O(n^2)` insertion sort (`sortChronologically`), `O(n^3)` array-order reverse/forward topological scans, and 30+ manual `while` loops with explicit `//@ decreases` clauses.
   - **No 128-bit arithmetic:** Plain Swift compared rationals in 6 lines with `Int64.multipliedFullWidth`. LemmaSwift had to invent a recursive continued-fraction comparator (`comparePositive`) — and ironically, **Catch #1** (the division-by-zero bug LemmaSwift caught) existed inside that continued-fraction comparator!
2. **Precondition-only invariants vs. Swift's type system:**
   - Plain Swift created `PositiveRational` + private unchecked constructors + validated `Codable` `init(from:)` so callers *cannot* construct invalid values.
   - LemmaSwift kept a single `Rational` struct with `isCanonical` / `isPositive` predicates and `public init(uncheckedNumerator:uncheckedDenominator:)` + synthesized `Codable`. Verified-to-verified calls are mathematically ironclad, **but unverified JSON/UI boundaries can inject invalid values that crash verified methods at runtime**.
3. **The "Unverified Glue Spillover" Trap:**
   - Because `textProfile = "opaque"` forbids string inspection/formatting/parsing inside verified files, `Formatting.swift` lived outside verification in `compilationSources`. Spending ~2 hours discharging 1,637 Dafny obligations left less engineering budget for that unverified file — where 4 of the 10 LemmaSwift adversarial findings occurred (`"0 kg"`, 6-digit decimal cap, `"1.+5"`, `Double`/`NumberFormatter`).
4. **Where formal verification genuinely elevated code rigor:**
   - Whenever an entry point took complex structured state (`delayStep(_ schedule:...)`), Dafny refused to assume `schedule` was already valid unless every input invariant was either checked at runtime or required as a precondition. That forced fail-closed validation of `startMinute`/`endMinute` bounds, `end - start == duration`, `endMinute <= projectedServeMinute`, per-step duration limits, and fixed-step oven conflicts — **every single one of which Plain Swift forgot to check** in `delayStep`.

---

## 5. Critical Audit of LemmaSwift (`main` @ `61d16d9`)

Everything below was directly reproduced during this study and traced to LemmaSwift's implementation:

### P0 — High-Impact Tooling & Reliability Defects

1. **Non-Deterministic Z3 Timeout Flakiness (Wall-Clock `--verification-time-limit` instead of `--resource-limit`)**
   - **Evidence:** `LemmaSwift/tools/src/workspace.swift:825-828` invokes `dafny verify --verification-time-limit <seconds>` (wall-clock seconds, not Z3's deterministic `--resource-limit`).
   - **Reproduced on unmodified `kitchenscale-lemmaswift`:**
     - Run A (Agent B idle): `lemmaswift check --timeout 30` → `1637 verified, 0 errors`.
     - Run B (independent rerun of `./verify.sh` alongside light compile): **`1636 verified, 0 errors, 1 time out`** (`TimelineScheduler_delayStep` timed out at 30s).
     - Run C (`dafny verify --verification-time-limit 60 --filter-symbol=TimelineScheduler_delayStep`, idle CPU): **`11 verified, 0 errors, 2 time outs`** (`104.37s`).
     - Run D (`dafny verify --verification-time-limit 60` on full `dfyconfig.toml`, 20s later): **`1637 verified, 0 errors`** (`70.23s`).
   - **Recommendation:** Support deterministic `--rlimit` (or Dafny `--resource-limit`) alongside wall-clock timeout, and warn when a method approaches the limit (>60% of budget).

2. **Prohibitive Frontend Rendering Latency (`2m15s` `regen`, `3m35s` `freshness`)**
   - **Evidence:** On a 7-file verified module (`2,378` LOC), `lemmaswift regen` took `2m15s` before Dafny even started, and `lemmaswift freshness` re-ran the full Swift→Dafny SourceKit + SILGen pipeline (`3m35s`), stretching `./verify.sh` to **`8m 16s`** even when Dafny itself finished in ~70–116s.
   - **Impact:** Makes `lemmaswift check` unusable as an inner-loop proof tool; engineers drop straight down to raw `dafny verify --filter-symbol=...`.
   - **Recommendation:** Cache per-file SourceKit/SILGen artifacts by source+compiler hash, and allow `freshness` to skip full re-rendering when source/compiler/toolchain hashes in `proof-manifest.json` already match (reserving full re-render for `--deep`).

### P1 — Major Proof-Workflow & Soundness-Boundary Gaps

3. **`ProofMerge` Fragility from Module-Global Temp Renumbering + Missing Filename in Error**
   - **Evidence:** Adding a new Swift file shifted module-global temporary names (`res0 -> res1`, `tmp1 -> tmp2`) inside *untouched* `.dfy` files, triggering merge failure at `LemmaSwift/tools/src/workspace.swift:153`:
     ```swift
     throw TranslationError("Proof merge conflict near generated line \(gap + 1): manual additions need an explicit port")
     ```
     Notice `ProofMerge.merge` already accepts `proofName: String` on line 132, yet **omits `proofName` from the error messages on lines 127 and 153**!
   - **Recommendation:** Scope temporary-variable counters (`tmpN`, `resN`) **per declaration** instead of module-globally, and include `\(proofName)` in both `ProofMerge` errors.

4. **`while true` Lowering Breaks Termination Inference on 100% of `while` Loops**
   - **Evidence:** Because every Swift `while cond { ... }` lowers to Dafny `while true { if !(cond) { break; } ... }`, Dafny failed to infer termination on **all 30+ `while` loops** in `KitchenScaleCore` (contradicting `LemmaSwift/Docs/ANNOTATIONS.md`).
   - **Recommendation:** Lower pure/side-effect-free `while` conditions natively as Dafny `while cond` (or update `ANNOTATIONS.md` honestly if `while true` is retained for evaluation-order soundness).

5. **No Type-Level Struct Invariants or Verified `Codable` Deserialization Boundaries**
   - **Evidence:** As demonstrated by Adversarial Tests 2a–2c, LemmaSwift cannot model custom `init(from: Decoder)` or enforce a struct invariant (like `Rational.isCanonical`) across unverified callers. As a result, a formally verified `swiftChecked` package with 0 audit findings still crashed with `Fatal error: Division by zero` on corrupted JSON.
   - **Recommendation:** Add an opt-in struct `//@ invariant` (checked on every public initializer and emitted as a runtime-validated `validate()` boundary helper for `Codable` wrappers) or document this boundary prominently in `Docs/DESIGN_BROWNFIELD_IOS.md`.

### P2 — Ergonomic Paper Cuts That Drove Proof Overhead

6. **Existential Trigger Starvation (`{:nowarn}`):** Generated `forall ... ==> exists ...` clauses drop triggers, forcing runtime Skolem arrays (`sourceIndices`, `placedIndices`, `placedTopoPos`) and 9 manual `assert {:split_here} true;` barriers. Allowing ghost local variables (`//@ ghost var ...`) inside loops or explicit trigger/Skolem annotations would avoid polluting runtime Swift code.
7. **Missing 128-bit Stdlib Primitives (`multipliedFullWidth`, `dividingFullWidth`, `UInt64.magnitude`):** Forced weaker 64-bit `Rational.adding` (false overflows) and a custom recursive continued-fraction comparator.
8. **Single-line `//@` Directives Only:** Multi-line `//@ ensures switch \result { ... }` fails with `unsupported specification directive: //@ case`, resulting in 300–600 character single-line contracts.
9. **`//@ pure` Postconditions Detached Unless `//@ opaque`:** Non-opaque `//@ pure` functions omit `ensures` from their Dafny `function` header (emitting only a separate `_ensures` lemma), surprising callers and forcing `//@ opaque` on helper functions.
10. **`SwiftInt` vs. `int` Quantifier Mismatch under `swiftChecked`:** Passing `forall(t: int, ...)` into `SwiftInt`-typed helper functions fails subset checks, requiring manual `-9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807` guards in Swift specs plus lifting lemmas in Dafny.
11. **Inline `Sendable` Generic Constraint Rejection:** `<State: Equatable & Sendable>` is rejected by LemmaSwift, requiring a separate `extension UndoHistory: Sendable where State: Sendable {}`.

---

## 6. Bottom Line: Which iPhone App Should You Run?

Both apps compile cleanly for iOS 17+ (`arm64-apple-ios17.0-simulator`, zero warnings) and include ready-to-open Xcode projects:
- **Best day-to-day iPhone UX & culinary ergonomics right now:** `kitchenscale-swift/KitchenScale.xcodeproj` — smarter oven scheduling (hot Garlic Bread at serving time), exact decimal display (`0.004 kg`), automatic flour densities on Baker's Math export, validated JSON decoding, and richer SwiftUI polish. *(To make it bulletproof, port just the 3 fail-closed schedule checks LemmaSwift caught in `delayStep` and guard `delayFromTargetMinutes` against signed subtraction overflow!)*
- **Best formal assurance artifact & proof blueprint:** [`kitchenscale-lemmaswift/`](README.md) (`project.yml` → `KitchenScale.xcodeproj`) — 1,637 zero-axiom Dafny obligations proving exact rational/unit/Baker's Math conservation and DAG/single-oven scheduling invariants under `swiftChecked`, plus a concrete benchmark suite of real LemmaSwift pain points to fix next.
