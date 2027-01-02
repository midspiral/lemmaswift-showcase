# Guarantees: SheetCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **34** verified contracts: 34 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `CheckedArith.neg` | Negates a 64-bit Int, returning .error(.overflow) when a == Int.min and .number(-a) otherwise. | ✅ confirmed |
| `CheckedArith.add` | Adds two 64-bit Ints, returning .number(a + b) when the mathematical sum lies in [-Int.max, Int.max] and .error(.overflow) when it overflows or equals Int.min. | ✅ confirmed |
| `CheckedArith.sub` | Subtracts b from a, returning .number(a - b) when the mathematical difference lies in [-Int.max, Int.max] and .error(.overflow) when it overflows or equals Int.min. | ✅ confirmed |
| `CheckedArith.div` | Divides a by b, returning .error(.divByZero) when b == 0, .error(.overflow) when a == Int.min and b is -1 or 1, and .number(a / b) otherwise. | ✅ confirmed |
| `exprDependencies` | Size-bound contract for exprDependencies: returns a set of at most 10,000 CellRefs. | ✅ confirmed |
| `cellDepsInKeys` | Given at most 256 keys, returns a set of at most keys.count CellRefs whose membership on keys matches contentDependsOn(content, keys[m]) for every index m. | ✅ confirmed |
| `buildDependencyMap` | Builds a dependency map of size <= keys.count for at most 256 distinct keys, mapping every key k to a non-nil set whose membership on keys agrees with contentDependsOn(cells[k] ?? .blank, keys[q]). | ✅ confirmed |
| `findNextReadyKey` | Returns the index of an unresolved key whose dependencies are all already in resolved, or nil if no unresolved key is ready. | ✅ confirmed |
| `computeTopologicalPlan` | Runs Kahn's topological sort over at most 256 distinct keys and their dependency map, partitioning keys into disjoint resolved cells (in a duplicate-free dependency-respecting rank order) and cycleCells (each having at least one unresolved dependency). | ✅ confirmed |
| `computeEvaluationPlan` | Computes an EvaluationPlan for at most 256 distinct keys and cell contents, recording exact intra-key dependencies for every key and partitioning keys into disjoint resolved cells (in a duplicate-free dependency-respecting rank order) and cycleCells (each with at least one unresolved dependency). | ✅ confirmed |
| `SheetModel.init` | Initializes an empty SheetModel with no cells and empty undo/redo stacks. | ✅ confirmed |
| `SheetModel.setCell` | When cells.count < 256 and undoStack.count < 64, sets a valid cell ref to content (removing it if .blank) while leaving all other valid cells' contents and the set of other occupied keys unchanged, appending the previous cells snapshot onto undoStack (preserving prior undoStack entries) and clearing redoStack. | ✅ confirmed |
| `SheetModel.undo` | When undoStack is empty, leaves self unchanged and returns false; when undoStack is non-empty (and redoStack.count < 64), pops undoStack into cells and pushes the prior cells onto redoStack (preserving remaining entries of both stacks), returning true. | ✅ confirmed |
| `SheetModel.redo` | When redoStack is empty, leaves self unchanged and returns false; when redoStack is non-empty (and undoStack.count < 64), pops redoStack into cells and pushes the prior cells onto undoStack (preserving remaining entries of both stacks), returning true. | ✅ confirmed |
| `SheetModel.evaluate` | Evaluates up to 256 distinct activeKeys by partitioning them into disjoint duplicate-free order (in dependency-respecting topological rank order with a value populated for every resolved cell) and cycleCells (each marked with .error(.cycle) and having an unresolved dependency), recording exact intra-key dependencies. | ✅ confirmed |
| `tokenizeFormula` | Attempts to tokenize a formula string of length <= 256; if it succeeds, produces at most input.count tokens (may throw SheetError on invalid input). | ✅ confirmed |
| `parseAddSub` | Progress contract for additive parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure). | ✅ confirmed |
| `parseMulDiv` | Progress contract for multiplicative parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure). | ✅ confirmed |
| `parseUnary` | Progress contract for unary parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure). | ✅ confirmed |
| `parsePrimary` | Progress contract for primary parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure). | ✅ confirmed |
| `CellRef.isValid` | Returns true if and only if col is in 0..<26 and row is in 1...999. | ✅ confirmed |
| `CellRef.init` | Initializes a CellRef directly with the given col and row without bounds validation. | ✅ confirmed |
| `CellRef.init?` | Returns a valid CellRef with the given col and row when col < 26 and 1 <= row <= 999, or nil otherwise. | ✅ confirmed |
| `CellRef.<` | Orders CellRefs lexicographically by row first, then by column. | ✅ confirmed |
| `CellRef.columnIndex` | Maps an uppercase ASCII letter A-Z to its 0-based column index 0..<26 whose columnLetter matches ch, returning nil for any character other than A-Z. | ✅ confirmed |
| `CellRef.format` | Formats a valid CellRef as a string of length 2 to 4 (2 for rows 1...9, 3 for 10...99, 4 for 100...999) starting with CellRef.columnLetter(col). | ✅ confirmed |
| `CellRef.parse` | Attempts to parse a raw string (length <= 32) as a CellRef; whenever it returns a non-nil CellRef, that CellRef is valid (and strings shorter than 2 or longer than 4 characters always return nil). | ✅ confirmed |
| `CellRange.isValid` | Returns true if and only if both start and end are valid cell references. | ✅ confirmed |
| `CellRange.minCol` | Returns the smaller column index of start and end. | ✅ confirmed |
| `CellRange.maxCol` | Returns the larger column index of start and end. | ✅ confirmed |
| `CellRange.minRow` | Returns the smaller row number of start and end. | ✅ confirmed |
| `CellRange.maxRow` | Returns the larger row number of start and end. | ✅ confirmed |
| `CellRange.cellCount` | For a valid range, returns the positive total number of cells in the inclusive rectangle spanned by start and end. | ✅ confirmed |
| `CellRange.contains` | Returns true if and only if ref is valid and lies inclusively within [minCol...maxCol] and [minRow...maxRow]. | ✅ confirmed |

