import Foundation

/// Live pacing classification for the currently active talk part.
public enum PartPaceStatus: String, Codable, Equatable, Hashable, Sendable {
  /// Speaking comfortably before the wrap-up window.
  case onTrack
  /// Inside the final wrap-up warning window (`effectiveBudget - warnBefore ..< effectiveBudget`).
  case wrapUp
  /// At or past the part's effective budget (`elapsed >= effectiveBudget`).
  case overtime
}

/// Retrospective verdict recorded when a speaker completes a part.
public enum PartCompletionVerdict: String, Codable, Equatable, Hashable, Sendable {
  /// Finished significantly early (`actual < minExpectedSeconds`) — rushing / under-time.
  case underTime
  /// Finished within the healthy range (`minExpectedSeconds <= actual <= effectiveTarget`).
  case onTarget
  /// Finished over the effective target (`actual > effectiveTarget`).
  case overTime
}

/// Live overall talk schedule pace relative to cumulative planned progress.
public enum SchedulePaceStatus: Equatable, Hashable, Sendable {
  /// Ahead of schedule beyond tolerance (`seconds > tolerance`).
  case ahead(seconds: Int)
  /// Within `[-tolerance, +tolerance]` of cumulative schedule.
  case onSchedule
  /// Behind schedule beyond tolerance (`seconds > tolerance`).
  case behind(seconds: Int)
}

/// Immutable timing summary recorded when a part finishes during playback.
public struct CompletedPartRecord: Codable, Equatable, Hashable, Identifiable, Sendable {
  public let id: UUID
  public let title: String
  public let plannedSeconds: Int
  public let effectiveTargetSeconds: Int
  public let actualSeconds: Int
  public let verdict: PartCompletionVerdict

  public init(
    id: UUID,
    title: String,
    plannedSeconds: Int,
    effectiveTargetSeconds: Int,
    actualSeconds: Int,
    verdict: PartCompletionVerdict
  ) {
    self.id = id
    self.title = title
    self.plannedSeconds = plannedSeconds
    self.effectiveTargetSeconds = effectiveTargetSeconds
    self.actualSeconds = actualSeconds
    self.verdict = verdict
  }

  /// Structural validity invariant for a completed part record.
  //@ verify
  //@ pure
  public var isValid: Bool {
    plannedSeconds >= TalkLimits.minPartDurationSeconds
      && plannedSeconds <= TalkLimits.maxPartDurationSeconds
      && effectiveTargetSeconds >= TalkLimits.minPartDurationSeconds
      && actualSeconds >= 0
      && actualSeconds <= TalkLimits.maxElapsedSeconds
  }
}

/// Pure, formally verified pacing and warning mathematics.
public enum PacingEngine {
  /// Computes the signed per-part rollover adjustment for one of `remainingPartCount`
  /// remaining parts given `completedDriftSeconds` (positive = behind, negative = ahead).
  /// The integer remainder is absorbed by the current part so the un-clamped adjustments
  /// sum to exactly `-completedDriftSeconds`.
  //@ verify
  //@ pure
  //@ opaque
  //@ requires remainingPartCount >= 1 && remainingPartCount <= TalkLimits.maxPartCount
  //@ requires completedDriftSeconds >= -(TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds)
  //@ requires completedDriftSeconds <= TalkLimits.maxElapsedSeconds
  public static func rolloverAdjustment(
    completedDriftSeconds: Int,
    remainingPartCount: Int,
    isCurrentPart: Bool
  ) -> Int {
    let delta = -completedDriftSeconds
    let quotient = delta / remainingPartCount
    if isCurrentPart {
      let remainder = delta - quotient * remainingPartCount
      return quotient + remainder
    }
    return quotient
  }

  /// Computes the effective budget (in seconds) for a remaining part.
  /// Guaranteed to be at least 1 second even under severe schedule debt.
  /// Marked `//@ opaque` so callers use its tight linear bounds without unfolding
  /// nonlinear division from `rolloverAdjustment`; proofs opt in with `reveal`.
  //@ contract Bounds contract for effectivePartBudget: given valid bounded inputs, returns a budget in minPartDurationSeconds...(maxPartCount * maxPartDurationSeconds + maxBonusSeconds).
  //@ verify
  //@ pure
  //@ opaque
  //@ requires plannedSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires plannedSeconds <= TalkLimits.maxPartDurationSeconds
  //@ requires remainingPartCount >= 1 && remainingPartCount <= TalkLimits.maxPartCount
  //@ requires completedDriftSeconds >= -(TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds)
  //@ requires completedDriftSeconds <= TalkLimits.maxElapsedSeconds
  //@ requires bonusSeconds >= 0 && bonusSeconds <= TalkLimits.maxBonusSeconds
  //@ ensures \result >= TalkLimits.minPartDurationSeconds
  //@ ensures \result <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
  public static func effectivePartBudget(
    plannedSeconds: Int,
    completedDriftSeconds: Int,
    remainingPartCount: Int,
    isCurrentPart: Bool,
    bonusSeconds: Int,
    mode: PacingMode
  ) -> Int {
    let appliedBonus = isCurrentPart ? bonusSeconds : 0
    switch mode {
    case .fixed:
      return plannedSeconds + appliedBonus
    case .rollover:
      let maxBudget = TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds
      let adjustment = PacingEngine.rolloverAdjustment(
        completedDriftSeconds: completedDriftSeconds,
        remainingPartCount: remainingPartCount,
        isCurrentPart: isCurrentPart
      )
      if adjustment > maxBudget {
        return maxBudget + appliedBonus
      }
      if adjustment < -maxBudget {
        return TalkLimits.minPartDurationSeconds + appliedBonus
      }
      let raw = plannedSeconds + adjustment
      let floored = raw >= TalkLimits.minPartDurationSeconds ? raw : TalkLimits.minPartDurationSeconds
      let bounded = floored <= maxBudget ? floored : maxBudget
      return bounded + appliedBonus
    }
  }

