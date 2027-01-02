import Foundation

/// Pure, formally verified editing operations on a `Decision`'s mixed pro/con lists.
public enum DecisionEditor {
  /// Replaces the factor list on the chosen side without touching the opposite side.
  //@ contract Replaces the factor list on side (within capacity) on a valid decision, returning a valid decision with the same id, updated factors on side, and the opposite side unchanged.
  //@ verify
  //@ pure
  //@ requires decision.isValid
  //@ requires factors.count <= DecisionLimits.maxFactorsPerOption
  //@ ensures \result.isValid
  //@ ensures \result.id == decision.id
  //@ ensures \result.option(for: side).factors == factors
  //@ ensures \result.option(for: side.opposite) == decision.option(for: side.opposite)
  public static func replacingFactors(
    _ factors: [DecisionFactor],
    on side: OptionSide,
    in decision: Decision
  ) -> Decision {
    switch side {
    case .optionA:
      let updatedA = DecisionOption(
        name: decision.optionA.name,
        subtitle: decision.optionA.subtitle,
        factors: factors
      )
      return Decision(
        id: decision.id,
        title: decision.title,
        question: decision.question,
        optionA: updatedA,
        optionB: decision.optionB
      )
    case .optionB:
      let updatedB = DecisionOption(
        name: decision.optionB.name,
        subtitle: decision.optionB.subtitle,
        factors: factors
      )
      return Decision(
        id: decision.id,
        title: decision.title,
        question: decision.question,
        optionA: decision.optionA,
        optionB: updatedB
      )
    }
  }

  /// Appends a new factor to `side`, enforcing capacity and UUID uniqueness on that side.
  //@ contract Appends factor to side of a valid decision with distinct factor IDs, preserving validity, prior factors, UUID uniqueness, and the opposite side; throws tooManyFactors when full or duplicateFactorId on ID collision.
  //@ verify
  //@ requires decision.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  //@ ensures switch \result { case .success(let next): decision.option(for: side).factors.count < DecisionLimits.maxFactorsPerOption && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count ==> decision.option(for: side).factors[k].id != factor.id) && next.isValid && next.option(for: side.opposite) == decision.option(for: side.opposite) && next.option(for: side).factors.count == decision.option(for: side).factors.count + 1 && next.option(for: side).factors[decision.option(for: side).factors.count] == factor && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.option(for: side).factors.count ==> next.option(for: side).factors[i].id != next.option(for: side).factors[j].id)); case .failure(let err): (decision.option(for: side).factors.count >= DecisionLimits.maxFactorsPerOption && err == .tooManyFactors) || (decision.option(for: side).factors.count < DecisionLimits.maxFactorsPerOption && exists(k: int, 0 <= k && k < decision.option(for: side).factors.count && decision.option(for: side).factors[k].id == factor.id) && err == .duplicateFactorId) }
  public static func appendFactor(
    _ factor: DecisionFactor,
    to side: OptionSide,
    in decision: Decision
  ) throws(DecisionError) -> Decision {
    let existing = decision.option(for: side).factors
    if existing.count >= DecisionLimits.maxFactorsPerOption {
      throw .tooManyFactors
    }
    var i = 0
    while i < existing.count {
      //@ invariant 0 <= i && i <= existing.count
      //@ invariant forall(k: int, 0 <= k && k < i ==> existing[k].id != factor.id)
      //@ decreases existing.count - i
      if existing[i].id == factor.id {
        throw .duplicateFactorId
      }
      i += 1
    }
    var updated = existing
    updated.append(factor)
    return replacingFactors(updated, on: side, in: decision)
  }