## Confirmed Guarantees

**Negates a 64-bit Int, returning .error(.overflow) when a == Int.min and .number(-a) otherwise.** — `CheckedArith.neg`
```swift
public static func neg(_ a: Int) -> CellValue
  ensures a == -9_223_372_036_854_775_808 ==> \result == .error(.overflow)
  ensures a != -9_223_372_036_854_775_808 ==> \result == .number(-a)
```
- Back-translation: Negating the minimum 64-bit value (-9,223,372,036,854,775,808) returns an overflow error. Negating any other Int returns the number -a.

**Adds two 64-bit Ints, returning .number(a + b) when the mathematical sum lies in [-Int.max, Int.max] and .error(.overflow) when it overflows or equals Int.min.** — `CheckedArith.add`
```swift
public static func add(_ a: Int, _ b: Int) -> CellValue
  ensures switch \result { case .number(let n): n == a + b && n >= -9_223_372_036_854_775_807 && n <= 9_223_372_036_854_775_807; case .error(let e): e == .overflow && (a + b < -9_223_372_036_854_775_807 || a + b > 9_223_372_036_854_775_807); default: false }
```
- Back-translation: The result is either the number a+b, lying in the symmetric range [-9,223,372,036,854,775,807, 9,223,372,036,854,775,807], or an overflow error when a+b lies outside that range. No other kind of result is possible. Note that a sum of exactly Int.min (-9,223,372,036,854,775,808) is reported as overflow, although Int can represent it.

**Subtracts b from a, returning .number(a - b) when the mathematical difference lies in [-Int.max, Int.max] and .error(.overflow) when it overflows or equals Int.min.** — `CheckedArith.sub`
```swift
public static func sub(_ a: Int, _ b: Int) -> CellValue
  ensures switch \result { case .number(let n): n == a - b && n >= -9_223_372_036_854_775_807 && n <= 9_223_372_036_854_775_807; case .error(let e): e == .overflow && (a - b < -9_223_372_036_854_775_807 || a - b > 9_223_372_036_854_775_807); default: false }
```
- Back-translation: The result is either the number a-b, lying in [-Int.max, Int.max], or an overflow error when a-b lies outside that range. No other result is possible. A difference of exactly Int.min is reported as overflow.

**Divides a by b, returning .error(.divByZero) when b == 0, .error(.overflow) when a == Int.min and b is -1 or 1, and .number(a / b) otherwise.** — `CheckedArith.div`
```swift
public static func div(_ a: Int, _ b: Int) -> CellValue
  ensures b == 0 ==> \result == .error(.divByZero)
  ensures (b != 0 && a == -9_223_372_036_854_775_808 && (b == -1 || b == 1)) ==> \result == .error(.overflow)
  ensures (b != 0 && !(a == -9_223_372_036_854_775_808 && (b == -1 || b == 1))) ==> \result == .number(a / b)
```
- Back-translation: Division by zero returns a divByZero error. Int.min divided by -1 or by 1 returns an overflow error. Every other input returns the number a / b. The b == 1 case is reported as overflow although Int.min / 1 is representable; this matches add and sub, which also reject Int.min as a result.