  /// Signed remaining seconds for the active part (positive = time left, negative = overtime).
  //@ contract Returns effectiveBudgetSeconds - elapsedSeconds for bounded elapsed and effective budget values.
  //@ verify
  //@ pure
  //@ requires elapsedSeconds >= 0 && elapsedSeconds <= TalkLimits.maxElapsedSeconds
  //@ requires effectiveBudgetSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires effectiveBudgetSeconds <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
  //@ ensures \result == effectiveBudgetSeconds - elapsedSeconds
  public static func partRemainingSeconds(
    elapsedSeconds: Int,
    effectiveBudgetSeconds: Int
  ) -> Int {
    return effectiveBudgetSeconds - elapsedSeconds
  }

  /// Classifies the live pacing state of the active part into three mutually exclusive zones.
  //@ contract Classifies elapsedSeconds into .overtime (>= effectiveBudgetSeconds), .wrapUp (within the clamped warnBeforeSeconds window before effectiveBudgetSeconds), or .onTrack (strictly earlier).
  //@ verify
  //@ pure
  //@ requires elapsedSeconds >= 0 && elapsedSeconds <= TalkLimits.maxElapsedSeconds
  //@ requires effectiveBudgetSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires effectiveBudgetSeconds <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
  //@ requires warnBeforeSeconds >= 0 && warnBeforeSeconds <= TalkLimits.maxPartDurationSeconds
  //@ ensures (\result == .overtime) <==> (elapsedSeconds >= effectiveBudgetSeconds)
  //@ ensures (\result == .wrapUp) <==> (elapsedSeconds < effectiveBudgetSeconds && elapsedSeconds >= effectiveBudgetSeconds - (warnBeforeSeconds < effectiveBudgetSeconds ? warnBeforeSeconds : effectiveBudgetSeconds))
  //@ ensures (\result == .onTrack) <==> (elapsedSeconds < effectiveBudgetSeconds - (warnBeforeSeconds < effectiveBudgetSeconds ? warnBeforeSeconds : effectiveBudgetSeconds))
  public static func partPaceStatus(
    elapsedSeconds: Int,
    effectiveBudgetSeconds: Int,
    warnBeforeSeconds: Int
  ) -> PartPaceStatus {
    let effectiveWarn = warnBeforeSeconds < effectiveBudgetSeconds
      ? warnBeforeSeconds
      : effectiveBudgetSeconds
    if elapsedSeconds >= effectiveBudgetSeconds {
      return .overtime
    }
    if elapsedSeconds >= effectiveBudgetSeconds - effectiveWarn {
      return .wrapUp
    }
    return .onTrack
  }

  /// Classifies a completed part as under-time (rushing), on target, or overtime.
  //@ contract Classifies actualSeconds as .underTime iff actualSeconds < minExpectedSeconds, .overTime iff actualSeconds >= minExpectedSeconds and > effectiveBudgetSeconds, and .onTarget otherwise.
  //@ verify
  //@ pure
  //@ requires actualSeconds >= 0 && actualSeconds <= TalkLimits.maxElapsedSeconds
  //@ requires minExpectedSeconds >= 0 && minExpectedSeconds <= TalkLimits.maxPartDurationSeconds
  //@ requires effectiveBudgetSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires effectiveBudgetSeconds <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
  //@ ensures (\result == .underTime) <==> (actualSeconds < minExpectedSeconds)
  //@ ensures (\result == .overTime) <==> (actualSeconds >= minExpectedSeconds && actualSeconds > effectiveBudgetSeconds)
  public static func completionVerdict(
    actualSeconds: Int,
    minExpectedSeconds: Int,
    effectiveBudgetSeconds: Int
  ) -> PartCompletionVerdict {
    if actualSeconds < minExpectedSeconds {
      return .underTime
    }
    if actualSeconds > effectiveBudgetSeconds {
      return .overTime
    }
    return .onTarget
  }

