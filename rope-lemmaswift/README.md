# rope-lemmaswift — Verified AVL Rope Text Buffer & Undo/Redo Studio

A standalone Swift 6 case study proving **data-structure refinement**, **AVL balance preservation**, and **lossless undo/redo** for a generic `indirect enum Rope<Element: Equatable>` text buffer using [LemmaSwift](../LemmaSwift) (`textProfile = "opaque"`, `integerModel = "mathematical"`) and Dafny 4.11 with **zero axioms** and **zero `dafny audit` findings**.

## Verified Swift Modules (`Sources/RopeCore/`)

- [`Rope.swift`](Sources/RopeCore/Rope.swift): Generic `indirect enum Rope<Element: Equatable>` with cached `leftWeight`/`totalLength`/`height`, AVL single/double rotations (`rotateLeft`, `rotateRight`, `balance`), Adams/Tarjan balanced join (`concat`), O(log n) `element(at:)`, `split(at:)`, `insert(_:at:)`, and `delete(from:count:)`.
- [`UndoEditor.swift`](Sources/RopeCore/UndoEditor.swift): `UndoEditor<Element: Equatable>` maintaining verified `current`, `undoStack`, `redoStack`, and bounded `cursor`.

## Machine-Checked Proofs (`Proofs/RopeCore/RopeRefinementProofs.dfy`)

All **518 proof obligations** verify with 0 errors, 0 warnings, and 0 `dafny audit` findings:

1. **Cached Weight & Height Soundness** (`RopeHeightAndLengthFacts`): `Rope_length(r) == |Rope_flatten(r)|`, `height == 0 <==> empty`, `branch ==> height >= 2`.
2. **AVL Balance & Rotation Refinement** (`RopeBalanceLeftHeavy`, `RopeBalanceRightHeavy`, `RopeBalanceRefinesAndBalances`): LL/LR/RR/RL rotations preserve well-formedness, AVL `|bf| <= 1`, exact `flatten`, and tight height bounds.
3. **Adams/Tarjan Join** (`RopeConcatRefinesAndBalances`): `concat(a, b)` preserves well-formedness, AVL balance, and `flatten(a) + flatten(b)`.
4. **O(log n) Lookup, Split, Insert, Delete Refinement** (`RopeElementAtRefines`, `RopeSplitRefinesAndBalances`, `RopeInsertRefinesAndBalances`, `RopeDeleteRefinesAndBalances`): every operation refines flat sequence indexing/slicing while preserving AVL balance.
5. **Lossless Undo/Redo** (`UndoEditorInsertUndoRedoRoundTrip`, `UndoEditorDeleteUndoRedoRoundTrip`): `undo(edit(ed)).current == ed.current` and `redo(undo(edit(ed))).current == edit(ed).current`.

## Pain Points Surfaced & Fixed in LemmaSwift

Building `rope-lemmaswift` surfaced and fixed three real LemmaSwift issues:
1. **`.length` spec rewrite bug** (`spec.swift`/`resolve.swift`/`expressions.swift`): replaced the blind `.length` → `.count` syntax rewrite (which broke user types declaring `var length: Int`) with compiler-bound `private extension` aliases on `Array`/`Set`/`Dictionary`/`String` checked by USR in specification mode.
2. **Tuple destructuring** (`statements.swift`): added `let (a, b) = expr` (and wildcard `let (_, b) = expr`) destructuring, lowering cleanly to single-evaluation tuple bindings in both `by method` and `derivedLogicalBody`.
3. **Wildcard payloads in multi-case switch arms** (`statements.swift`): allowed `case .leaf(_), .branch(_, _, _, _, _):` when all payload patterns are wildcards.

## Run Verification, Tests & Live SwiftUI AVL Rope Studio

```bash
./verify.sh                # lemmaswift check + dafny audit + freshness + Swift build + RopeCoreTests
./scripts/run-app.sh       # build, sign, and launch .build/RopeStudio.app
```