**Size-bound contract for exprDependencies: returns a set of at most 10,000 CellRefs.** — `exprDependencies`
```swift
public func exprDependencies(_ expr: FormulaExpr) -> Set<CellRef>
  ensures \result.count <= 10_000
```
- Back-translation: The set of cell references returned for a formula expression has at most 10,000 elements. Nothing is said about which references it contains, so returning an empty set for every expression would satisfy the contract.

**Given at most 256 keys, returns a set of at most keys.count CellRefs whose membership on keys matches contentDependsOn(content, keys[m]) for every index m.** — `cellDepsInKeys`
```swift
public func cellDepsInKeys(_ content: CellContent, _ keys: [CellRef]) -> Set<CellRef>
  requires keys.count <= 256
  ensures \result.count <= keys.count
  ensures forall(m, (0 <= m && m < keys.count) ==> (\result.contains(keys[m]) == contentDependsOn(content, keys[m])))
```
- Back-translation: For every entry of keys (at most 256), the result contains that reference exactly when the content depends on it according to contentDependsOn. The result has no more elements than keys has entries. The contract does not state that the result is a subset of keys: a non-key element could be present as long as the count bound holds.

**Builds a dependency map of size <= keys.count for at most 256 distinct keys, mapping every key k to a non-nil set whose membership on keys agrees with contentDependsOn(cells[k] ?? .blank, keys[q]).** — `buildDependencyMap`
```swift
public func buildDependencyMap(keys: [CellRef], cells: [CellRef: CellContent]) -> [CellRef: Set<CellRef>]
  requires keys.count <= 256
  requires forall(i, (0 <= i && i < keys.count) ==> forall(j, (i < j && j < keys.count) ==> keys[i] != keys[j]))
  ensures \result.count <= keys.count
  ensures forall(m, (0 <= m && m < keys.count) ==> \result[keys[m]] != nil)
  ensures forall(m, (0 <= m && m < keys.count) ==> forall(q, (0 <= q && q < keys.count) ==> (\result[keys[m]]!.contains(keys[q]) == contentDependsOn(cells[keys[m]] ?? .blank, keys[q]))))
```
- Back-translation: For up to 256 distinct keys, the returned map has an entry for every key and, because its size is at most the number of keys, no other entries. For any two keys k and q, k's dependency set contains q exactly when k's content (blank if absent from cells) depends on q. Elements of a dependency set that are not in keys are unconstrained.

**Returns the index of an unresolved key whose dependencies are all already in resolved, or nil if no unresolved key is ready.** — `findNextReadyKey`
```swift
public func findNextReadyKey(
  keys: [CellRef],
  depsMap: [CellRef: Set<CellRef>],
  resolved: Set<CellRef>,
  unresolved: Set<CellRef>
) -> Int?
  requires keys.count <= 256
  requires forall(m, (0 <= m && m < keys.count) ==> depsMap[keys[m]] != nil)
  ensures switch \result { case .some(let idx): 0 <= idx && idx < keys.count && unresolved.contains(keys[idx]) && depsMap[keys[idx]]!.isSubset(of: resolved); case .none: forall(m, (0 <= m && m < keys.count && unresolved.contains(keys[m])) ==> !depsMap[keys[m]]!.isSubset(of: resolved)) }
```
- Back-translation: If an index is returned, it is a valid index into keys, its key is in unresolved, and all of that key's dependencies are in resolved. If nil is returned, no key that is in unresolved has all its dependencies in resolved. The contract does not say the returned index is the first such one, or that the key is absent from resolved.

