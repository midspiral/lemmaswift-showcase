# Guarantees: DecisionCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **27** verified contracts: 27 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `DecisionEditor.replacingFactors` | Replaces the factor list on side (within capacity) on a valid decision, returning a valid decision with the same id, updated factors on side, and the opposite side unchanged. | ✅ confirmed |
| `DecisionEditor.appendFactor` | Appends factor to side of a valid decision with distinct factor IDs, preserving validity, prior factors, UUID uniqueness, and the opposite side; throws tooManyFactors when full or duplicateFactorId on ID collision. | ✅ confirmed |
| `DecisionEditor.updateFactor` | Replaces the factor at in-bounds index on side of a valid decision while preserving validity, UUID uniqueness, untouched items, and the opposite side; throws indexOutOfBounds or duplicateFactorId on invalid input. | ✅ confirmed |
| `DecisionEditor.setImportance` | Updates the importance tier of the factor at in-bounds index on side via withImportance into canonical form while leaving all other factors and the opposite side unchanged; throws indexOutOfBounds if index is out of range. | ✅ confirmed |
| `DecisionEditor.toggleKind` | Flips the kind of the factor at in-bounds index on side via toggledKind into canonical form while leaving all other factors and the opposite side unchanged; throws indexOutOfBounds if index is out of range. | ✅ confirmed |
| `DecisionEditor.removeFactor` | Removes the factor at in-bounds index from side, preserving validity, UUID uniqueness, the relative order of remaining factors, and the opposite side; throws indexOutOfBounds if index is out of range. | ✅ confirmed |
| `DecisionEditor.swapAdjacent` | Swaps factors[index] and factors[index + 1] while leaving all other indices unchanged, producing a same-length multiset permutation with pairwise distinct IDs. | ✅ confirmed |
| `DecisionEditor.moveFactor` | Moves the factor from sourceIndex to destinationIndex on side, returning a valid decision whose side factors are a multiset permutation with the moved item at destinationIndex, distinct IDs, and opposite side unchanged; throws indexOutOfBounds if either index is out of range. | ✅ confirmed |
| `DecisionEditor.swapOptions` | Swaps optionA and optionB on a valid decision while preserving validity and id. | ✅ confirmed |
| `DecisionHistory.make` | Creates a valid DecisionHistory with current == initial, empty past and future stacks, and maxDepth clamped into 1...maxHistoryEntries. | ✅ confirmed |
| `DecisionHistory.record` | Preserves validity and maxDepth; leaves self unchanged if nextState == current, otherwise sets current to nextState, clears future, and pushes old current onto past (appending without dropping entries when past had room). | ✅ confirmed |
| `DecisionHistory.undo` | Preserves validity and maxDepth; returns false without changing self when past is empty, otherwise returns true, pops the last past state into current, and pushes old current onto future (without dropping entries when future had room). | ✅ confirmed |
| `DecisionHistory.redo` | Preserves validity and maxDepth; returns false without changing self when future is empty, otherwise returns true, pops the last future state into current, and pushes old current onto past (without dropping entries when past had room). | ✅ confirmed |
| `Importance.weight` | Returns the positive numeric weight magnitude for this importance tier in 1...DecisionLimits.maxFactorWeight. | ✅ confirmed |
| `OptionSide.opposite` | Returns the opposing OptionSide, never equal to self. | ✅ confirmed |
| `DecisionFactor.signedWeight` | Returns the signed score contribution in -maxFactorWeight...maxFactorWeight: +importance.weight for .pro and -importance.weight for .con. | ✅ confirmed |
| `DecisionFactor.withImportance` | Returns a canonical factor preserving id, text, and notes with importance set to newImportance, aligning dealBreaker to .con (veto) and must to .pro (must-have) while preserving kind for low/medium/high. | ✅ confirmed |
| `DecisionFactor.toggledKind` | Flips kind between .pro and .con while preserving id, text, and notes, mapping .dealBreaker <-> .must and keeping low/medium/high importance unchanged so the result is canonical. | ✅ confirmed |
| `OptionTally.totalFactorCount` | Returns the total number of factors (proCount + conCount) for valid non-negative counts within maxFactorsPerOption. | ✅ confirmed |
| `OptionTally.totalWeight` | For a valid tally, returns proPoints + conPoints in 0...DecisionLimits.maxOptionScore. | ✅ confirmed |
| `DecisionComparison.balancePercentB` | Given balancePercentA in 0...100, returns the complementary balance percentage for Option B in 0...100 summing with balancePercentA to 100. | ✅ confirmed |
| `ScoringEngine.evaluateOption` | Evaluates at most maxFactorsPerOption factors into a valid OptionTally accounting for every factor (proCount + conCount == factors.count) and matching tallyPrefix(factors, count: factors.count). | ✅ confirmed |
| `ScoringEngine.compareTallies` | Compares two valid option tallies into a DecisionComparison preserving both tallies, non-negative scoreMargin, balancePercentA in 0...100 directionally matching winner (>50 for optionA, <50 for optionB, ==50 for tie), reason == .tied iff winner == .tie, and bothHaveDealBreakers matching both tallies having deal breakers. | ✅ confirmed |
| `ScoringEngine.evaluateDecision` | Evaluates both options of a valid Decision into valid tallies accounting for all factors on each side and a directionally consistent balancePercentA in 0...100. | ✅ confirmed |
| `SensitivityAnalyzer.minimalWeightCombo` | Decomposes points in 0...1001 into non-negative counts (high, medium, low) satisfying high*3 + medium*2 + low == points with at most 1 medium and at most 1 low. | ✅ confirmed |
| `SensitivityAnalyzer.withoutIndex` | Removes the element at valid index from factors (within maxFactorsPerOption), returning an array of length count - 1 preserving the order of all other elements. | ✅ confirmed |
| `SensitivityAnalyzer.analyze` | Analyzes a valid Decision, returning the baseline comparison from evaluating both options and a list of SingleFactorFlips where each flip points to a valid in-bounds factor with matching ID on its side whose removal produces newWinner != baseline.winner. | ✅ confirmed |

