# CellSheet (`sheet-lemmaswift`)

A formally verified **mini reactive macOS spreadsheet** built in **Swift 6 + SwiftUI** and verified end-to-end with **[LemmaSwift](https://github.com/midspiral/LemmaSwift)** + **Dafny 4.11** under `integerModel = "swiftChecked"` and `textProfile = "asciiNoCR"` — **196 verified proof obligations**, **0 axioms**, **0 `dafny audit` findings**, native Swift 6 tests, and a runnable macOS SwiftUI app (**`CellSheet.app`**).

## Highlights

- **Interactive macOS Spreadsheet (`CellSheet.app`)**:
  - Editable grid (`A1`–`J20`), formula bar with quick function insertion, live **precedent (blue)** & **dependent (orange)** highlighting, `#CYCLE!` isolation, AST + topological evaluation order inspector, lossless Undo/Redo (`⌘Z` / `⇧⌘Z`), CSV/TSV import & clipboard export, and 5 built-in workbooks (*Monthly Budget*, *Startup Runway*, *Gradebook*, *Cycle & Error Lab*, *Blank Sheet*).
- **Verified Formula Language (`SheetParser.swift`)**:
  - Numbers, cell refs (`A1`..`Z999`, case-insensitive), `+`, `-`, `*`, `/`, unary `-`, parentheses, aggregates (`SUM`, `AVG`, `MIN`, `MAX`, `COUNT` over `A1:B5` ranges), and conditionals (`IF(a >= b, thenExpr, elseExpr)` with `=`, `!=`, `<>`, `<`, `<=`, `>`, `>=`), all parsed with Swift 6 typed `throws(SheetError)`.
- **Verified Reactive Engine (`SheetEngine.swift`)**:
  - Exact 64-bit overflow-checked arithmetic (`#OVERFLOW!`, `#DIV/0!`), dependency graph extraction, Kahn topological sort with cycle isolation (`#CYCLE!`), and lossless undo/redo history.

## Standalone Flagship Theorems (`Proofs/SheetCore/SheetProofs.dfy`)

1. **`TopologicalEvalIsExactFixedPoint`** — single-pass topological evaluation satisfies `values[c] == evalContent(cells[c], values)` for every acyclic cell.
2. **`FixedPointUniqueness`** — any two fixed-point environments agreeing on blank cells must agree identically on every acyclic cell.
3. **`AcyclicGraphHasZeroCycleCells`** — cycle-detection completeness: any sheet admitting a valid ranking produces **zero** `#CYCLE!` errors.
4. **`CheckedMulExactAndOverflowComplete`** — exact 64-bit multiplication & overflow completeness across all `Int64` pairs without trapping.
5. **`RangeExpansionExactProperties`** — `CellRange.expandCells()` has exact cardinality `(rows * cols)`, exact membership bijection (`ref in cells <==> range.contains(ref)`), and zero duplicates.
6. **`EvalExprFrameIndependence`** & **`EvalContentFrameIndependence`** — evaluating a formula depends solely on cells satisfying `exprDependsOn`.
7. **`CellRefStrictTotalOrder`**, **`ColumnLetterIndexBijection`**, & **`RowDigitsParseBijection`** — strict total order and `A1..Z999` format/parse bijection.
8. **`UndoRedoLosslessRoundTrip`** — `setCell` → `undo` restores the exact prior sheet; `undo` → `redo` restores the exact edit.

## Quickstart

```bash
# Run formal verification, 0-finding dafny audit, freshness, Swift 6 tests, and SwiftUI build:
./verify.sh

# Build and launch CellSheet.app (macOS 14+):
./scripts/run-app.sh
```