  /// Replaces the factor at `index` on `side`, preserving UUID uniqueness and untouched items.
  //@ contract Replaces the factor at in-bounds index on side of a valid decision while preserving validity, UUID uniqueness, untouched items, and the opposite side; throws indexOutOfBounds or duplicateFactorId on invalid input.
  //@ verify
  //@ requires decision.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  //@ ensures switch \result { case .success(let next): 0 <= index && index < decision.option(for: side).factors.count && next.isValid && next.option(for: side.opposite) == decision.option(for: side.opposite) && next.option(for: side).factors.count == decision.option(for: side).factors.count && next.option(for: side).factors[index] == factor && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count && k != index ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.option(for: side).factors.count ==> next.option(for: side).factors[i].id != next.option(for: side).factors[j].id)); case .failure(let err): ((index < 0 || index >= decision.option(for: side).factors.count) && err == .indexOutOfBounds) || (0 <= index && index < decision.option(for: side).factors.count && exists(k: int, 0 <= k && k < decision.option(for: side).factors.count && k != index && decision.option(for: side).factors[k].id == factor.id) && err == .duplicateFactorId) }
  public static func updateFactor(
    at index: Int,
    on side: OptionSide,
    with factor: DecisionFactor,
    in decision: Decision
  ) throws(DecisionError) -> Decision {
    let existing = decision.option(for: side).factors
    if index < 0 || index >= existing.count {
      throw .indexOutOfBounds
    }
    var i = 0
    while i < existing.count {
      //@ invariant 0 <= i && i <= existing.count
      //@ invariant forall(k: int, 0 <= k && k < i && k != index ==> existing[k].id != factor.id)
      //@ decreases existing.count - i
      if i != index && existing[i].id == factor.id {
        throw .duplicateFactorId
      }
      i += 1
    }
    var updated = existing
    updated[index] = factor
    return replacingFactors(updated, on: side, in: decision)
  }

  /// Updates the importance tier of the factor at `index` on `side`, aligning
  /// `dealBreaker` to `.con` and `must` to `.pro`.
  //@ contract Updates the importance tier of the factor at in-bounds index on side via withImportance into canonical form while leaving all other factors and the opposite side unchanged; throws indexOutOfBounds if index is out of range.
  //@ verify
  //@ requires decision.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  //@ ensures switch \result { case .success(let next): 0 <= index && index < decision.option(for: side).factors.count && next.isValid && next.option(for: side).factors.count == decision.option(for: side).factors.count && next.option(for: side).factors[index] == decision.option(for: side).factors[index].withImportance(importance) && next.option(for: side).factors[index].importance == importance && next.option(for: side).factors[index].isCanonical && next.option(for: side).factors[index].id == decision.option(for: side).factors[index].id && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count && k != index ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && next.option(for: side.opposite) == decision.option(for: side.opposite); case .failure(let err): (index < 0 || index >= decision.option(for: side).factors.count) && err == .indexOutOfBounds }
  public static func setImportance(
    at index: Int,
    on side: OptionSide,
    to importance: Importance,
    in decision: Decision
  ) throws(DecisionError) -> Decision {
    let existing = decision.option(for: side).factors
    if index < 0 || index >= existing.count {
      throw .indexOutOfBounds
    }
    let updatedFactor = existing[index].withImportance(importance)
    var updated = existing
    updated[index] = updatedFactor
    return replacingFactors(updated, on: side, in: decision)
  }

