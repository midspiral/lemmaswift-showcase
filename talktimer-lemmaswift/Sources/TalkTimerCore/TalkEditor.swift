import Foundation

/// Pure, verified part-list editing operations on `TalkPlan`.
public enum TalkEditor {
  /// Appends a new part to the end of `plan`, enforcing capacity and UUID uniqueness.
  //@ contract Appends part to the end of a valid plan with distinct part IDs, preserving validity, prior parts, and UUID uniqueness; throws invalidDuration if !part.isValid, tooManyParts when full, or duplicatePartId on ID collision.
  //@ verify
  //@ requires plan.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  //@ ensures switch \result { case .success(let next): part.isValid && plan.parts.count < TalkLimits.maxPartCount && forall(k: int, 0 <= k && k < plan.parts.count ==> plan.parts[k].id != part.id) && next.isValid && next.parts.count == plan.parts.count + 1 && next.parts[plan.parts.count] == part && forall(k: int, 0 <= k && k < plan.parts.count ==> next.parts[k] == plan.parts[k]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): (!part.isValid && e == .invalidDuration) || (part.isValid && plan.parts.count >= TalkLimits.maxPartCount && e == .tooManyParts) || (part.isValid && plan.parts.count < TalkLimits.maxPartCount && exists(k: int, 0 <= k && k < plan.parts.count && plan.parts[k].id == part.id) && e == .duplicatePartId) }
  public static func appendPart(
    _ part: TalkPart,
    to plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan {
    if !part.isValid {
      throw .invalidDuration
    }
    if plan.parts.count >= TalkLimits.maxPartCount {
      throw .tooManyParts
    }
    var i = 0
    while i < plan.parts.count {
      //@ invariant 0 <= i && i <= plan.parts.count
      //@ invariant forall(k: int, 0 <= k && k < i ==> plan.parts[k].id != part.id)
      //@ decreases plan.parts.count - i
      if plan.parts[i].id == part.id {
        throw .duplicatePartId
      }
      i += 1
    }
    var updated = plan.parts
    updated.append(part)
    return TalkPlan(
      id: plan.id,
      title: plan.title,
      parts: updated,
      targetSlotSeconds: plan.targetSlotSeconds,
      pacingMode: plan.pacingMode,
      scheduleToleranceSeconds: plan.scheduleToleranceSeconds
    )
  }

  /// Replaces the part at `index`, ensuring validity and no UUID collision with other parts.
  //@ contract Replaces the part at in-bounds index in a valid plan while preserving validity, untouched parts, and distinct part IDs; throws indexOutOfBounds, invalidDuration, or duplicatePartId on invalid input.
  //@ verify
  //@ requires plan.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  //@ ensures switch \result { case .success(let next): 0 <= index && index < plan.parts.count && part.isValid && next.isValid && next.parts.count == plan.parts.count && next.parts[index] == part && forall(k: int, 0 <= k && k < plan.parts.count && k != index ==> next.parts[k] == plan.parts[k]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): ((index < 0 || index >= plan.parts.count) && e == .indexOutOfBounds) || (0 <= index && index < plan.parts.count && !part.isValid && e == .invalidDuration) || (0 <= index && index < plan.parts.count && part.isValid && exists(k: int, 0 <= k && k < plan.parts.count && k != index && plan.parts[k].id == part.id) && e == .duplicatePartId) }
  public static func updatePart(
    at index: Int,
    with part: TalkPart,
    in plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan {
    if index < 0 || index >= plan.parts.count {
      throw .indexOutOfBounds
    }
    if !part.isValid {
      throw .invalidDuration
    }
    var i = 0
    while i < plan.parts.count {
      //@ invariant 0 <= i && i <= plan.parts.count
      //@ invariant forall(k: int, 0 <= k && k < i && k != index ==> plan.parts[k].id != part.id)
      //@ decreases plan.parts.count - i
      if i != index && plan.parts[i].id == part.id {
        throw .duplicatePartId
      }
      i += 1
    }
    var updated = plan.parts
    updated[index] = part
    return TalkPlan(
      id: plan.id,
      title: plan.title,
      parts: updated,
      targetSlotSeconds: plan.targetSlotSeconds,
      pacingMode: plan.pacingMode,
      scheduleToleranceSeconds: plan.scheduleToleranceSeconds
    )
  }

  /// Removes the part at `index`, refusing to leave the talk with zero parts.
  //@ contract Removes the part at in-bounds index from a valid plan, preserving validity, remaining parts' relative order, and distinct part IDs; throws indexOutOfBounds when index is out of range or emptyPartList when the plan has only one part.
  //@ verify
  //@ requires plan.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  //@ ensures switch \result { case .success(let next): 0 <= index && index < plan.parts.count && plan.parts.count > 1 && next.isValid && next.parts.count == plan.parts.count - 1 && forall(k: int, 0 <= k && k < index ==> next.parts[k] == plan.parts[k]) && forall(k: int, index <= k && k < next.parts.count ==> next.parts[k] == plan.parts[k + 1]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): ((index < 0 || index >= plan.parts.count) && e == .indexOutOfBounds) || (0 <= index && index < plan.parts.count && plan.parts.count <= 1 && e == .emptyPartList) }
  public static func removePart(
    at index: Int,
    from plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan {
    if index < 0 || index >= plan.parts.count {
      throw .indexOutOfBounds
    }
    if plan.parts.count <= 1 {
      throw .emptyPartList
    }
    var updated = plan.parts
    let _ = updated.remove(at: index)
    return TalkPlan(
      id: plan.id,
      title: plan.title,
      parts: updated,
      targetSlotSeconds: plan.targetSlotSeconds,
      pacingMode: plan.pacingMode,
      scheduleToleranceSeconds: plan.scheduleToleranceSeconds
    )
  }

  /// Swaps two adjacent elements `index` and `index + 1`, preserving length,
  /// element validity, multiset permutation, and pairwise distinct UUIDs.
  //@ contract Swaps parts[index] and parts[index + 1] while leaving all other indices unchanged, returning a same-length valid multiset permutation with pairwise distinct IDs.
  //@ verify
  //@ requires parts.count <= TalkLimits.maxPartCount
  //@ requires 0 <= index && index + 1 < parts.count
  //@ requires parts.allSatisfy { $0.isValid }
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < parts.count ==> parts[i].id != parts[j].id))
  //@ ensures \result.count == parts.count
  //@ ensures \result[index] == parts[index + 1]
  //@ ensures \result[index + 1] == parts[index]
  //@ ensures forall(k: int, 0 <= k && k < parts.count && k != index && k != index + 1 ==> \result[k] == parts[k])
  //@ ensures perm(\result, parts)
  //@ ensures \result.allSatisfy { $0.isValid }
  //@ ensures forall(i: int, forall(j: int, 0 <= i && i < j && j < \result.count ==> \result[i].id != \result[j].id))
  public static func swapAdjacent(_ parts: [TalkPart], at index: Int) -> [TalkPart] {
    var updated = parts
    let first = updated[index]
    let second = updated[index + 1]
    updated[index] = second
    updated[index + 1] = first
    return updated
  }

  /// Moves the part at `sourceIndex` to `destinationIndex` via adjacent swaps.
  /// Proves the result is an exact multiset permutation (`perm`) of the original parts,
  /// preserves distinct UUIDs, and (via `TalkTimerProofs.dfy`) conserves total duration.
  //@ contract Moves the part from sourceIndex to destinationIndex in a valid plan, returning a valid plan whose parts are a multiset permutation with the moved part at destinationIndex and distinct IDs; throws indexOutOfBounds if and only if either index is out of range.
  //@ verify
  //@ requires plan.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  //@ ensures switch \result { case .success(let next): 0 <= sourceIndex && sourceIndex < plan.parts.count && 0 <= destinationIndex && destinationIndex < plan.parts.count && next.isValid && next.parts.count == plan.parts.count && next.parts[destinationIndex] == plan.parts[sourceIndex] && perm(next.parts, plan.parts) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): (sourceIndex < 0 || sourceIndex >= plan.parts.count || destinationIndex < 0 || destinationIndex >= plan.parts.count) && e == .indexOutOfBounds }
  public static func movePart(
    from sourceIndex: Int,
    to destinationIndex: Int,
    in plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan {
    if sourceIndex < 0 || sourceIndex >= plan.parts.count
      || destinationIndex < 0 || destinationIndex >= plan.parts.count
    {
      throw .indexOutOfBounds
    }
    if sourceIndex == destinationIndex {
      return plan
    }
    var updated = plan.parts
    var pos = sourceIndex
    if sourceIndex < destinationIndex {
      while pos < destinationIndex {
        //@ invariant sourceIndex <= pos && pos <= destinationIndex
        //@ invariant updated.count == plan.parts.count
        //@ invariant updated[pos] == plan.parts[sourceIndex]
        //@ invariant perm(updated, plan.parts)
        //@ invariant updated.allSatisfy { $0.isValid }
        //@ invariant forall(i: int, forall(j: int, 0 <= i && i < j && j < updated.count ==> updated[i].id != updated[j].id))
        //@ decreases destinationIndex - pos
        updated = TalkEditor.swapAdjacent(updated, at: pos)
        pos += 1
      }
    } else {
      while pos > destinationIndex {
        //@ invariant destinationIndex <= pos && pos <= sourceIndex
        //@ invariant updated.count == plan.parts.count
        //@ invariant updated[pos] == plan.parts[sourceIndex]
        //@ invariant perm(updated, plan.parts)
        //@ invariant updated.allSatisfy { $0.isValid }
        //@ invariant forall(i: int, forall(j: int, 0 <= i && i < j && j < updated.count ==> updated[i].id != updated[j].id))
        //@ decreases pos - destinationIndex
        updated = TalkEditor.swapAdjacent(updated, at: pos - 1)
        pos -= 1
      }
    }
    return TalkPlan(
      id: plan.id,
      title: plan.title,
      parts: updated,
      targetSlotSeconds: plan.targetSlotSeconds,
      pacingMode: plan.pacingMode,
      scheduleToleranceSeconds: plan.scheduleToleranceSeconds
    )
  }

  /// Updates the talk's planned durations from completed rehearsal records,
  /// clamping durations and warning thresholds to guarantee a valid `TalkPlan`.
  //@ contract Updates each part's plannedSeconds (clamped from records[k].actualSeconds into minPartDurationSeconds...maxPartDurationSeconds) and clamped warning thresholds while preserving part count, order of part IDs, and distinct IDs; throws invalidActualsCount if and only if records.count != plan.parts.count.
  //@ verify
  //@ requires plan.isValid
  //@ requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  //@ ensures switch \result { case .success(let next): records.count == plan.parts.count && next.isValid && next.parts.count == plan.parts.count && forall(k: int, 0 <= k && k < plan.parts.count ==> next.parts[k].id == plan.parts[k].id && next.parts[k].plannedSeconds == (records[k].actualSeconds < TalkLimits.minPartDurationSeconds ? TalkLimits.minPartDurationSeconds : (records[k].actualSeconds > TalkLimits.maxPartDurationSeconds ? TalkLimits.maxPartDurationSeconds : records[k].actualSeconds)) && next.parts[k].minExpectedSeconds == TalkPart.clampedThresholds(plannedSeconds: next.parts[k].plannedSeconds, minExpectedSeconds: plan.parts[k].minExpectedSeconds, warnBeforeSeconds: plan.parts[k].warnBeforeSeconds).0 && next.parts[k].warnBeforeSeconds == TalkPart.clampedThresholds(plannedSeconds: next.parts[k].plannedSeconds, minExpectedSeconds: plan.parts[k].minExpectedSeconds, warnBeforeSeconds: plan.parts[k].warnBeforeSeconds).1) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): records.count != plan.parts.count && e == .invalidActualsCount }
  public static func syncTargetsToActuals(
    records: [CompletedPartRecord],
    in plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan {
    if records.count != plan.parts.count {
      throw .invalidActualsCount
    }
    var updated: [TalkPart] = []
    var i = 0
    while i < plan.parts.count {
      //@ invariant 0 <= i && i <= plan.parts.count
      //@ invariant updated.count == i
      //@ invariant forall(k: int, 0 <= k && k < i ==> updated[k].isValid && updated[k].id == plan.parts[k].id && updated[k].plannedSeconds == (records[k].actualSeconds < TalkLimits.minPartDurationSeconds ? TalkLimits.minPartDurationSeconds : (records[k].actualSeconds > TalkLimits.maxPartDurationSeconds ? TalkLimits.maxPartDurationSeconds : records[k].actualSeconds)) && updated[k].minExpectedSeconds == TalkPart.clampedThresholds(plannedSeconds: updated[k].plannedSeconds, minExpectedSeconds: plan.parts[k].minExpectedSeconds, warnBeforeSeconds: plan.parts[k].warnBeforeSeconds).0 && updated[k].warnBeforeSeconds == TalkPart.clampedThresholds(plannedSeconds: updated[k].plannedSeconds, minExpectedSeconds: plan.parts[k].minExpectedSeconds, warnBeforeSeconds: plan.parts[k].warnBeforeSeconds).1)
      //@ decreases plan.parts.count - i
      let part = plan.parts[i]
      let recorded = records[i].actualSeconds
      let clampedDuration: Int
      if recorded < TalkLimits.minPartDurationSeconds {
        clampedDuration = TalkLimits.minPartDurationSeconds
      } else if recorded > TalkLimits.maxPartDurationSeconds {
        clampedDuration = TalkLimits.maxPartDurationSeconds
      } else {
        clampedDuration = recorded
      }
      let thresholds = TalkPart.clampedThresholds(
        plannedSeconds: clampedDuration,
        minExpectedSeconds: part.minExpectedSeconds,
        warnBeforeSeconds: part.warnBeforeSeconds
      )
      updated.append(
        TalkPart(
          id: part.id,
          title: part.title,
          notes: part.notes,
          plannedSeconds: clampedDuration,
          minExpectedSeconds: thresholds.0,
          warnBeforeSeconds: thresholds.1,
          accent: part.accent
        )
      )
      i += 1
    }
    return TalkPlan(
      id: plan.id,
      title: plan.title,
      parts: updated,
      targetSlotSeconds: plan.targetSlotSeconds,
      pacingMode: plan.pacingMode,
      scheduleToleranceSeconds: plan.scheduleToleranceSeconds
    )
  }
}