## Confirmed Guarantees

**Replaces the factor list on side (within capacity) on a valid decision, returning a valid decision with the same id, updated factors on side, and the opposite side unchanged.** — `DecisionEditor.replacingFactors`
```swift
public static func replacingFactors(
    _ factors: [DecisionFactor],
    on side: OptionSide,
    in decision: Decision
  ) -> Decision
  requires decision.isValid
  requires factors.count <= DecisionLimits.maxFactorsPerOption
  ensures \result.isValid
  ensures \result.id == decision.id
  ensures \result.option(for: side).factors == factors
  ensures \result.option(for: side.opposite) == decision.option(for: side.opposite)
```
- Back-translation: Given a valid decision and a factor list no longer than the per-option maximum, the result is a valid decision with the same id. The chosen side's factors are exactly the supplied list, and the opposite option is unchanged. Unique factor ids are not required of the input. Nothing is said about the chosen option's other fields or any other decision fields.

**Appends factor to side of a valid decision with distinct factor IDs, preserving validity, prior factors, UUID uniqueness, and the opposite side; throws tooManyFactors when full or duplicateFactorId on ID collision.** — `DecisionEditor.appendFactor`
```swift
public static func appendFactor(
    _ factor: DecisionFactor,
    to side: OptionSide,
    in decision: Decision
  ) throws(DecisionError) -> Decision
  requires decision.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  ensures switch \result { case .success(let next): decision.option(for: side).factors.count < DecisionLimits.maxFactorsPerOption && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count ==> decision.option(for: side).factors[k].id != factor.id) && next.isValid && next.option(for: side.opposite) == decision.option(for: side.opposite) && next.option(for: side).factors.count == decision.option(for: side).factors.count + 1 && next.option(for: side).factors[decision.option(for: side).factors.count] == factor && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.option(for: side).factors.count ==> next.option(for: side).factors[i].id != next.option(for: side).factors[j].id)); case .failure(let err): (decision.option(for: side).factors.count >= DecisionLimits.maxFactorsPerOption && err == .tooManyFactors) || (decision.option(for: side).factors.count < DecisionLimits.maxFactorsPerOption && exists(k: int, 0 <= k && k < decision.option(for: side).factors.count && decision.option(for: side).factors[k].id == factor.id) && err == .duplicateFactorId) }
```
- Back-translation: On success, the chosen side had fewer than the maximum number of factors and none had the new factor's id. The result is valid, the opposite option is unchanged, the new factor is placed at the end, all earlier factors keep their positions and values, and ids on that side remain pairwise distinct. On failure, either the side was already at or above the maximum and the error is tooManyFactors, or it was below the maximum, an existing factor had the same id, and the error is duplicateFactorId. So the call must succeed when there is room and no duplicate, and the capacity error takes priority. Preservation of the decision id is not stated.