  /// Live projected drift for the overall talk: completed drift plus any current-part overtime.
  /// Unfinished parts do not count as "ahead" until actually completed.
  //@ contract Computes live projected drift as completedDriftSeconds plus max(0, currentElapsedSeconds - currentPlannedSeconds), always >= completedDriftSeconds.
  //@ verify
  //@ pure
  //@ requires completedDriftSeconds >= -(TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds)
  //@ requires completedDriftSeconds <= TalkLimits.maxElapsedSeconds
  //@ requires currentElapsedSeconds >= 0 && currentElapsedSeconds <= TalkLimits.maxElapsedSeconds
  //@ requires currentPlannedSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires currentPlannedSeconds <= TalkLimits.maxPartDurationSeconds
  //@ ensures \result >= completedDriftSeconds
  //@ ensures \result == completedDriftSeconds + (currentElapsedSeconds > currentPlannedSeconds ? currentElapsedSeconds - currentPlannedSeconds : 0)
  public static func liveProjectedDrift(
    completedDriftSeconds: Int,
    currentElapsedSeconds: Int,
    currentPlannedSeconds: Int
  ) -> Int {
    let currentOvertime = currentElapsedSeconds > currentPlannedSeconds
      ? currentElapsedSeconds - currentPlannedSeconds
      : 0
    return completedDriftSeconds + currentOvertime
  }

  /// Classifies overall talk schedule pace against the configured tolerance.
  //@ contract Classifies liveDriftSeconds against toleranceSeconds as .ahead(-liveDriftSeconds) when < -tolerance, .behind(liveDriftSeconds) when > tolerance, and .onSchedule when within [-tolerance, +tolerance].
  //@ verify
  //@ pure
  //@ requires liveDriftSeconds >= -(TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds)
  //@ requires liveDriftSeconds <= 2 * TalkLimits.maxElapsedSeconds
  //@ requires toleranceSeconds >= 0 && toleranceSeconds <= TalkLimits.maxToleranceSeconds
  //@ ensures switch \result { case .ahead(let s): s == -liveDriftSeconds && s > toleranceSeconds; case .behind(let s): s == liveDriftSeconds && s > toleranceSeconds; case .onSchedule: liveDriftSeconds >= -toleranceSeconds && liveDriftSeconds <= toleranceSeconds }
  public static func schedulePaceStatus(
    liveDriftSeconds: Int,
    toleranceSeconds: Int
  ) -> SchedulePaceStatus {
    if liveDriftSeconds < -toleranceSeconds {
      return .ahead(seconds: -liveDriftSeconds)
    }
    if liveDriftSeconds > toleranceSeconds {
      return .behind(seconds: liveDriftSeconds)
    }
    return .onSchedule
  }

  /// Projects the total talk duration at completion assuming remaining parts hit their
  /// planned targets (including any completed drift and current-part overtime).
  /// Guarantees the projected finish is never less than `totalElapsedSeconds` and
  /// equals `totalPlannedSeconds + liveProjectedDrift(...)` whenever `completedPlannedSeconds <= totalPlannedSeconds`.
  //@ contract Projects total talk duration as totalPlannedSeconds plus liveProjectedDrift, guaranteed to be at least completedActualSeconds + currentElapsedSeconds.
  //@ verify
  //@ pure
  //@ requires totalPlannedSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires totalPlannedSeconds <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds
  //@ requires completedPlannedSeconds >= 0 && completedPlannedSeconds <= totalPlannedSeconds
  //@ requires completedActualSeconds >= 0 && completedActualSeconds <= TalkLimits.maxElapsedSeconds
  //@ requires currentElapsedSeconds >= 0 && currentElapsedSeconds <= TalkLimits.maxElapsedSeconds
  //@ requires currentPlannedSeconds >= TalkLimits.minPartDurationSeconds
  //@ requires currentPlannedSeconds <= TalkLimits.maxPartDurationSeconds
  //@ requires completedPlannedSeconds + currentPlannedSeconds <= totalPlannedSeconds
  //@ ensures \result >= completedActualSeconds + currentElapsedSeconds
  //@ ensures \result == totalPlannedSeconds + PacingEngine.liveProjectedDrift(completedDriftSeconds: completedActualSeconds - completedPlannedSeconds, currentElapsedSeconds: currentElapsedSeconds, currentPlannedSeconds: currentPlannedSeconds)
  public static func projectedTotalSeconds(
    totalPlannedSeconds: Int,
    completedPlannedSeconds: Int,
    completedActualSeconds: Int,
    currentElapsedSeconds: Int,
    currentPlannedSeconds: Int
  ) -> Int {
    let completedDrift = completedActualSeconds - completedPlannedSeconds
    let liveDrift = PacingEngine.liveProjectedDrift(
      completedDriftSeconds: completedDrift,
      currentElapsedSeconds: currentElapsedSeconds,
      currentPlannedSeconds: currentPlannedSeconds
    )
    return totalPlannedSeconds + liveDrift
  }
}