**Runs Kahn's topological sort over at most 256 distinct keys and their dependency map, partitioning keys into disjoint resolved cells (in a duplicate-free dependency-respecting rank order) and cycleCells (each having at least one unresolved dependency).** — `computeTopologicalPlan`
```swift
public func computeTopologicalPlan(keys: [CellRef], depsMap: [CellRef: Set<CellRef>]) -> EvaluationPlan
  requires keys.count <= 256
  requires forall(i, (0 <= i && i < keys.count) ==> forall(j, (i < j && j < keys.count) ==> keys[i] != keys[j]))
  requires forall(m, (0 <= m && m < keys.count) ==> depsMap[keys[m]] != nil)
  ensures \result.order.count <= keys.count
  ensures \result.resolved.count == \result.order.count
  ensures \result.order.count + \result.cycleCells.count == keys.count
  ensures \result.deps == depsMap
  ensures \result.resolved.isDisjoint(with: \result.cycleCells)
  ensures forall(i, (0 <= i && i < \result.order.count) ==> (\result.resolved.contains(\result.order[i]) && \result.ranks[\result.order[i]] == i && keys.contains(\result.order[i])))
  ensures forall(i, (0 <= i && i < \result.order.count) ==> forall(j, (i < j && j < \result.order.count) ==> \result.order[i] != \result.order[j]))
  ensures forall(m, (0 <= m && m < keys.count) ==> (\result.resolved.contains(keys[m]) != \result.cycleCells.contains(keys[m])))
  ensures forall(m, (0 <= m && m < keys.count && \result.resolved.contains(keys[m])) ==> (\result.ranks[keys[m]] != nil && 0 <= \result.ranks[keys[m]]! && \result.ranks[keys[m]]! < \result.order.count && \result.order[\result.ranks[keys[m]]!] == keys[m]))
  ensures forall(i, (0 <= i && i < \result.order.count) ==> (\result.deps[\result.order[i]] != nil && forall(m, (0 <= m && m < keys.count && \result.deps[\result.order[i]]!.contains(keys[m])) ==> (\result.ranks[keys[m]] != nil && 0 <= \result.ranks[keys[m]]! && \result.ranks[keys[m]]! < i && \result.order[\result.ranks[keys[m]]!] == keys[m]))))
  ensures forall(m, (0 <= m && m < keys.count && \result.cycleCells.contains(keys[m])) ==> !\result.deps[keys[m]]!.isSubset(of: \result.resolved))
```
- Back-translation: For up to 256 distinct keys with dependency entries, the plan splits the keys into two disjoint groups, resolved and cycleCells: each key is in exactly one, and their counts add up to the number of keys. order lists resolved keys without repetition, and ranks gives each one its position. Every dependency that is itself a key, of an ordered cell, appears earlier in the order. Each cycleCells key has at least one dependency outside resolved. The plan's deps equals the input map. The contract does not state that a cycleCells key lies on an actual cycle; it could be downstream of one or depend on a reference outside keys.

**Computes an EvaluationPlan for at most 256 distinct keys and cell contents, recording exact intra-key dependencies for every key and partitioning keys into disjoint resolved cells (in a duplicate-free dependency-respecting rank order) and cycleCells (each with at least one unresolved dependency).** — `computeEvaluationPlan`
```swift
public func computeEvaluationPlan(keys: [CellRef], cells: [CellRef: CellContent]) -> EvaluationPlan
  requires keys.count <= 256
  requires forall(i, (0 <= i && i < keys.count) ==> forall(j, (i < j && j < keys.count) ==> keys[i] != keys[j]))
  ensures \result.order.count <= keys.count
  ensures \result.resolved.count == \result.order.count
  ensures \result.order.count + \result.cycleCells.count == keys.count
  ensures \result.resolved.isDisjoint(with: \result.cycleCells)
  ensures forall(i, (0 <= i && i < \result.order.count) ==> (\result.resolved.contains(\result.order[i]) && \result.ranks[\result.order[i]] == i && keys.contains(\result.order[i])))
  ensures forall(i, (0 <= i && i < \result.order.count) ==> forall(j, (i < j && j < \result.order.count) ==> \result.order[i] != \result.order[j]))
  ensures forall(m, (0 <= m && m < keys.count) ==> (\result.resolved.contains(keys[m]) != \result.cycleCells.contains(keys[m])))
  ensures forall(m, (0 <= m && m < keys.count && \result.resolved.contains(keys[m])) ==> (\result.ranks[keys[m]] != nil && 0 <= \result.ranks[keys[m]]! && \result.ranks[keys[m]]! < \result.order.count && \result.order[\result.ranks[keys[m]]!] == keys[m]))
  ensures forall(m, (0 <= m && m < keys.count) ==> \result.deps[keys[m]] != nil)
  ensures forall(m, (0 <= m && m < keys.count) ==> forall(q, (0 <= q && q < keys.count) ==> (\result.deps[keys[m]]!.contains(keys[q]) == contentDependsOn(cells[keys[m]] ?? .blank, keys[q]))))
  ensures forall(i, (0 <= i && i < \result.order.count) ==> (\result.deps[\result.order[i]] != nil && forall(m, (0 <= m && m < keys.count && \result.deps[\result.order[i]]!.contains(keys[m])) ==> (\result.ranks[keys[m]] != nil && 0 <= \result.ranks[keys[m]]! && \result.ranks[keys[m]]! < i && \result.order[\result.ranks[keys[m]]!] == keys[m]))))
  ensures forall(m, (0 <= m && m < keys.count && \result.cycleCells.contains(keys[m])) ==> !\result.deps[keys[m]]!.isSubset(of: \result.resolved))
```
- Back-translation: For up to 256 distinct keys and a cell map, the plan partitions the keys into resolved and cycleCells. order lists resolved keys without duplicates, with ranks matching positions, and every key dependency of an ordered cell comes before it. Among keys, the plan's dependency sets match contentDependsOn exactly (absent cells count as blank). Every cycleCells key has some dependency outside resolved. This does not state that it is on a true cycle, and dependencies outside keys are unconstrained.