**Replaces the factor at in-bounds index on side of a valid decision while preserving validity, UUID uniqueness, untouched items, and the opposite side; throws indexOutOfBounds or duplicateFactorId on invalid input.** — `DecisionEditor.updateFactor`
```swift
public static func updateFactor(
    at index: Int,
    on side: OptionSide,
    with factor: DecisionFactor,
    in decision: Decision
  ) throws(DecisionError) -> Decision
  requires decision.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  ensures switch \result { case .success(let next): 0 <= index && index < decision.option(for: side).factors.count && next.isValid && next.option(for: side.opposite) == decision.option(for: side.opposite) && next.option(for: side).factors.count == decision.option(for: side).factors.count && next.option(for: side).factors[index] == factor && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count && k != index ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.option(for: side).factors.count ==> next.option(for: side).factors[i].id != next.option(for: side).factors[j].id)); case .failure(let err): ((index < 0 || index >= decision.option(for: side).factors.count) && err == .indexOutOfBounds) || (0 <= index && index < decision.option(for: side).factors.count && exists(k: int, 0 <= k && k < decision.option(for: side).factors.count && k != index && decision.option(for: side).factors[k].id == factor.id) && err == .duplicateFactorId) }
```
- Back-translation: On success, the index was in bounds, the result is valid, the opposite option is unchanged, the factor count is unchanged, the entry at the index is the supplied factor, all other entries are unchanged, and ids are unique. On failure, either the index was out of bounds (indexOutOfBounds), or it was in bounds and a factor at a different position already had the new factor's id (duplicateFactorId). Preservation of the decision id is not stated.

**Updates the importance tier of the factor at in-bounds index on side via withImportance into canonical form while leaving all other factors and the opposite side unchanged; throws indexOutOfBounds if index is out of range.** — `DecisionEditor.setImportance`
```swift
public static func setImportance(
    at index: Int,
    on side: OptionSide,
    to importance: Importance,
    in decision: Decision
  ) throws(DecisionError) -> Decision
  requires decision.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  ensures switch \result { case .success(let next): 0 <= index && index < decision.option(for: side).factors.count && next.isValid && next.option(for: side).factors.count == decision.option(for: side).factors.count && next.option(for: side).factors[index] == decision.option(for: side).factors[index].withImportance(importance) && next.option(for: side).factors[index].importance == importance && next.option(for: side).factors[index].isCanonical && next.option(for: side).factors[index].id == decision.option(for: side).factors[index].id && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count && k != index ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && next.option(for: side.opposite) == decision.option(for: side.opposite); case .failure(let err): (index < 0 || index >= decision.option(for: side).factors.count) && err == .indexOutOfBounds }
```
- Back-translation: On success, the index was in bounds and the result is valid. The factor at the index equals the original with withImportance(importance) applied, so it has that importance, is canonical and keeps its id. All other factors on that side, the count and the opposite option are unchanged. The only possible failure is an out-of-bounds index with indexOutOfBounds, so any in-bounds index succeeds. Preservation of the decision id is not stated. The importance, canonical and id clauses largely repeat what the withImportance equality and contract already give.

**Flips the kind of the factor at in-bounds index on side via toggledKind into canonical form while leaving all other factors and the opposite side unchanged; throws indexOutOfBounds if index is out of range.** — `DecisionEditor.toggleKind`
```swift
public static func toggleKind(
    at index: Int,
    on side: OptionSide,
    in decision: Decision
  ) throws(DecisionError) -> Decision
  requires decision.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  ensures switch \result { case .success(let next): 0 <= index && index < decision.option(for: side).factors.count && next.isValid && next.option(for: side).factors.count == decision.option(for: side).factors.count && next.option(for: side).factors[index] == decision.option(for: side).factors[index].toggledKind() && next.option(for: side).factors[index].kind != decision.option(for: side).factors[index].kind && next.option(for: side).factors[index].isCanonical && next.option(for: side).factors[index].id == decision.option(for: side).factors[index].id && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count && k != index ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && next.option(for: side.opposite) == decision.option(for: side.opposite); case .failure(let err): (index < 0 || index >= decision.option(for: side).factors.count) && err == .indexOutOfBounds }
```
- Back-translation: On success, the index was in bounds and the result is valid. The factor at the index equals the original's toggledKind(), so its kind differs, it is canonical and its id is unchanged. All other factors on that side, the count and the opposite option are unchanged. The only possible failure is an out-of-bounds index with indexOutOfBounds. Preservation of the decision id is not stated.

