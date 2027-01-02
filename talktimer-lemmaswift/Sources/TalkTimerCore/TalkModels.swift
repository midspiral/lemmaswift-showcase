import Foundation

/// Domain bounds for TalkTimerCore.
/// Keeping every duration, part count, and elapsed time within these explicit
/// bounds allows LemmaSwift (`swiftChecked`) to prove 64-bit `Int` overflow
/// freedom across all arithmetic without runtime traps.
public enum TalkLimits {
  public static let minPartDurationSeconds: Int = 1
  public static let maxPartDurationSeconds: Int = 14_400   // 4 hours per part
  public static let maxPartCount: Int = 100                // max planned talk: 400 hours
  public static let maxElapsedSeconds: Int = 86_400        // 24 hours max playback session
  public static let maxBonusSeconds: Int = 3_600           // up to 1 hour of live +30s extensions
  public static let maxToleranceSeconds: Int = 3_600       // up to 1 hour schedule drift tolerance
}

/// Visual color accent assigned to a talk part on the segmented timeline.
public enum PartAccent: String, Codable, Equatable, Hashable, CaseIterable, Sendable {
  case indigo
  case teal
  case amber
  case coral
  case mint
  case plum
}

/// Strategy for handling time banked or overspent in earlier parts of a talk.
public enum PacingMode: String, Codable, Equatable, Hashable, CaseIterable, Sendable {
  /// Each part keeps its planned target; overall schedule drift is shown as a pace badge.
  case fixed
  /// Banked time or debt from finished parts is distributed across remaining parts.
  case rollover
}

/// Typed domain errors thrown by verified TalkTimerCore constructors and editors.
public enum TalkTimerError: Error, Equatable, Hashable, Sendable {
  case invalidDuration
  case invalidThresholds
  case emptyPartList
  case tooManyParts
  case duplicatePartId
  case indexOutOfBounds
  case invalidTargetSlot
  case invalidTolerance
  case invalidActualsCount
}

/// One ordered segment of a talk (e.g., "Hook — 1:30", "Live Demo — 6:00").
public struct TalkPart: Codable, Equatable, Hashable, Identifiable, Sendable {
  public let id: UUID
  public let title: String
  public let notes: String
  public let plannedSeconds: Int
  public let minExpectedSeconds: Int
  public let warnBeforeSeconds: Int
  public let accent: PartAccent

  public init(
    id: UUID,
    title: String,
    notes: String,
    plannedSeconds: Int,
    minExpectedSeconds: Int,
    warnBeforeSeconds: Int,
    accent: PartAccent
  ) {
    self.id = id
    self.title = title
    self.notes = notes
    self.plannedSeconds = plannedSeconds
    self.minExpectedSeconds = minExpectedSeconds
    self.warnBeforeSeconds = warnBeforeSeconds
    self.accent = accent
  }

  /// Structural validity invariant: positive bounded duration and non-overlapping
  /// under-time (`minExpectedSeconds`) and wrap-up (`warnBeforeSeconds`) zones.
  //@ verify
  //@ pure
  public var isValid: Bool {
    plannedSeconds >= TalkLimits.minPartDurationSeconds
      && plannedSeconds <= TalkLimits.maxPartDurationSeconds
      && minExpectedSeconds >= 0
      && warnBeforeSeconds >= 0
      && minExpectedSeconds <= plannedSeconds
      && warnBeforeSeconds <= plannedSeconds - minExpectedSeconds
  }

  /// Default minimum expected time (75% of planned duration when >= 20s, else 0).
  //@ contract For a valid plannedSeconds in minPartDurationSeconds...maxPartDurationSeconds, returns (plannedSeconds * 3) / 4 when plannedSeconds >= 20 and 0 otherwise, bounded in 0...plannedSeconds.
  //@ verify
  //@ pure
  //@ requires plannedSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires plannedSeconds <= TalkLimits.maxPartDurationSeconds
  //@ ensures \result >= 0 && \result <= plannedSeconds
  //@ ensures plannedSeconds >= 20 ==> \result == (plannedSeconds * 3) / 4
  //@ ensures plannedSeconds < 20 ==> \result == 0
  public static func defaultMinExpected(for plannedSeconds: Int) -> Int {
    if plannedSeconds >= 20 {
      return (plannedSeconds * 3) / 4
    }
    return 0
  }