**Initializes an empty SheetModel with no cells and empty undo/redo stacks.** — `SheetModel.init`
```swift
public init()
  ensures \result.cells.isEmpty && \result.undoStack.isEmpty && \result.redoStack.isEmpty
```
- Back-translation: A newly initialized model has no cells, an empty undo stack and an empty redo stack.

**When cells.count < 256 and undoStack.count < 64, sets a valid cell ref to content (removing it if .blank) while leaving all other valid cells' contents and the set of other occupied keys unchanged, appending the previous cells snapshot onto undoStack (preserving prior undoStack entries) and clearing redoStack.** — `SheetModel.setCell`
```swift
public mutating func setCell(_ ref: CellRef, content: CellContent)
  requires ref.isValid
  requires cells.count < 256
  requires undoStack.count < 64
  ensures undoStack.count == \old(self).undoStack.count + 1
  ensures undoStack[undoStack.count - 1] == \old(self).cells
  ensures Array(undoStack[0 ..< \old(self).undoStack.count]) == \old(self).undoStack
  ensures redoStack.isEmpty
  ensures content == .blank ==> cells[ref] == nil
  ensures content != .blank ==> cells[ref] == content
  ensures Set<CellRef>(cells.keys).subtracting([ref]) == Set<CellRef>(\old(self).cells.keys).subtracting([ref])
  ensures forall(c, (0 <= c && c < 26) ==> forall(r, (1 <= r && r <= 999 && CellRef(uncheckedCol: UInt8(c), row: UInt16(r)) != ref) ==> cells[CellRef(uncheckedCol: UInt8(c), row: UInt16(r))] == \old(self).cells[CellRef(uncheckedCol: UInt8(c), row: UInt16(r))]))
```
- Back-translation: Setting a valid cell pushes the previous cell map onto the undo stack, keeping earlier entries, and clears the redo stack. Blank content removes the cell; other content is stored at ref. The set of keys other than ref is unchanged, and every other cell in columns 0-25 and rows 1-999 keeps its value. The cells.count < 256 requirement applies even when overwriting or clearing an existing cell. The contract does not state the values of any other invalid-coordinate keys.

**When undoStack is empty, leaves self unchanged and returns false; when undoStack is non-empty (and redoStack.count < 64), pops undoStack into cells and pushes the prior cells onto redoStack (preserving remaining entries of both stacks), returning true.** — `SheetModel.undo`
```swift
public mutating func undo() -> Bool
  requires undoStack.isEmpty || redoStack.count < 64
  ensures \old(self).undoStack.isEmpty ==> (!\result && self == \old(self))
  ensures !\old(self).undoStack.isEmpty ==> (\result && cells == \old(self).undoStack[\old(self).undoStack.count - 1] && undoStack == Array(\old(self).undoStack[0 ..< (\old(self).undoStack.count - 1)]) && redoStack.count == \old(self).redoStack.count + 1 && Array(redoStack[0 ..< \old(self).redoStack.count]) == \old(self).redoStack && redoStack[redoStack.count - 1] == \old(self).cells)
```
- Back-translation: If the undo stack is empty, undo returns false and changes nothing. Otherwise it returns true, restores cells to the top of the undo stack, pops that entry, and pushes the previous cells onto the redo stack, keeping older redo entries.