**Removes the factor at in-bounds index from side, preserving validity, UUID uniqueness, the relative order of remaining factors, and the opposite side; throws indexOutOfBounds if index is out of range.** — `DecisionEditor.removeFactor`
```swift
public static func removeFactor(
    at index: Int,
    from side: OptionSide,
    in decision: Decision
  ) throws(DecisionError) -> Decision
  requires decision.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  ensures switch \result { case .success(let next): 0 <= index && index < decision.option(for: side).factors.count && next.isValid && next.option(for: side.opposite) == decision.option(for: side.opposite) && next.option(for: side).factors.count == decision.option(for: side).factors.count - 1 && forall(k: int, 0 <= k && k < index ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && forall(k: int, index <= k && k < next.option(for: side).factors.count ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k + 1]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.option(for: side).factors.count ==> next.option(for: side).factors[i].id != next.option(for: side).factors[j].id)); case .failure(let err): (index < 0 || index >= decision.option(for: side).factors.count) && err == .indexOutOfBounds }
```
- Back-translation: On success, the index was in bounds, the result is valid, the opposite option is unchanged, and the chosen side has one fewer factor. Factors before the index stay in place, later factors shift down by one, and ids remain unique. The only possible failure is an out-of-bounds index with indexOutOfBounds. Preservation of the decision id is not stated.

**Swaps factors[index] and factors[index + 1] while leaving all other indices unchanged, producing a same-length multiset permutation with pairwise distinct IDs.** — `DecisionEditor.swapAdjacent`
```swift
public static func swapAdjacent(_ factors: [DecisionFactor], at index: Int) -> [DecisionFactor]
  requires 0 <= index && index + 1 < factors.count
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < factors.count ==> factors[i].id != factors[j].id))
  ensures \result.count == factors.count
  ensures \result[index] == factors[index + 1] && \result[index + 1] == factors[index]
  ensures forall(k: int, 0 <= k && k < factors.count && k != index && k != index + 1 ==> \result[k] == factors[k])
  ensures perm(\result, factors)
  ensures forall(i: int, forall(j: int, 0 <= i && i < j && j < \result.count ==> \result[i].id != \result[j].id))
```
- Back-translation: The result has the same length as the input, the elements at index and index+1 are exchanged, every other position is unchanged, the result is a permutation of the input, and ids remain pairwise distinct. The permutation and uniqueness clauses follow from the positional clauses and the precondition.

**Moves the factor from sourceIndex to destinationIndex on side, returning a valid decision whose side factors are a multiset permutation with the moved item at destinationIndex, distinct IDs, and opposite side unchanged; throws indexOutOfBounds if either index is out of range.** — `DecisionEditor.moveFactor`
```swift
public static func moveFactor(
    from sourceIndex: Int,
    to destinationIndex: Int,
    on side: OptionSide,
    in decision: Decision
  ) throws(DecisionError) -> Decision
  requires decision.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  ensures switch \result { case .success(let next): 0 <= sourceIndex && sourceIndex < decision.option(for: side).factors.count && 0 <= destinationIndex && destinationIndex < decision.option(for: side).factors.count && next.isValid && next.option(for: side.opposite) == decision.option(for: side.opposite) && next.option(for: side).factors.count == decision.option(for: side).factors.count && next.option(for: side).factors[destinationIndex] == decision.option(for: side).factors[sourceIndex] && perm(next.option(for: side).factors, decision.option(for: side).factors) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.option(for: side).factors.count ==> next.option(for: side).factors[i].id != next.option(for: side).factors[j].id)); case .failure(let err): (sourceIndex < 0 || sourceIndex >= decision.option(for: side).factors.count || destinationIndex < 0 || destinationIndex >= decision.option(for: side).factors.count) && err == .indexOutOfBounds }
```
- Back-translation: On success, both indices were in bounds, the result is valid, the opposite option is unchanged, the count is unchanged, the element originally at sourceIndex is now at destinationIndex, the new list is a permutation of the old one, and ids are unique. The contract does NOT specify where any other element goes. Their relative order may be arbitrarily scrambled, even when sourceIndex equals destinationIndex, so this does not pin down a 'move' operation. The only possible failure is that either index is out of bounds, with indexOutOfBounds.

**Swaps optionA and optionB on a valid decision while preserving validity and id.** — `DecisionEditor.swapOptions`
```swift
public static func swapOptions(in decision: Decision) -> Decision
  requires decision.isValid
  ensures \result.isValid
  ensures \result.id == decision.id
  ensures \result.optionA == decision.optionB
  ensures \result.optionB == decision.optionA
```
- Back-translation: For a valid decision, the result is valid, has the same id, its optionA is the old optionB and its optionB is the old optionA. Other decision fields are not mentioned.

