# KitchenScale — Shared Product & Behavioral Specification

**Target Platform:** iOS 17.0+ iPhone app (Swift 6, SwiftUI) with a clean, UI-independent `KitchenScaleCore` Swift Package, XcodeGen `project.yml`, native unit tests, and a single reproducible `./verify.sh` script.

**Design Goal:** Build a fast, offline-first, genuinely usable iPhone cooking & baking companion with zero accounts, zero network dependencies, local JSON persistence, and rock-solid culinary math and meal scheduling.

---

## 1. Domain Module 1 — Exact Culinary Quantities, Units & Recipe Scaling

### 1.1 Exact Quantities
- Ingredient quantities must represent **exact positive rational numbers** (e.g. `1/3`, `3/4`, `2 1/2`, `180`, `12.5`) without floating-point drift.
- Non-positive quantities (`<= 0`) or zero denominators must be rejected with a typed domain error.
- **Exactness guarantees:**
  - `1/3 cup * 3 == 1 cup` exactly.
  - Multiplying by `factor` and then dividing by `factor` (or scaling `a -> b` servings and back `b -> a` servings) recovers the **exact** original quantity.
  - Arithmetic operations must never silently overflow 64-bit integers (either reject out-of-range overflow cleanly with a typed error or stay provably within safe bounds).
- **Culinary Display Formatting:**
  - Volume and count units should format cleanly as culinary mixed fractions when appropriate (e.g., `1 1/3`, `3/4`, `2`), and metric weight/volume (`g`, `kg`, `ml`) as clean decimal or whole numbers (e.g., `180 g`, `12.5 g`).

### 1.2 Units & Exact Conversions
Supported unit families (using standard FDA culinary metric & US customary exact ratios so every conversion is exact and reversible):
- **Volume:**
  - `tsp` = `5 ml`
  - `tbsp` = `3 tsp` = `15 ml`
  - `flOz` = `6 tsp` = `30 ml`
  - `cup` = `48 tsp` = `240 ml`
  - `ml` = `1 ml`
  - `liter` = `1000 ml`
- **Weight:**
  - `g` = `1 g`
  - `kg` = `1000 g`
  - `oz` = `567/20 g` (`28.35 g`)
  - `lb` = `16 oz` = `2268/5 g` (`453.6 g`)
- **Count / Discrete:**
  - `each` (e.g., eggs, cloves, loaves) — not convertible to weight or volume.
- **Cross-family Conversion (`Volume <-> Weight`):**
  - Permitted **only** when the ingredient has a positive density (`gramsPerMl > 0`, e.g., water `1/1`, all-purpose flour `1/2` i.e. `120 g / 240 ml`, bread flour `127/240`, granulated sugar `200/240`, butter `227/240`, honey `340/240`, olive oil `216/240`).
  - Converting between volume and weight without a density, or converting to/from `each` with another unit, must fail with a typed error.
- **Reversibility:** Converting any valid quantity `q` from `u1` to `u2` and back from `u2` to `u1` (with the same density if cross-family) must equal `q` exactly.

### 1.3 Recipe Scaling & Library Operations
- A **Recipe** contains:
  - `id`, `title`, `baseServings` (positive rational or integer `>= 1`), `notes`, and an ordered list of **Ingredients** (`id`, `name`, `quantity`, `unit`, optional `gramsPerMl` density).
- **Scale by Servings:** Given `targetServings > 0`, multiply every ingredient quantity by `targetServings / baseServings`.
  - Scaling to `baseServings` is the identity.
  - Ingredient count, names, units, and order are preserved.
- **Scale by Limiting Ingredient:** Given an ingredient `id` in the recipe and an `availableQuantity > 0` in `availableUnit`:
  - Convert `availableQuantity` into the ingredient's recipe unit (failing cleanly with a typed error if units are incompatible or missing density, or if `id` is not found).
  - Compute `scaleFactor = availableInRecipeUnit / recipeIngredient.quantity`.
  - Scale every ingredient (and effective servings) by `scaleFactor`.
  - **Key property:** After scaling, the limiting ingredient's scaled quantity equals `availableInRecipeUnit` **exactly**, and the ratio between any two ingredients is preserved.
- **Library Editing & Undo/Redo:**
  - Add, edit, duplicate, delete recipes; add/edit/delete/reorder ingredients; scale-and-apply or live preview.
  - Lossless **Undo / Redo** history for recipe edits (undoing immediately after an edit restores the exact previous state; redoing restores the undone state; a new edit clears the redo stack).

---