**When redoStack is empty, leaves self unchanged and returns false; when redoStack is non-empty (and undoStack.count < 64), pops redoStack into cells and pushes the prior cells onto undoStack (preserving remaining entries of both stacks), returning true.** — `SheetModel.redo`
```swift
public mutating func redo() -> Bool
  requires redoStack.isEmpty || undoStack.count < 64
  ensures \old(self).redoStack.isEmpty ==> (!\result && self == \old(self))
  ensures !\old(self).redoStack.isEmpty ==> (\result && cells == \old(self).redoStack[\old(self).redoStack.count - 1] && redoStack == Array(\old(self).redoStack[0 ..< (\old(self).redoStack.count - 1)]) && undoStack.count == \old(self).undoStack.count + 1 && Array(undoStack[0 ..< \old(self).undoStack.count]) == \old(self).undoStack && undoStack[undoStack.count - 1] == \old(self).cells)
```
- Back-translation: If the redo stack is empty, redo returns false and changes nothing. Otherwise it returns true, restores cells to the top of the redo stack, pops that entry, and pushes the previous cells onto the undo stack, keeping older undo entries.

**Evaluates up to 256 distinct activeKeys by partitioning them into disjoint duplicate-free order (in dependency-respecting topological rank order with a value populated for every resolved cell) and cycleCells (each marked with .error(.cycle) and having an unresolved dependency), recording exact intra-key dependencies.** — `SheetModel.evaluate`
```swift
public func evaluate(activeKeys: [CellRef]) -> SheetEvaluation
  requires activeKeys.count <= 256
  requires forall(i, (0 <= i && i < activeKeys.count) ==> forall(j, (i < j && j < activeKeys.count) ==> activeKeys[i] != activeKeys[j]))
  ensures \result.order.count <= activeKeys.count
  ensures \result.order.count + \result.cycleCells.count == activeKeys.count
  ensures forall(i, (0 <= i && i < \result.order.count) ==> (!\result.cycleCells.contains(\result.order[i]) && activeKeys.contains(\result.order[i])))
  ensures forall(m, (0 <= m && m < activeKeys.count) ==> (\result.order.contains(activeKeys[m]) != \result.cycleCells.contains(activeKeys[m])))
  ensures forall(i, (0 <= i && i < \result.order.count) ==> forall(j, (i < j && j < \result.order.count) ==> \result.order[i] != \result.order[j]))
  ensures forall(m, (0 <= m && m < activeKeys.count) ==> \result.deps[activeKeys[m]] != nil)
  ensures forall(m, (0 <= m && m < activeKeys.count) ==> forall(q, (0 <= q && q < activeKeys.count) ==> (\result.deps[activeKeys[m]]!.contains(activeKeys[q]) == contentDependsOn(cells[activeKeys[m]] ?? .blank, activeKeys[q]))))
  ensures forall(i, (0 <= i && i < \result.order.count) ==> (\result.ranks[\result.order[i]] == i && \result.values[\result.order[i]] != nil))
  ensures forall(i, (0 <= i && i < \result.order.count) ==> (\result.deps[\result.order[i]] != nil && forall(m, (0 <= m && m < activeKeys.count && \result.deps[\result.order[i]]!.contains(activeKeys[m])) ==> (\result.ranks[activeKeys[m]] != nil && 0 <= \result.ranks[activeKeys[m]]! && \result.ranks[activeKeys[m]]! < i && \result.order[\result.ranks[activeKeys[m]]!] == activeKeys[m]))))
  ensures forall(m, (0 <= m && m < activeKeys.count && \result.cycleCells.contains(activeKeys[m])) ==> (\result.values[activeKeys[m]] == .error(.cycle) && !\result.deps[activeKeys[m]]!.isSubset(of: Set(\result.order))))
```
- Back-translation: For up to 256 distinct active keys, each is either in the evaluation order or in cycleCells, never both. Ordered cells are distinct, come after all their active-key dependencies, have rank equal to position, and have some value. Every cycleCells key has the value .error(.cycle) and at least one dependency not in the order. Dependency sets agree with contentDependsOn over the active keys. The contract says nothing about what value an ordered cell gets, so formula arithmetic is not verified here. It also does not state that a cell marked .cycle is on a real cycle: dependencies outside activeKeys are unconstrained.