**Creates a valid DecisionHistory with current == initial, empty past and future stacks, and maxDepth clamped into 1...maxHistoryEntries.** — `DecisionHistory.make`
```swift
public static func make(initial: State, maxDepth: Int) -> DecisionHistory<State>
  ensures \result.isValid
  ensures \result.current == initial
  ensures \result.past.isEmpty && \result.future.isEmpty
  ensures maxDepth < 1 ==> \result.maxDepth == 1
  ensures maxDepth > DecisionLimits.maxHistoryEntries ==> \result.maxDepth == DecisionLimits.maxHistoryEntries
  ensures (1 <= maxDepth && maxDepth <= DecisionLimits.maxHistoryEntries) ==> \result.maxDepth == maxDepth
```
- Back-translation: For any initial state and any maxDepth, the new history is valid, its current state is the initial state, past and future are empty, and maxDepth is clamped to the range from 1 to maxHistoryEntries.

**Preserves validity and maxDepth; leaves self unchanged if nextState == current, otherwise sets current to nextState, clears future, and pushes old current onto past (appending without dropping entries when past had room).** — `DecisionHistory.record`
```swift
public mutating func record(_ nextState: State)
  requires isValid
  ensures isValid
  ensures maxDepth == \old(maxDepth)
  ensures nextState == \old(current) ==> self == \old(self)
  ensures nextState != \old(current) ==> (current == nextState && future.isEmpty && !past.isEmpty && past[past.count - 1] == \old(current))
  ensures (nextState != \old(current) && \old(past).count < maxDepth) ==> (past.count == \old(past).count + 1 && Array(past[0 ..< \old(past).count]) == \old(past))
```
- Back-translation: Recording on a valid history keeps it valid with the same maxDepth. If the new state equals the current one, nothing changes, including future. Otherwise the new state becomes current, future is cleared, and the old current state is the last entry of past. If past had fewer than maxDepth entries, it grows by exactly one and its earlier entries are preserved. When past was already at or above maxDepth, the contract does not say which entries are kept or dropped, or how long past is, beyond being non-empty and whatever isValid implies.

**Preserves validity and maxDepth; returns false without changing self when past is empty, otherwise returns true, pops the last past state into current, and pushes old current onto future (without dropping entries when future had room).** — `DecisionHistory.undo`
```swift
public mutating func undo() -> Bool
  requires isValid
  ensures isValid
  ensures maxDepth == \old(maxDepth)
  ensures \old(past).isEmpty ==> (!\result && self == \old(self))
  ensures !\old(past).isEmpty ==> (\result && current == \old(past)[\old(past).count - 1] && past == Array(\old(past)[0 ..< (\old(past).count - 1)]) && !future.isEmpty && future[future.count - 1] == \old(current))
  ensures (!\old(past).isEmpty && \old(future).count < maxDepth) ==> (future.count == \old(future).count + 1 && Array(future[0 ..< \old(future).count]) == \old(future))
```
- Back-translation: Undo keeps the history valid with the same maxDepth. With an empty past it returns false and changes nothing. Otherwise it returns true, the last past entry becomes current, past loses exactly that entry, and the old current state is the last entry of future. If future had fewer than maxDepth entries, it grows by exactly one with earlier entries preserved. Otherwise the earlier contents of future are not specified.

**Preserves validity and maxDepth; returns false without changing self when future is empty, otherwise returns true, pops the last future state into current, and pushes old current onto past (without dropping entries when past had room).** — `DecisionHistory.redo`
```swift
public mutating func redo() -> Bool
  requires isValid
  ensures isValid
  ensures maxDepth == \old(maxDepth)
  ensures \old(future).isEmpty ==> (!\result && self == \old(self))
  ensures !\old(future).isEmpty ==> (\result && current == \old(future)[\old(future).count - 1] && future == Array(\old(future)[0 ..< (\old(future).count - 1)]) && !past.isEmpty && past[past.count - 1] == \old(current))
  ensures (!\old(future).isEmpty && \old(past).count < maxDepth) ==> (past.count == \old(past).count + 1 && Array(past[0 ..< \old(past).count]) == \old(past))
```
- Back-translation: Redo keeps the history valid with the same maxDepth. With an empty future it returns false and changes nothing. Otherwise it returns true, the last future entry becomes current, future loses exactly that entry, and the old current state is the last entry of past. If past had fewer than maxDepth entries, it grows by exactly one with earlier entries preserved. Otherwise the earlier contents of past are not specified.