  /// Default wrap-up warning window (up to 30s, capped at 25% of planned duration).
  //@ contract For a valid plannedSeconds, returns min(plannedSeconds / 4, 30), bounded in 0...min(30, plannedSeconds).
  //@ verify
  //@ pure
  //@ requires plannedSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires plannedSeconds <= TalkLimits.maxPartDurationSeconds
  //@ ensures \result >= 0 && \result <= plannedSeconds
  //@ ensures \result <= 30
  //@ ensures \result == (plannedSeconds / 4 < 30 ? plannedSeconds / 4 : 30)
  public static func defaultWarnBefore(for plannedSeconds: Int) -> Int {
    let quarter = plannedSeconds / 4
    return quarter < 30 ? quarter : 30
  }

  /// Clamps user-edited thresholds so they always satisfy
  /// `0 <= minExpected`, `0 <= warnBefore`, and `minExpected + warnBefore <= plannedSeconds`.
  //@ contract Clamps warnBeforeSeconds into 0...plannedSeconds and then clamps minExpectedSeconds into 0...(plannedSeconds - clampedWarn), returning (clampedMin, clampedWarn) with both non-negative and summing to at most plannedSeconds.
  //@ verify
  //@ pure
  //@ requires plannedSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires plannedSeconds <= TalkLimits.maxPartDurationSeconds
  //@ ensures \result.0 >= 0 && \result.1 >= 0
  //@ ensures \result.0 + \result.1 <= plannedSeconds
  //@ ensures \result.1 == (warnBeforeSeconds < 0 ? 0 : (warnBeforeSeconds > plannedSeconds ? plannedSeconds : warnBeforeSeconds))
  //@ ensures \result.0 == (minExpectedSeconds < 0 ? 0 : (minExpectedSeconds > plannedSeconds - \result.1 ? plannedSeconds - \result.1 : minExpectedSeconds))
  public static func clampedThresholds(
    plannedSeconds: Int,
    minExpectedSeconds: Int,
    warnBeforeSeconds: Int
  ) -> (Int, Int) {
    let clampedWarn: Int
    if warnBeforeSeconds < 0 {
      clampedWarn = 0
    } else if warnBeforeSeconds > plannedSeconds {
      clampedWarn = plannedSeconds
    } else {
      clampedWarn = warnBeforeSeconds
    }
    let maxMin = plannedSeconds - clampedWarn
    let clampedMin: Int
    if minExpectedSeconds < 0 {
      clampedMin = 0
    } else if minExpectedSeconds > maxMin {
      clampedMin = maxMin
    } else {
      clampedMin = minExpectedSeconds
    }
    return (clampedMin, clampedWarn)
  }