## 2. Domain Module 2 — Baker's Math & Sourdough Formula Solver

### 2.1 Formula Model
A baker's formula specifies:
- **Flour Blend:** A non-empty list of flour components (e.g., Bread Flour `80%`, Whole Wheat `20%`) whose percentages are strictly positive and sum to **100%** (exact).
- **Target True Hydration %:** `> 0%` (total water including levain water divided by total flour including levain flour).
- **Levain / Starter %:** `>= 0%` (levain weight as a percentage of total flour).
- **Starter Hydration %:** `> 0%` (relevant when levain % > 0; e.g., `100%` for equal-weight liquid starter, `50%` for stiff starter).
  - A starter of weight `L` and hydration `h_s` decomposes into:
    - `levainFlour = L / (1 + h_s)`
    - `levainWater = L * h_s / (1 + h_s)`
    - Note: `levainFlour + levainWater == L` and `levainWater / levainFlour == h_s`.
- **Salt %:** `>= 0%` (percentage of total flour).
- **Enrichment %:** `>= 0%` (optional fat/sugar/oil/milk solids as percentage of total flour).

### 2.2 Two Exact Solve Modes
1. **Solve from Total Flour Weight (`totalFlourGrams > 0`):**
   - `totalWater = totalFlour * targetHydration`
   - `levain = totalFlour * levainPct`
   - `salt = totalFlour * saltPct`
   - `enrichment = totalFlour * enrichmentPct`
   - `levainFlour = levain / (1 + starterHydration)` (or `0` when `levain == 0`)
   - `levainWater = levain - levainFlour`
   - `addedFlour = totalFlour - levainFlour` (distributed across the flour blend according to each flour's share of 100%)
   - `addedWater = totalWater - levainWater`
   - `totalDoughWeight = totalFlour + totalWater + salt + enrichment`
2. **Solve from Target Total Dough Weight (`targetDoughWeightGrams > 0`):**
   - Since `totalDoughWeight = totalFlour * (1 + targetHydration + saltPct + enrichmentPct)`, solve:
     `totalFlour = targetDoughWeight / (1 + targetHydration + saltPct + enrichmentPct)`
   - Then compute all component weights as above.

### 2.3 Exact Baker's Math Invariants & Failure Cases
- **Weight conservation:** `sum(addedFlours) + addedWater + levain + salt + enrichment == totalDoughWeight` (and equals `targetDoughWeight` in Mode 2) **exactly**.
- **True hydration identity:** `(addedWater + levainWater) / (sum(addedFlours) + levainFlour) == targetHydration` **exactly**.
- **Mode consistency:** Solving Mode 1 for `F` yields `totalDoughWeight = W`; solving Mode 2 for `W` recovers `totalFlour == F` and identical weights.
- **Impossible formula rejection:**
  - If `addedFlour < 0` (levain flour exceeds total flour) or `addedWater < 0` (levain water exceeds total target water — e.g., high levain % with high starter hydration and low target dough hydration), return a typed domain error rather than negative ingredient weights!
  - Invalid flour blend (empty, non-positive share, or sum != 100%), non-positive target weight, or invalid percentages (`targetHydration <= 0`, `levainPct < 0`, `saltPct < 0`, `enrichmentPct < 0`, or `starterHydration <= 0` when `levainPct > 0`) must return a typed domain error.
- **Export to Recipe:** One-tap conversion of a solved baker's formula into a Recipe in the Recipe Library.

---

## 3. Domain Module 3 — "Dinner Ready At..." Multi-Dish Backward Cooking Timeline

### 3.1 Meal Plan Model
- A **Meal Plan** has:
  - `id`, `title`, `targetServeMinute: Int` (minutes from midnight, e.g., `19 * 60 = 1140` for 7:00 PM),
  - `ovenRackCapacity: Int` (must be `>= 1`, default `2`),
  - A list of **Cooking Steps**, each with:
    - `id`, `dishName`, `title`,
    - `durationMinutes: Int` (must be `> 0`),
    - `dependencies: [StepID]` (steps that must finish before this step begins),
    - `resource`: `.none` (prep / stovetop / resting — non-blocking) or `.oven(tempF: Int)` (requires the shared oven at `tempF` degrees Fahrenheit, `tempF > 0`).

### 3.2 Backward Critical-Path & Oven-Conflict Scheduler
Given a valid Meal Plan, compute a **Schedule** assigning every step a `[startMinute, endMinute)` interval such that:
1. **Validation (fail-closed with typed errors):**
   - Reject duplicate step IDs, non-positive durations, `ovenRackCapacity < 1`, non-positive oven temperatures, unknown dependency IDs, self-dependencies, and **dependency cycles** (of any length).
2. **Exact Duration & Deadline:**
   - For every step `s`: `endMinute(s) - startMinute(s) == s.durationMinutes`.
   - For every step `s`: `endMinute(s) <= targetServeMinute`.
   - Note: `startMinute` may be `< 0` if a long prep/marinate step starts the previous day; the UI should clearly indicate previous-day start times (e.g., `-1d 10:00 PM`) while arithmetic must remain overflow-safe.
3. **DAG Precedence:**
   - For every step `s` and every `d` in `s.dependencies`: `endMinute(d) <= startMinute(s)`.
4. **Single-Oven Temperature & Capacity Constraints:**
   - **No temperature conflict:** If two distinct steps `a` and `b` both use `.oven` with `tempF(a) != tempF(b)`, their `[start, end)` intervals must **not overlap** (`end(a) <= start(b) || end(b) <= start(a)`).
   - **Rack capacity:** At any minute `t`, the number of active oven steps (`start(s) <= t < end(s)`) must be `<= ovenRackCapacity`.
5. **Backward Scheduling Quality:**
   - Steps should be placed as close to `targetServeMinute` as constraints allow (so hot dishes finish together at serving time rather than sitting cold unnecessarily).

### 3.3 Live Cooking Mode & "+Delay" Ripple Recalculation
- Each step has a live status: `.pending`, `.inProgress`, or `.completed`.
- **Add Delay (`delayStep(stepId, extraMinutes)` with `extraMinutes > 0`):**
  - Increases that step's duration (or pushes its `endMinute` forward by `extraMinutes`).
  - Rejects delaying a `.completed` step or non-positive `extraMinutes`.
  - Ripple-shifts any downstream dependent steps and any oven-conflicting `.pending` steps forward as needed so that:
    - **Completed steps never move** (`start` and `end` unchanged).
    - **In-progress steps** (other than the delayed step's own extended `endMinute`) do not move backward or shift their already-started `startMinute`.
    - All **DAG precedence** and **single-oven temperature & capacity** invariants continue to hold across the entire schedule!
    - Returns the updated schedule and the new `projectedServeMinute = max(targetServeMinute, max(endMinute))` (which satisfies `projectedServeMinute >= previousServeMinute`).

---

## 4. iPhone App UX Requirements (iOS 17+ SwiftUI)

1. **Three-Tab iPhone Architecture:**
   - **Recipes**: Library list + search/starter recipes (at least 4 realistic culinary starters: Sourdough Country Loaf, Neapolitan Pizza Dough, Roast Chicken Dinner, Classic Chocolate Chip Cookies), recipe detail with live **Servings** stepper/presets (`0.5x`, `1x`, `1.5x`, `2x`, custom) + **"Scale by What I Have"** limiting-ingredient sheet + per-ingredient **tap-to-convert unit** picker + Add/Edit recipe & ingredient sheets + Undo/Redo toolbar.
   - **Baker's Math**: Interactive flour blend editor, sliders/numeric inputs for hydration %, levain %, starter hydration %, salt %, enrichment %, toggle between **Total Flour** and **Target Dough Weight** modes, clear breakdown of added flour vs. levain flour and added water vs. levain water, clear error callout for impossible formulas (e.g., negative added water), and **"Save to Recipes"** action.
   - **Timeline**: Meal plan library (with at least 2 multi-dish starter meals including an oven-temperature conflict example, e.g. Roast Chicken 425°F + Potatoes + Garlic Bread 375°F), Target Serving Time picker, Oven Rack Capacity setting, visual chronological schedule with dish color tags, oven temperature badges, conflict/previous-day indicators, step editor with dependency picker, and **Live Cook Mode** with step status toggles and one-tap **+5 min / +10 min Delay** ripple buttons showing the updated serving time.
2. **Persistence:** Local JSON persistence in Application Support (with graceful fallback to starter data on first launch).
3. **Deliverables & Build Verification:**
   - Swift Package (`Package.swift`) with `KitchenScaleCore` library and comprehensive `KitchenScaleCoreTests`.
   - iOS 17+ SwiftUI app (`App/KitchenScaleApp/...`) + XcodeGen `project.yml` + generated `KitchenScale.xcodeproj`.
   - Executable `./verify.sh` that runs all core tests (and formal verification checks, if applicable), compiles & links the iOS 17 Simulator SwiftUI binary using `xcrun --sdk iphonesimulator`, and runs `xcodegen generate`.