**Returns the positive numeric weight magnitude for this importance tier in 1...DecisionLimits.maxFactorWeight.** — `Importance.weight`
```swift
public var weight: Int
  ensures \result >= 1 && \result <= DecisionLimits.maxFactorWeight
```
- Back-translation: Every importance level has a weight between 1 and maxFactorWeight inclusive. The contract does not give the weight of any particular level, and does not require distinct or increasing weights.

**Returns the opposing OptionSide, never equal to self.** — `OptionSide.opposite`
```swift
public var opposite: OptionSide
  ensures \result != self
```
- Back-translation: The opposite of a side is never the side itself. The contract does not say that applying opposite twice returns the original, although that follows if OptionSide has only two cases, which is not shown here.

**Returns the signed score contribution in -maxFactorWeight...maxFactorWeight: +importance.weight for .pro and -importance.weight for .con.** — `DecisionFactor.signedWeight`
```swift
public var signedWeight: Int
  ensures \result >= -DecisionLimits.maxFactorWeight
  ensures \result <= DecisionLimits.maxFactorWeight
  ensures kind == .pro ==> \result == importance.weight
  ensures kind == .con ==> \result == -importance.weight
```
- Back-translation: The signed weight lies between -maxFactorWeight and maxFactorWeight. It equals the importance weight for a pro and the negated importance weight for a con. The range clauses follow from these equalities and the bounds on weight, given that kind is only pro or con.

**Returns a canonical factor preserving id, text, and notes with importance set to newImportance, aligning dealBreaker to .con (veto) and must to .pro (must-have) while preserving kind for low/medium/high.** — `DecisionFactor.withImportance`
```swift
public func withImportance(_ newImportance: Importance) -> DecisionFactor
  ensures \result.id == self.id
  ensures \result.text == self.text
  ensures \result.notes == self.notes
  ensures \result.importance == newImportance
  ensures \result.isCanonical
  ensures newImportance == .dealBreaker ==> (\result.kind == .con && \result.isDealBreakerVeto)
  ensures newImportance == .must ==> (\result.kind == .pro && \result.isMustHave)
  ensures (newImportance == .low || newImportance == .medium || newImportance == .high) ==> \result.kind == self.kind
```
- Back-translation: Setting an importance keeps id, text and notes, sets the new importance, and yields a canonical factor. dealBreaker forces kind con and makes the factor a deal-breaker veto. must forces kind pro and makes it a must-have. low, medium and high keep the original kind.

**Flips kind between .pro and .con while preserving id, text, and notes, mapping .dealBreaker <-> .must and keeping low/medium/high importance unchanged so the result is canonical.** — `DecisionFactor.toggledKind`
```swift
public func toggledKind() -> DecisionFactor
  ensures \result.id == self.id
  ensures \result.text == self.text
  ensures \result.notes == self.notes
  ensures \result.kind != self.kind
  ensures \result.isCanonical
  ensures (self.kind == .con && self.importance == .dealBreaker) ==> \result.importance == .must
  ensures (self.kind == .pro && self.importance == .must) ==> \result.importance == .dealBreaker
  ensures (self.importance == .low || self.importance == .medium || self.importance == .high) ==> \result.importance == self.importance
```
- Back-translation: Toggling keeps id, text and notes, changes the kind, and yields a canonical factor. A con deal-breaker becomes importance must, a pro must becomes dealBreaker, and low, medium and high are unchanged. The importance outcome for a pro dealBreaker or a con must input is not stated explicitly, and is constrained only by canonicality.

**Returns the total number of factors (proCount + conCount) for valid non-negative counts within maxFactorsPerOption.** — `OptionTally.totalFactorCount`
```swift
public var totalFactorCount: Int
  requires proCount >= 0 && conCount >= 0
  requires proCount + conCount <= DecisionLimits.maxFactorsPerOption
  ensures \result == proCount + conCount
```
- Back-translation: The total factor count equals proCount plus conCount. This only restates the computed definition one would expect. The preconditions (non-negative counts, bounded sum) are not needed for the equality itself.

**For a valid tally, returns proPoints + conPoints in 0...DecisionLimits.maxOptionScore.** — `OptionTally.totalWeight`
```swift
public var totalWeight: Int
  requires isValidTally
  ensures \result == proPoints + conPoints
  ensures \result >= 0 && \result <= DecisionLimits.maxOptionScore
```
- Back-translation: For a valid tally, total weight equals proPoints plus conPoints and lies between 0 and maxOptionScore. The equality is definitional, and the bounds rest on whatever isValidTally guarantees.