  /// Validated smart constructor for a `TalkPart` with explicit warning thresholds.
  //@ contract Constructs a valid TalkPart preserving all provided fields when plannedSeconds and thresholds are in valid range; throws invalidDuration when plannedSeconds is out of range, or invalidThresholds when thresholds are negative or sum past plannedSeconds.
  //@ verify
  //@ ensures switch \result { case .success(let p): p.isValid && p.id == id && p.title == title && p.notes == notes && p.plannedSeconds == plannedSeconds && p.minExpectedSeconds == minExpectedSeconds && p.warnBeforeSeconds == warnBeforeSeconds && p.accent == accent; case .failure(let e): ((plannedSeconds < TalkLimits.minPartDurationSeconds || plannedSeconds > TalkLimits.maxPartDurationSeconds) && e == .invalidDuration) || (plannedSeconds >= TalkLimits.minPartDurationSeconds && plannedSeconds <= TalkLimits.maxPartDurationSeconds && (minExpectedSeconds < 0 || warnBeforeSeconds < 0 || minExpectedSeconds > plannedSeconds || warnBeforeSeconds > plannedSeconds - minExpectedSeconds) && e == .invalidThresholds) }
  public static func make(
    id: UUID,
    title: String,
    notes: String,
    plannedSeconds: Int,
    minExpectedSeconds: Int,
    warnBeforeSeconds: Int,
    accent: PartAccent
  ) throws(TalkTimerError) -> TalkPart {
    if plannedSeconds < TalkLimits.minPartDurationSeconds
      || plannedSeconds > TalkLimits.maxPartDurationSeconds
    {
      throw .invalidDuration
    }
    if minExpectedSeconds < 0 || warnBeforeSeconds < 0 {
      throw .invalidThresholds
    }
    if minExpectedSeconds > plannedSeconds || warnBeforeSeconds > plannedSeconds - minExpectedSeconds {
      throw .invalidThresholds
    }
    return TalkPart(
      id: id,
      title: title,
      notes: notes,
      plannedSeconds: plannedSeconds,
      minExpectedSeconds: minExpectedSeconds,
      warnBeforeSeconds: warnBeforeSeconds,
      accent: accent
    )
  }

  /// Validated smart constructor using smart default under-time and wrap-up thresholds.
  //@ contract Constructs a valid TalkPart preserving id, title, notes, plannedSeconds, and accent with defaultMinExpected and defaultWarnBefore thresholds when plannedSeconds is in range, or throws invalidDuration otherwise.
  //@ verify
  //@ ensures switch \result { case .success(let p): p.isValid && p.id == id && p.title == title && p.notes == notes && p.plannedSeconds == plannedSeconds && p.minExpectedSeconds == TalkPart.defaultMinExpected(for: plannedSeconds) && p.warnBeforeSeconds == TalkPart.defaultWarnBefore(for: plannedSeconds) && p.accent == accent; case .failure(let e): (plannedSeconds < TalkLimits.minPartDurationSeconds || plannedSeconds > TalkLimits.maxPartDurationSeconds) && e == .invalidDuration }
  public static func makeWithDefaults(
    id: UUID,
    title: String,
    notes: String,
    plannedSeconds: Int,
    accent: PartAccent
  ) throws(TalkTimerError) -> TalkPart {
    if plannedSeconds < TalkLimits.minPartDurationSeconds
      || plannedSeconds > TalkLimits.maxPartDurationSeconds
    {
      throw .invalidDuration
    }
    let minExpected = TalkPart.defaultMinExpected(for: plannedSeconds)
    let warnBefore = TalkPart.defaultWarnBefore(for: plannedSeconds)
    return TalkPart(
      id: id,
      title: title,
      notes: notes,
      plannedSeconds: plannedSeconds,
      minExpectedSeconds: minExpected,
      warnBeforeSeconds: warnBefore,
      accent: accent
    )
  }
}

/// A complete talk outline consisting of 1...100 ordered parts and pacing settings.
public struct TalkPlan: Codable, Equatable, Hashable, Identifiable, Sendable {
  public let id: UUID
  public let title: String
  public let parts: [TalkPart]
  public let targetSlotSeconds: Int?
  public let pacingMode: PacingMode
  public let scheduleToleranceSeconds: Int

  public init(
    id: UUID,
    title: String,
    parts: [TalkPart],
    targetSlotSeconds: Int?,
    pacingMode: PacingMode,
    scheduleToleranceSeconds: Int
  ) {
    self.id = id
    self.title = title
    self.parts = parts
    self.targetSlotSeconds = targetSlotSeconds
    self.pacingMode = pacingMode
    self.scheduleToleranceSeconds = scheduleToleranceSeconds
  }