**Attempts to tokenize a formula string of length <= 256; if it succeeds, produces at most input.count tokens (may throw SheetError on invalid input).** — `tokenizeFormula`
```swift
public func tokenizeFormula(_ input: String) throws(SheetError) -> [Token]
  requires input.count <= 256
  ensures switch \result { case .success(let toks): toks.count <= input.count; case .failure: true }
```
- Back-translation: For input of at most 256 characters, a successful tokenization yields no more tokens than there are characters. Nothing is said about which tokens are produced or when it fails; always throwing would satisfy the contract.

**Progress contract for additive parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure).** — `parseAddSub`
```swift
public func parseAddSub(_ tokens: [Token], at pos: Int, fuel: Int) throws(SheetError) -> ParsedNode
  requires 0 <= pos && pos <= tokens.count
  requires tokens.count <= 256
  requires 0 <= fuel && fuel <= 64
  ensures switch \result { case .success(let node): pos < node.nextPos && node.nextPos <= tokens.count; case .failure: true }
```
- Back-translation: If parsing succeeds, the returned next position is strictly after the start and no greater than the number of tokens. Nothing is said about the parsed expression or the conditions for failure.

**Progress contract for multiplicative parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure).** — `parseMulDiv`
```swift
public func parseMulDiv(_ tokens: [Token], at pos: Int, fuel: Int) throws(SheetError) -> ParsedNode
  requires 0 <= pos && pos <= tokens.count
  requires tokens.count <= 256
  requires 0 <= fuel && fuel <= 64
  ensures switch \result { case .success(let node): pos < node.nextPos && node.nextPos <= tokens.count; case .failure: true }
```
- Back-translation: A successful parse consumes at least one token and does not move past the end of the token list. Nothing is said about the parsed expression or failures.

**Progress contract for unary parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure).** — `parseUnary`
```swift
public func parseUnary(_ tokens: [Token], at pos: Int, fuel: Int) throws(SheetError) -> ParsedNode
  requires 0 <= pos && pos <= tokens.count
  requires tokens.count <= 256
  requires 0 <= fuel && fuel <= 64
  ensures switch \result { case .success(let node): pos < node.nextPos && node.nextPos <= tokens.count; case .failure: true }
```
- Back-translation: A successful parse ends at a position strictly after pos and within the token list. Nothing is said about the parsed expression or failures.

**Progress contract for primary parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure).** — `parsePrimary`
```swift
public func parsePrimary(_ tokens: [Token], at pos: Int, fuel: Int) throws(SheetError) -> ParsedNode
  requires 0 <= pos && pos <= tokens.count
  requires tokens.count <= 256
  requires 0 <= fuel && fuel <= 64
  ensures switch \result { case .success(let node): pos < node.nextPos && node.nextPos <= tokens.count; case .failure: true }
```
- Back-translation: A successful parse advances the position by at least one without exceeding the token count. Nothing is said about the parsed expression or failures.

**Returns true if and only if col is in 0..<26 and row is in 1...999.** — `CellRef.isValid`
```swift
public var isValid: Bool
  ensures \result == (col < 26 && row >= 1 && row <= 999)
```
- Back-translation: A cell reference is valid exactly when its column is below 26 and its row is between 1 and 999. This is a definitional specification of the property.

**Initializes a CellRef directly with the given col and row without bounds validation.** — `CellRef.init`
```swift
public init(uncheckedCol col: UInt8, row: UInt16)
  ensures \result.col == col && \result.row == row
```
- Back-translation: The unchecked initializer stores the given column and row as they are. It says nothing about validity.

**Returns a valid CellRef with the given col and row when col < 26 and 1 <= row <= 999, or nil otherwise.** — `CellRef.init?`
```swift
public init?(col: UInt8, row: UInt16)
  ensures switch \result { case .some(let ref): ref.col == col && ref.row == row && ref.isValid; case .none: col >= 26 || row < 1 || row > 999 }
```
- Back-translation: If the failable initializer returns a reference, it has the given column and row and is valid. If it returns nil, the column is at least 26 or the row is outside 1-999.

**Orders CellRefs lexicographically by row first, then by column.** — `CellRef.<`
```swift
public static func < (lhs: CellRef, rhs: CellRef) -> Bool
  ensures \result == (lhs.row < rhs.row || (lhs.row == rhs.row && lhs.col < rhs.col))
```
- Back-translation: One reference is less than another exactly when its row is smaller, or the rows are equal and its column is smaller (row-major order).