**Given balancePercentA in 0...100, returns the complementary balance percentage for Option B in 0...100 summing with balancePercentA to 100.** — `DecisionComparison.balancePercentB`
```swift
public var balancePercentB: Int
  requires balancePercentA >= 0 && balancePercentA <= 100
  ensures \result >= 0 && \result <= 100
  ensures balancePercentA + \result == 100
```
- Back-translation: If balancePercentA is between 0 and 100, then balancePercentB is between 0 and 100 and the two sum to 100. In other words B = 100 - A, and the range follows directly from the precondition.

**Evaluates at most maxFactorsPerOption factors into a valid OptionTally accounting for every factor (proCount + conCount == factors.count) and matching tallyPrefix(factors, count: factors.count).** — `ScoringEngine.evaluateOption`
```swift
public static func evaluateOption(_ factors: [DecisionFactor]) -> OptionTally
  requires factors.count <= DecisionLimits.maxFactorsPerOption
  ensures \result.isValidTally
  ensures \result.proCount + \result.conCount == factors.count
  ensures \result == ScoringEngine.tallyPrefix(factors, count: factors.count)
```
- Back-translation: For a factor list within the size limit, the tally is valid, its pro and con counts sum to the number of factors, and it equals tallyPrefix over the whole list. Correctness of points and other fields is only as meaningful as tallyPrefix, whose definition is not shown.

**Compares two valid option tallies into a DecisionComparison preserving both tallies, non-negative scoreMargin, balancePercentA in 0...100 directionally matching winner (>50 for optionA, <50 for optionB, ==50 for tie), reason == .tied iff winner == .tie, and bothHaveDealBreakers matching both tallies having deal breakers.** — `ScoringEngine.compareTallies`
```swift
public static func compareTallies(
    _ tallyA: OptionTally,
    _ tallyB: OptionTally
  ) -> DecisionComparison
  requires tallyA.isValidTally
  requires tallyB.isValidTally
  ensures \result.tallyA == tallyA
  ensures \result.tallyB == tallyB
  ensures \result.scoreMargin >= 0
  ensures \result.balancePercentA >= 0 && \result.balancePercentA <= 100
  ensures \result.winner == .optionA ==> \result.balancePercentA > 50
  ensures \result.winner == .optionB ==> \result.balancePercentA < 50
  ensures \result.winner == .tie ==> \result.balancePercentA == 50
  ensures (\result.winner == .tie) == (\result.reason == .tied)
  ensures \result.bothHaveDealBreakers == (tallyA.dealBreakerCount > 0 && tallyB.dealBreakerCount > 0)
```
- Back-translation: The comparison stores both input tallies unchanged, has a non-negative score margin and a balance for A between 0 and 100. A winning A implies balance above 50, a winning B implies below 50, and a tie implies exactly 50. The winner is tie exactly when the reason is tied. The both-have-deal-breakers flag is true exactly when both tallies have a positive deal-breaker count. Suspiciously, nothing ties the winner, margin or balance to the tallies' scores or deal-breakers: always reporting a tie with balance 50 and margin 0 would satisfy those clauses.

**Evaluates both options of a valid Decision into valid tallies accounting for all factors on each side and a directionally consistent balancePercentA in 0...100.** — `ScoringEngine.evaluateDecision`
```swift
public static func evaluateDecision(_ decision: Decision) -> DecisionComparison
  requires decision.isValid
  ensures \result.tallyA.isValidTally && \result.tallyB.isValidTally
  ensures \result.tallyA.proCount + \result.tallyA.conCount == decision.optionA.factors.count
  ensures \result.tallyB.proCount + \result.tallyB.conCount == decision.optionB.factors.count
  ensures \result.balancePercentA >= 0 && \result.balancePercentA <= 100
  ensures \result.winner == .optionA ==> \result.balancePercentA > 50
  ensures \result.winner == .optionB ==> \result.balancePercentA < 50
  ensures \result.winner == .tie ==> \result.balancePercentA == 50
```
- Back-translation: For a valid decision, both tallies in the result are valid and each tally's pro plus con count equals that option's number of factors. The balance for A is in 0..100 and agrees in direction with the winner. The contract does not say the tallies are computed from the factors beyond their counts, does not relate the result to compareTallies, and does not determine the winner. Always returning a tie at balance 50 would satisfy the winner and balance clauses.