  /// Checks whether all part UUIDs in `parts` are pairwise distinct.
  //@ contract Returns true if and only if all part IDs in parts (count <= maxPartCount) are pairwise distinct.
  //@ verify
  //@ requires parts.count <= TalkLimits.maxPartCount
  //@ ensures \result <==> forall(i: int, forall(j: int, 0 <= i && i < j && j < parts.count ==> parts[i].id != parts[j].id))
  public static func hasDistinctPartIds(_ parts: [TalkPart]) -> Bool {
    var i = 0
    while i < parts.count {
      //@ invariant 0 <= i && i <= parts.count
      //@ invariant forall(a: int, forall(b: int, 0 <= a && a < i && a < b && b < parts.count ==> parts[a].id != parts[b].id))
      //@ decreases parts.count - i
      var j = i + 1
      while j < parts.count {
        //@ invariant i + 1 <= j && j <= parts.count
        //@ invariant forall(b: int, i + 1 <= b && b < j ==> parts[i].id != parts[b].id)
        //@ decreases parts.count - j
        if parts[i].id == parts[j].id {
          return false
        }
        j += 1
      }
      i += 1
    }
    return true
  }

  /// Valid optional target slot check.
  //@ verify
  //@ pure
  public var hasValidTargetSlot: Bool {
    if let slot = targetSlotSeconds {
      return slot >= TalkLimits.minPartDurationSeconds
        && slot <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds
    }
    return true
  }

  /// Valid schedule tolerance check.
  //@ verify
  //@ pure
  public var hasValidTolerance: Bool {
    scheduleToleranceSeconds >= 0 && scheduleToleranceSeconds <= TalkLimits.maxToleranceSeconds
  }

  /// Structural validity invariant for a `TalkPlan`.
  //@ verify
  //@ pure
  public var isValid: Bool {
    parts.count >= 1
      && parts.count <= TalkLimits.maxPartCount
      && parts.allSatisfy { $0.isValid }
      && hasValidTargetSlot
      && hasValidTolerance
  }

  /// Validated smart constructor enforcing non-empty parts, distinct IDs, and bounds.
  //@ contract Constructs a valid TalkPlan preserving all provided fields with pairwise distinct part IDs, throwing emptyPartList, tooManyParts, invalidDuration, duplicatePartId, invalidTargetSlot, or invalidTolerance on the corresponding validation failure.
  //@ verify
  //@ ensures switch \result { case .success(let plan): plan.isValid && plan.id == id && plan.title == title && plan.parts == parts && plan.targetSlotSeconds == targetSlotSeconds && plan.pacingMode == pacingMode && plan.scheduleToleranceSeconds == scheduleToleranceSeconds && forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id)); case .failure(let e): (parts.isEmpty && e == .emptyPartList) || (parts.count > TalkLimits.maxPartCount && e == .tooManyParts) || (!parts.isEmpty && parts.count <= TalkLimits.maxPartCount && !parts.allSatisfy { $0.isValid } && e == .invalidDuration) || (!parts.isEmpty && parts.count <= TalkLimits.maxPartCount && parts.allSatisfy { $0.isValid } && exists(i: int, exists(j: int, 0 <= i && i < j && j < parts.count && parts[i].id == parts[j].id)) && e == .duplicatePartId) || (targetSlotSeconds != nil && (targetSlotSeconds! < TalkLimits.minPartDurationSeconds || targetSlotSeconds! > TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds) && e == .invalidTargetSlot) || ((scheduleToleranceSeconds < 0 || scheduleToleranceSeconds > TalkLimits.maxToleranceSeconds) && e == .invalidTolerance) }
  public static func make(
    id: UUID,
    title: String,
    parts: [TalkPart],
    targetSlotSeconds: Int?,
    pacingMode: PacingMode,
    scheduleToleranceSeconds: Int
  ) throws(TalkTimerError) -> TalkPlan {
    if parts.isEmpty {
      throw .emptyPartList
    }
    if parts.count > TalkLimits.maxPartCount {
      throw .tooManyParts
    }
    if !parts.allSatisfy({ $0.isValid }) {
      throw .invalidDuration
    }
    if !TalkPlan.hasDistinctPartIds(parts) {
      throw .duplicatePartId
    }
    if let slot = targetSlotSeconds {
      if slot < TalkLimits.minPartDurationSeconds
        || slot > TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds
      {
        throw .invalidTargetSlot
      }
    }
    if scheduleToleranceSeconds < 0 || scheduleToleranceSeconds > TalkLimits.maxToleranceSeconds {
      throw .invalidTolerance
    }
    return TalkPlan(
      id: id,
      title: title,
      parts: parts,
      targetSlotSeconds: targetSlotSeconds,
      pacingMode: pacingMode,
      scheduleToleranceSeconds: scheduleToleranceSeconds
    )
  }