  /// Toggles a factor between `.pro` and `.con` (mapping `.dealBreaker` <-> `.must`).
  //@ contract Flips the kind of the factor at in-bounds index on side via toggledKind into canonical form while leaving all other factors and the opposite side unchanged; throws indexOutOfBounds if index is out of range.
  //@ verify
  //@ requires decision.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  //@ ensures switch \result { case .success(let next): 0 <= index && index < decision.option(for: side).factors.count && next.isValid && next.option(for: side).factors.count == decision.option(for: side).factors.count && next.option(for: side).factors[index] == decision.option(for: side).factors[index].toggledKind() && next.option(for: side).factors[index].kind != decision.option(for: side).factors[index].kind && next.option(for: side).factors[index].isCanonical && next.option(for: side).factors[index].id == decision.option(for: side).factors[index].id && forall(k: int, 0 <= k && k < decision.option(for: side).factors.count && k != index ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && next.option(for: side.opposite) == decision.option(for: side.opposite); case .failure(let err): (index < 0 || index >= decision.option(for: side).factors.count) && err == .indexOutOfBounds }
  public static func toggleKind(
    at index: Int,
    on side: OptionSide,
    in decision: Decision
  ) throws(DecisionError) -> Decision {
    let existing = decision.option(for: side).factors
    if index < 0 || index >= existing.count {
      throw .indexOutOfBounds
    }
    let updatedFactor = existing[index].toggledKind()
    var updated = existing
    updated[index] = updatedFactor
    return replacingFactors(updated, on: side, in: decision)
  }

  /// Removes the factor at `index` from `side`, preserving the relative order of all remaining factors.
  //@ contract Removes the factor at in-bounds index from side, preserving validity, UUID uniqueness, the relative order of remaining factors, and the opposite side; throws indexOutOfBounds if index is out of range.
  //@ verify
  //@ requires decision.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  //@ ensures switch \result { case .success(let next): 0 <= index && index < decision.option(for: side).factors.count && next.isValid && next.option(for: side.opposite) == decision.option(for: side.opposite) && next.option(for: side).factors.count == decision.option(for: side).factors.count - 1 && forall(k: int, 0 <= k && k < index ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k]) && forall(k: int, index <= k && k < next.option(for: side).factors.count ==> next.option(for: side).factors[k] == decision.option(for: side).factors[k + 1]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.option(for: side).factors.count ==> next.option(for: side).factors[i].id != next.option(for: side).factors[j].id)); case .failure(let err): (index < 0 || index >= decision.option(for: side).factors.count) && err == .indexOutOfBounds }
  public static func removeFactor(
    at index: Int,
    from side: OptionSide,
    in decision: Decision
  ) throws(DecisionError) -> Decision {
    let existing = decision.option(for: side).factors
    if index < 0 || index >= existing.count {
      throw .indexOutOfBounds
    }
    var updated: [DecisionFactor] = []
    var i = 0
    while i < existing.count {
      //@ invariant 0 <= i && i <= existing.count
      //@ invariant i <= index ==> updated.count == i
      //@ invariant i > index ==> updated.count == i - 1
      //@ invariant forall(k: int, 0 <= k && k < updated.count && k < index ==> updated[k] == existing[k])
      //@ invariant forall(k: int, index <= k && k < updated.count ==> updated[k] == existing[k + 1])
      //@ decreases existing.count - i
      if i != index {
        updated.append(existing[i])
      }
      i += 1
    }
    return replacingFactors(updated, on: side, in: decision)
  }