**Decomposes points in 0...1001 into non-negative counts (high, medium, low) satisfying high*3 + medium*2 + low == points with at most 1 medium and at most 1 low.** — `SensitivityAnalyzer.minimalWeightCombo`
```swift
public static func minimalWeightCombo(for points: Int) -> (Int, Int, Int)
  requires points >= 0 && points <= 1_001
  ensures \result.0 >= 0 && \result.1 >= 0 && \result.2 >= 0
  ensures \result.0 * 3 + \result.1 * 2 + \result.2 == points
  ensures \result.1 <= 1 && \result.2 <= 1
```
- Back-translation: For points from 0 to 1001, the result is three non-negative integers (a, b, c) with 3a + 2b + c = points, b at most 1 and c at most 1. Despite the function's name, minimality is not guaranteed. The contract allows b = c = 1, for example (0,1,1) for 3 points where (1,0,0) uses fewer items, so the result is not uniquely determined.

**Removes the element at valid index from factors (within maxFactorsPerOption), returning an array of length count - 1 preserving the order of all other elements.** — `SensitivityAnalyzer.withoutIndex`
```swift
public static func withoutIndex(_ index: Int, in factors: [DecisionFactor]) -> [DecisionFactor]
  requires 0 <= index && index < factors.count
  requires factors.count <= DecisionLimits.maxFactorsPerOption
  ensures \result.count == factors.count - 1
  ensures forall(k: int, 0 <= k && k < index ==> \result[k] == factors[k])
  ensures forall(k: int, index <= k && k < \result.count ==> \result[k] == factors[k + 1])
  ensures \result == SensitivityAnalyzer.removingIndex(index, from: factors)
```
- Back-translation: The result is the input list with the element at index removed: one shorter, earlier elements unchanged, later elements shifted down by one. It also equals removingIndex(index, factors).

**Analyzes a valid Decision, returning the baseline comparison from evaluating both options and a list of SingleFactorFlips where each flip points to a valid in-bounds factor with matching ID on its side whose removal produces newWinner != baseline.winner.** — `SensitivityAnalyzer.analyze`
```swift
public static func analyze(_ decision: Decision) -> SensitivityReport
  requires decision.isValid
  ensures \result.baseline.tallyA.isValidTally && \result.baseline.tallyB.isValidTally
  ensures \result.baseline == ScoringEngine.compareTallies(ScoringEngine.tallyPrefix(decision.optionA.factors, count: decision.optionA.factors.count), ScoringEngine.tallyPrefix(decision.optionB.factors, count: decision.optionB.factors.count))
  ensures forall(k: int, 0 <= k && k < \result.singleFactorFlips.count ==> \result.singleFactorFlips[k].newWinner != \result.baseline.winner)
  ensures forall(k: int, 0 <= k && k < \result.singleFactorFlips.count ==> (\result.singleFactorFlips[k].side == .optionA ==> (0 <= \result.singleFactorFlips[k].factorIndex && \result.singleFactorFlips[k].factorIndex < decision.optionA.factors.count && \result.singleFactorFlips[k].factorId == decision.optionA.factors[\result.singleFactorFlips[k].factorIndex].id && ScoringEngine.compareTallies(ScoringEngine.tallyPrefix(SensitivityAnalyzer.removingIndex(\result.singleFactorFlips[k].factorIndex, from: decision.optionA.factors), count: decision.optionA.factors.count - 1), \result.baseline.tallyB).winner == \result.singleFactorFlips[k].newWinner)))
  ensures forall(k: int, 0 <= k && k < \result.singleFactorFlips.count ==> (\result.singleFactorFlips[k].side == .optionB ==> (0 <= \result.singleFactorFlips[k].factorIndex && \result.singleFactorFlips[k].factorIndex < decision.optionB.factors.count && \result.singleFactorFlips[k].factorId == decision.optionB.factors[\result.singleFactorFlips[k].factorIndex].id && ScoringEngine.compareTallies(\result.baseline.tallyA, ScoringEngine.tallyPrefix(SensitivityAnalyzer.removingIndex(\result.singleFactorFlips[k].factorIndex, from: decision.optionB.factors), count: decision.optionB.factors.count - 1)).winner == \result.singleFactorFlips[k].newWinner)))
```
- Back-translation: For a valid decision, the report's baseline has valid tallies and equals compareTallies of the full tallyPrefix of options A and B. Every listed single-factor flip has a winner different from the baseline's, a valid index on its side and the matching factor id, and removing that factor and recomparing against the other side's baseline tally yields the reported new winner. This is soundness only. Nothing requires all winner-changing removals to be listed, so an empty list satisfies the flip clauses. Duplicates and any other report fields are also unconstrained.