  /// Pure recursive specification of prefix sum of `plannedSeconds`.
  //@ verify
  //@ pure
  //@ requires parts.count <= TalkLimits.maxPartCount
  //@ requires 0 <= count && count <= parts.count
  //@ requires parts.allSatisfy { $0.isValid }
  //@ decreases count
  public static func plannedPrefixSpec(_ parts: [TalkPart], count: Int) -> Int {
    if count == 0 {
      return 0
    }
    let prev = TalkPlan.plannedPrefixSpec(parts, count: count - 1)
    let cur = parts[count - 1].plannedSeconds
    let maxPrev = (count - 1) * TalkLimits.maxPartDurationSeconds
    if prev < 0 || prev > maxPrev {
      return 0
    }
    return prev + cur
  }

  /// Sums planned durations of the first `count` parts cleanly without 64-bit overflow.
  //@ contract Sums plannedSeconds of the first count valid parts cleanly without overflow, equaling plannedPrefixSpec(parts, count: count) and bounded in (count * minPartDurationSeconds)...(count * maxPartDurationSeconds).
  //@ verify
  //@ requires parts.count <= TalkLimits.maxPartCount
  //@ requires 0 <= count && count <= parts.count
  //@ requires parts.allSatisfy { $0.isValid }
  //@ ensures \result >= count * TalkLimits.minPartDurationSeconds
  //@ ensures \result <= count * TalkLimits.maxPartDurationSeconds
  //@ ensures \result == TalkPlan.plannedPrefixSpec(parts, count: count)
  public static func sumPlannedPrefix(_ parts: [TalkPart], count: Int) -> Int {
    var total = 0
    var i = 0
    while i < count {
      //@ invariant 0 <= i && i <= count
      //@ invariant total >= i * TalkLimits.minPartDurationSeconds
      //@ invariant total <= i * TalkLimits.maxPartDurationSeconds
      //@ invariant total == TalkPlan.plannedPrefixSpec(parts, count: i)
      //@ decreases count - i
      total += parts[i].plannedSeconds
      i += 1
    }
    return total
  }

  /// Total planned duration of all parts in this talk (in seconds).
  //@ contract Returns the total planned duration in seconds across all parts of a valid TalkPlan, equaling plannedPrefixSpec(parts, count: parts.count) and bounded within (parts.count * minPartDurationSeconds)...(parts.count * maxPartDurationSeconds).
  //@ verify
  //@ requires isValid
  //@ ensures \result >= parts.count * TalkLimits.minPartDurationSeconds
  //@ ensures \result <= parts.count * TalkLimits.maxPartDurationSeconds
  //@ ensures \result == TalkPlan.plannedPrefixSpec(parts, count: parts.count)
  public func totalPlannedSeconds() -> Int {
    return TalkPlan.sumPlannedPrefix(parts, count: parts.count)
  }

  /// Remaining buffer relative to `targetSlotSeconds` (positive = spare time, negative = over slot).
  //@ verify
  //@ requires isValid
  public func slotBufferSeconds() -> Int? {
    if let slot = targetSlotSeconds {
      let total = totalPlannedSeconds()
      return slot - total
    }
    return nil
  }
}