  /// Swaps two adjacent factors at `index` and `index + 1`, proving multiset permutation.
  //@ contract Swaps factors[index] and factors[index + 1] while leaving all other indices unchanged, producing a same-length multiset permutation with pairwise distinct IDs.
  //@ verify
  //@ requires 0 <= index && index + 1 < factors.count
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < factors.count ==> factors[i].id != factors[j].id))
  //@ ensures \result.count == factors.count
  //@ ensures \result[index] == factors[index + 1] && \result[index + 1] == factors[index]
  //@ ensures forall(k: int, 0 <= k && k < factors.count && k != index && k != index + 1 ==> \result[k] == factors[k])
  //@ ensures perm(\result, factors)
  //@ ensures forall(i: int, forall(j: int, 0 <= i && i < j && j < \result.count ==> \result[i].id != \result[j].id))
  public static func swapAdjacent(_ factors: [DecisionFactor], at index: Int) -> [DecisionFactor] {
    var updated = factors
    let first = updated[index]
    let second = updated[index + 1]
    updated[index] = second
    updated[index + 1] = first
    return updated
  }

  /// Reorders a factor from `sourceIndex` to `destinationIndex` on `side` via adjacent swaps.
  /// Proves the result is an exact multiset permutation (`perm`), which guarantees in
  /// `DecisionProofs.dfy` that reordering never changes scores, counts, or the verdict.
  //@ contract Moves the factor from sourceIndex to destinationIndex on side, returning a valid decision whose side factors are a multiset permutation with the moved item at destinationIndex, distinct IDs, and opposite side unchanged; throws indexOutOfBounds if either index is out of range.
  //@ verify
  //@ requires decision.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < decision.option(for: side).factors.count ==> decision.option(for: side).factors[i].id != decision.option(for: side).factors[j].id))
  //@ ensures switch \result { case .success(let next): 0 <= sourceIndex && sourceIndex < decision.option(for: side).factors.count && 0 <= destinationIndex && destinationIndex < decision.option(for: side).factors.count && next.isValid && next.option(for: side.opposite) == decision.option(for: side.opposite) && next.option(for: side).factors.count == decision.option(for: side).factors.count && next.option(for: side).factors[destinationIndex] == decision.option(for: side).factors[sourceIndex] && perm(next.option(for: side).factors, decision.option(for: side).factors) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.option(for: side).factors.count ==> next.option(for: side).factors[i].id != next.option(for: side).factors[j].id)); case .failure(let err): (sourceIndex < 0 || sourceIndex >= decision.option(for: side).factors.count || destinationIndex < 0 || destinationIndex >= decision.option(for: side).factors.count) && err == .indexOutOfBounds }
  public static func moveFactor(
    from sourceIndex: Int,
    to destinationIndex: Int,
    on side: OptionSide,
    in decision: Decision
  ) throws(DecisionError) -> Decision {
    let existing = decision.option(for: side).factors
    if sourceIndex < 0 || sourceIndex >= existing.count
      || destinationIndex < 0 || destinationIndex >= existing.count
    {
      throw .indexOutOfBounds
    }
    if sourceIndex == destinationIndex {
      return decision
    }
    var updated = existing
    var pos = sourceIndex
    if sourceIndex < destinationIndex {
      while pos < destinationIndex {
        //@ invariant sourceIndex <= pos && pos <= destinationIndex
        //@ invariant updated.count == existing.count
        //@ invariant updated[pos] == existing[sourceIndex]
        //@ invariant perm(updated, existing)
        //@ invariant forall(i: int, forall(j: int, 0 <= i && i < j && j < updated.count ==> updated[i].id != updated[j].id))
        //@ decreases destinationIndex - pos
        updated = DecisionEditor.swapAdjacent(updated, at: pos)
        pos += 1
      }
    } else {
      while pos > destinationIndex {
        //@ invariant destinationIndex <= pos && pos <= sourceIndex
        //@ invariant updated.count == existing.count
        //@ invariant updated[pos] == existing[sourceIndex]
        //@ invariant perm(updated, existing)
        //@ invariant forall(i: int, forall(j: int, 0 <= i && i < j && j < updated.count ==> updated[i].id != updated[j].id))
        //@ decreases pos - destinationIndex
        updated = DecisionEditor.swapAdjacent(updated, at: pos - 1)
        pos -= 1
      }
    }
    return replacingFactors(updated, on: side, in: decision)
  }

  /// Swaps Option A and Option B in a decision (verified involution).
  //@ contract Swaps optionA and optionB on a valid decision while preserving validity and id.
  //@ verify
  //@ pure
  //@ requires decision.isValid
  //@ ensures \result.isValid
  //@ ensures \result.id == decision.id
  //@ ensures \result.optionA == decision.optionB
  //@ ensures \result.optionB == decision.optionA
  public static func swapOptions(in decision: Decision) -> Decision {
    Decision(
      id: decision.id,
      title: decision.title,
      question: decision.question,
      optionA: decision.optionB,
      optionB: decision.optionA
    )
  }
}