**Maps an uppercase ASCII letter A-Z to its 0-based column index 0..<26 whose columnLetter matches ch, returning nil for any character other than A-Z.** — `CellRef.columnIndex`
```swift
public static func columnIndex(_ ch: Character) -> UInt8?
  ensures switch \result { case .some(let c): c < 26 && CellRef.columnLetter(c) == ch; case .none: ch != "A" && ch != "B" && ch != "C" && ch != "D" && ch != "E" && ch != "F" && ch != "G" && ch != "H" && ch != "I" && ch != "J" && ch != "K" && ch != "L" && ch != "M" && ch != "N" && ch != "O" && ch != "P" && ch != "Q" && ch != "R" && ch != "S" && ch != "T" && ch != "U" && ch != "V" && ch != "W" && ch != "X" && ch != "Y" && ch != "Z" }
```
- Back-translation: If an index is returned, it is below 26 and its column letter is the input character. If nil is returned, the character is none of the uppercase letters A through Z.

**Formats a valid CellRef as a string of length 2 to 4 (2 for rows 1...9, 3 for 10...99, 4 for 100...999) starting with CellRef.columnLetter(col).** — `CellRef.format`
```swift
public func format() -> String
  requires isValid
  ensures 2 <= \result.count && \result.count <= 4
  ensures \result.first == CellRef.columnLetter(col)
  ensures row < 10 ==> \result.count == 2
  ensures (10 <= row && row < 100) ==> \result.count == 3
  ensures row >= 100 ==> \result.count == 4
```
- Back-translation: For a valid reference, the formatted string is 2 to 4 characters long and starts with the column letter. Its length is 2 for rows below 10, 3 for rows 10-99 and 4 for rows 100 and above. The contract does not say the remaining characters are the digits of the row.

**Attempts to parse a raw string (length <= 32) as a CellRef; whenever it returns a non-nil CellRef, that CellRef is valid (and strings shorter than 2 or longer than 4 characters always return nil).** — `CellRef.parse`
```swift
public static func parse(_ raw: String) -> CellRef?
  requires raw.count <= 32
  ensures switch \result { case .some(let ref): ref.isValid && 2 <= raw.count && raw.count <= 4; case .none: true }
```
- Back-translation: For input of at most 32 characters, if parsing returns a reference, that reference is valid and the input is 2 to 4 characters long. The contract does not connect the returned column or row to the input text, and says nothing about when nil is returned, so always returning nil would satisfy it.

**Returns true if and only if both start and end are valid cell references.** — `CellRange.isValid`
```swift
public var isValid: Bool
  ensures \result == (start.isValid && end.isValid)
```
- Back-translation: A range is valid exactly when both its start and end references are valid. This is definitional.

**Returns the smaller column index of start and end.** — `CellRange.minCol`
```swift
public var minCol: UInt8
  ensures \result == (start.col <= end.col ? start.col : end.col)
```
- Back-translation: minCol is the smaller of the start and end columns.

**Returns the larger column index of start and end.** — `CellRange.maxCol`
```swift
public var maxCol: UInt8
  ensures \result == (start.col >= end.col ? start.col : end.col)
```
- Back-translation: maxCol is the larger of the start and end columns.

**Returns the smaller row number of start and end.** — `CellRange.minRow`
```swift
public var minRow: UInt16
  ensures \result == (start.row <= end.row ? start.row : end.row)
```
- Back-translation: minRow is the smaller of the start and end rows.

**Returns the larger row number of start and end.** — `CellRange.maxRow`
```swift
public var maxRow: UInt16
  ensures \result == (start.row >= end.row ? start.row : end.row)
```
- Back-translation: maxRow is the larger of the start and end rows.

**For a valid range, returns the positive total number of cells in the inclusive rectangle spanned by start and end.** — `CellRange.cellCount`
```swift
public var cellCount: Int
  requires isValid
  ensures \result >= 1
  ensures \result == (Int(maxRow) - Int(minRow) + 1) * (Int(maxCol) - Int(minCol) + 1)
```
- Back-translation: For a valid range, the cell count is the number of rows spanned times the number of columns spanned, counting both ends, and is at least 1.

**Returns true if and only if ref is valid and lies inclusively within [minCol...maxCol] and [minRow...maxRow].** — `CellRange.contains`
```swift
public func contains(_ ref: CellRef) -> Bool
  ensures \result == (ref.isValid && minCol <= ref.col && ref.col <= maxCol && minRow <= ref.row && ref.row <= maxRow)
```
- Back-translation: A range contains a reference exactly when the reference is valid and its column and row fall within the range's inclusive column and row bounds. The range itself is not required to be valid.

