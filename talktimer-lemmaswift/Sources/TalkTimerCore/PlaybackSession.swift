import Foundation

/// Lifecycle phase of a live talk playback session.
public enum PlaybackPhase: String, Codable, Equatable, Hashable, Sendable {
  case idle
  case running
  case paused
  case finished
}

/// Edge-triggered haptic/visual alerts emitted by `PlaybackSession`.
/// Latches guarantee threshold alerts fire at most once per part or per talk.
public enum PlaybackAlert: Equatable, Hashable, Sendable {
  case partWrapUp(partId: UUID, remainingSeconds: Int)
  case partOvertime(partId: UUID, overtimeSeconds: Int)
  case partUnderTime(partId: UUID, shortBySeconds: Int)
  case talkWrapUp(remainingSeconds: Int)
  case talkOvertime(overtimeSeconds: Int)
}

/// Formally verified playback state machine for a live talk or rehearsal.
public struct PlaybackSession: Equatable, Hashable, Sendable {
  public let plan: TalkPlan
  public let totalPlannedSeconds: Int
  public let talkWarnBeforeSeconds: Int
  public var phase: PlaybackPhase
  public var activePartIndex: Int
  public var completedParts: [CompletedPartRecord]
  public var completedPlannedSeconds: Int
  public var completedActualSeconds: Int
  public var currentPartElapsedSeconds: Int
  public var currentPartBonusSeconds: Int
  public var totalElapsedSeconds: Int
  public var lastClockSeconds: Int
  public var firedPartWrapUp: Bool
  public var firedPartOvertime: Bool
  public var firedTalkWrapUp: Bool
  public var firedTalkOvertime: Bool

  public init(
    plan: TalkPlan,
    totalPlannedSeconds: Int,
    talkWarnBeforeSeconds: Int,
    phase: PlaybackPhase,
    activePartIndex: Int,
    completedParts: [CompletedPartRecord],
    completedPlannedSeconds: Int,
    completedActualSeconds: Int,
    currentPartElapsedSeconds: Int,
    currentPartBonusSeconds: Int,
    totalElapsedSeconds: Int,
    lastClockSeconds: Int,
    firedPartWrapUp: Bool,
    firedPartOvertime: Bool,
    firedTalkWrapUp: Bool,
    firedTalkOvertime: Bool
  ) {
    self.plan = plan
    self.totalPlannedSeconds = totalPlannedSeconds
    self.talkWarnBeforeSeconds = talkWarnBeforeSeconds
    self.phase = phase
    self.activePartIndex = activePartIndex
    self.completedParts = completedParts
    self.completedPlannedSeconds = completedPlannedSeconds
    self.completedActualSeconds = completedActualSeconds
    self.currentPartElapsedSeconds = currentPartElapsedSeconds
    self.currentPartBonusSeconds = currentPartBonusSeconds
    self.totalElapsedSeconds = totalElapsedSeconds
    self.lastClockSeconds = lastClockSeconds
    self.firedPartWrapUp = firedPartWrapUp
    self.firedPartOvertime = firedPartOvertime
    self.firedTalkWrapUp = firedTalkWrapUp
    self.firedTalkOvertime = firedTalkOvertime
  }

  /// Helper predicates for alert classification in specifications.
  //@ verify
  //@ pure
  public static func isPartWrapUpAlert(_ alert: PlaybackAlert) -> Bool {
    switch alert {
    case .partWrapUp:
      return true
    default:
      return false
    }
  }

  //@ verify
  //@ pure
  public static func isPartOvertimeAlert(_ alert: PlaybackAlert) -> Bool {
    switch alert {
    case .partOvertime:
      return true
    default:
      return false
    }
  }

  //@ verify
  //@ pure
  public static func isTalkWrapUpAlert(_ alert: PlaybackAlert) -> Bool {
    switch alert {
    case .talkWrapUp:
      return true
    default:
      return false
    }
  }

  //@ verify
  //@ pure
  public static func isTalkOvertimeAlert(_ alert: PlaybackAlert) -> Bool {
    switch alert {
    case .talkOvertime:
      return true
    default:
      return false
    }
  }

  //@ verify
  //@ pure
  public static func isPartUnderTimeAlert(_ alert: PlaybackAlert) -> Bool {
    switch alert {
    case .partUnderTime:
      return true
    default:
      return false
    }
  }

  /// Recursive pure sum of `actualSeconds` across `completedParts`.
  //@ verify
  //@ pure
  //@ requires records.count <= TalkLimits.maxPartCount
  //@ requires records.allSatisfy { $0.isValid }
  //@ decreases records.count
  public static func sumCompletedActual(_ records: [CompletedPartRecord]) -> Int {
    if records.isEmpty {
      return 0
    }
    let prefix = Array(records[0 ..< (records.count - 1)])
    let rest = PlaybackSession.sumCompletedActual(prefix)
    let last = records[records.count - 1].actualSeconds
    let prevCap = (records.count - 1) * TalkLimits.maxElapsedSeconds
    if rest < 0 || rest > prevCap || last < 0 || last > TalkLimits.maxElapsedSeconds {
      return 0
    }
    return rest + last
  }

  /// Recursive pure sum of `plannedSeconds` across `completedParts`.
  //@ verify
  //@ pure
  //@ requires records.count <= TalkLimits.maxPartCount
  //@ requires records.allSatisfy { $0.isValid }
  //@ decreases records.count
  public static func sumCompletedPlanned(_ records: [CompletedPartRecord]) -> Int {
    if records.isEmpty {
      return 0
    }
    let prefix = Array(records[0 ..< (records.count - 1)])
    let rest = PlaybackSession.sumCompletedPlanned(prefix)
    let last = records[records.count - 1].plannedSeconds
    let prevCap = (records.count - 1) * TalkLimits.maxPartDurationSeconds
    if rest < 0 || rest > prevCap || last < 0 || last > TalkLimits.maxPartDurationSeconds {
      return 0
    }
    return rest + last
  }

  /// Core inductive invariant preserved by every `PlaybackSession` transition:
  /// valid plan, aligned indices, bounded counters, exact sum tracking, and
  /// global time conservation (`completedActualSeconds + currentPartElapsedSeconds == totalElapsedSeconds`).
  //@ verify
  //@ pure
  public var isValid: Bool {
    let basicBounds =
      plan.isValid
      && completedParts.count <= plan.parts.count
      && completedParts.allSatisfy { $0.isValid }
      && totalPlannedSeconds >= plan.parts.count * TalkLimits.minPartDurationSeconds
      && totalPlannedSeconds <= plan.parts.count * TalkLimits.maxPartDurationSeconds
      && talkWarnBeforeSeconds >= 0
      && talkWarnBeforeSeconds <= totalPlannedSeconds
      && completedPlannedSeconds >= 0
      && completedPlannedSeconds <= completedParts.count * TalkLimits.maxPartDurationSeconds
      && completedPlannedSeconds == PlaybackSession.sumCompletedPlanned(completedParts)
      && completedActualSeconds >= 0
      && completedActualSeconds <= TalkLimits.maxElapsedSeconds
      && completedActualSeconds == PlaybackSession.sumCompletedActual(completedParts)
      && currentPartElapsedSeconds >= 0
      && currentPartElapsedSeconds <= TalkLimits.maxElapsedSeconds
      && currentPartBonusSeconds >= 0
      && currentPartBonusSeconds <= TalkLimits.maxBonusSeconds
      && totalElapsedSeconds >= 0
      && totalElapsedSeconds <= TalkLimits.maxElapsedSeconds
      && lastClockSeconds >= 0
      && completedActualSeconds + currentPartElapsedSeconds == totalElapsedSeconds

    let phaseInvariant: Bool
    switch phase {
    case .idle:
      phaseInvariant =
        activePartIndex == 0
        && completedParts.count == 0
        && completedPlannedSeconds == 0
        && completedActualSeconds == 0
        && currentPartElapsedSeconds == 0
        && currentPartBonusSeconds == 0
        && totalElapsedSeconds == 0
        && !firedPartWrapUp
        && !firedPartOvertime
        && !firedTalkWrapUp
        && !firedTalkOvertime
    case .running, .paused:
      phaseInvariant =
        activePartIndex >= 0
        && activePartIndex < plan.parts.count
        && completedParts.count == activePartIndex
    case .finished:
      phaseInvariant =
        activePartIndex >= 0
        && activePartIndex <= plan.parts.count
        && currentPartElapsedSeconds == 0
        && completedActualSeconds == totalElapsedSeconds
    }

    return basicBounds && phaseInvariant
  }

  /// Creates a fresh idle `PlaybackSession` for a valid `TalkPlan`.
  //@ contract Creates a valid PlaybackSession in .idle phase with totalElapsedSeconds == 0 for a valid TalkPlan.
  //@ verify
  //@ requires plan.isValid
  //@ ensures \result.isValid
  //@ ensures \result.phase == .idle
  //@ ensures \result.totalElapsedSeconds == 0
  public static func make(plan: TalkPlan, talkWarnBeforeSeconds: Int) -> PlaybackSession {
    let total = plan.totalPlannedSeconds()
    let clampedTalkWarn: Int
    if talkWarnBeforeSeconds < 0 {
      clampedTalkWarn = 0
    } else if talkWarnBeforeSeconds > total {
      clampedTalkWarn = total
    } else {
      clampedTalkWarn = talkWarnBeforeSeconds
    }
    return PlaybackSession(
      plan: plan,
      totalPlannedSeconds: total,
      talkWarnBeforeSeconds: clampedTalkWarn,
      phase: .idle,
      activePartIndex: 0,
      completedParts: [],
      completedPlannedSeconds: 0,
      completedActualSeconds: 0,
      currentPartElapsedSeconds: 0,
      currentPartBonusSeconds: 0,
      totalElapsedSeconds: 0,
      lastClockSeconds: 0,
      firedPartWrapUp: false,
      firedPartOvertime: false,
      firedTalkWrapUp: false,
      firedTalkOvertime: false
    )
  }

  /// Signed cumulative drift across completed parts (negative = ahead, positive = behind).
  //@ verify
  //@ pure
  //@ requires isValid
  public var completedDriftSeconds: Int {
    completedActualSeconds - completedPlannedSeconds
  }

  /// Effective budget of the currently active part (or `nil` when finished).
  //@ contract On a valid session, returns nil when phase is .finished and a non-nil effective part budget otherwise.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures phase == .finished ==> \result == nil
  //@ ensures phase != .finished ==> \result != nil
  public func currentPartEffectiveBudget() -> Int? {
    if phase == .finished {
      return nil
    }
    let part = plan.parts[activePartIndex]
    let remainingCount = plan.parts.count - activePartIndex
    return PacingEngine.effectivePartBudget(
      plannedSeconds: part.plannedSeconds,
      completedDriftSeconds: completedDriftSeconds,
      remainingPartCount: remainingCount,
      isCurrentPart: true,
      bonusSeconds: currentPartBonusSeconds,
      mode: plan.pacingMode
    )
  }

  /// Live pacing status of the active part (`.onTrack` when finished).
  //@ verify
  //@ pure
  //@ requires isValid
  public func currentPartPaceStatus() -> PartPaceStatus {
    guard let budget = currentPartEffectiveBudget() else {
      return .onTrack
    }
    let part = plan.parts[activePartIndex]
    return PacingEngine.partPaceStatus(
      elapsedSeconds: currentPartElapsedSeconds,
      effectiveBudgetSeconds: budget,
      warnBeforeSeconds: part.warnBeforeSeconds
    )
  }

  /// Live overall schedule pace (`.ahead`, `.onSchedule`, or `.behind`).
  //@ verify
  //@ pure
  //@ requires isValid
  public func currentSchedulePaceStatus() -> SchedulePaceStatus {
    let liveDrift: Int
    if phase == .finished {
      liveDrift = completedDriftSeconds
    } else {
      let part = plan.parts[activePartIndex]
      liveDrift = PacingEngine.liveProjectedDrift(
        completedDriftSeconds: completedDriftSeconds,
        currentElapsedSeconds: currentPartElapsedSeconds,
        currentPlannedSeconds: part.plannedSeconds
      )
    }
    return PacingEngine.schedulePaceStatus(
      liveDriftSeconds: liveDrift,
      toleranceSeconds: plan.scheduleToleranceSeconds
    )
  }

  /// Remaining seconds for the overall talk (negative if overall talk is overtime).
  //@ verify
  //@ pure
  //@ requires isValid
  public var talkRemainingSeconds: Int {
    totalPlannedSeconds - totalElapsedSeconds
  }

  /// Live projected finish duration (in seconds) assuming remaining parts match plan.
  /// Always `>= totalElapsedSeconds`.
  //@ contract On a valid session, returns totalElapsedSeconds when finished or when planned duration would exceed totalPlannedSeconds, and PacingEngine.projectedTotalSeconds otherwise; always >= totalElapsedSeconds.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result >= totalElapsedSeconds
  //@ ensures (phase == .finished || completedPlannedSeconds + plan.parts[activePartIndex].plannedSeconds > totalPlannedSeconds) ==> \result == totalElapsedSeconds
  //@ ensures (phase != .finished && completedPlannedSeconds + plan.parts[activePartIndex].plannedSeconds <= totalPlannedSeconds) ==> \result == PacingEngine.projectedTotalSeconds(totalPlannedSeconds: totalPlannedSeconds, completedPlannedSeconds: completedPlannedSeconds, completedActualSeconds: completedActualSeconds, currentElapsedSeconds: currentPartElapsedSeconds, currentPlannedSeconds: plan.parts[activePartIndex].plannedSeconds)
  public func currentProjectedTotalSeconds() -> Int {
    if phase == .finished {
      return totalElapsedSeconds
    }
    let part = plan.parts[activePartIndex]
    if completedPlannedSeconds + part.plannedSeconds > totalPlannedSeconds {
      return totalElapsedSeconds
    }
    return PacingEngine.projectedTotalSeconds(
      totalPlannedSeconds: totalPlannedSeconds,
      completedPlannedSeconds: completedPlannedSeconds,
      completedActualSeconds: completedActualSeconds,
      currentElapsedSeconds: currentPartElapsedSeconds,
      currentPlannedSeconds: part.plannedSeconds
    )
  }

  /// Starts playback from `.idle` at monotonic timestamp `nowSeconds`.
  //@ contract Preserves validity; transitions .idle to .running with lastClockSeconds == nowSeconds and totalElapsedSeconds == 0, and leaves non-idle sessions unchanged.
  //@ verify
  //@ requires isValid
  //@ requires nowSeconds >= 0
  //@ ensures isValid
  //@ ensures \old(phase) == .idle ==> (phase == .running && lastClockSeconds == nowSeconds && totalElapsedSeconds == 0)
  //@ ensures \old(phase) != .idle ==> self == \old(self)
  public mutating func start(at nowSeconds: Int) {
    if phase != .idle {
      return
    }
    phase = .running
    lastClockSeconds = nowSeconds
  }

  /// Advances the monotonic clock to `nowSeconds` and emits any newly crossed threshold alerts.
  /// Guarantees:
  /// - Exact global time conservation (`completedActualSeconds + currentPartElapsedSeconds == totalElapsedSeconds`).
  /// - Pausing/idle/finished states never advance time or emit alerts.
  /// - Once a threshold latch (`firedPartWrapUp`, `firedPartOvertime`, `firedTalkWrapUp`,
  ///   `firedTalkOvertime`) is set, that alert is never emitted again within the same part/talk.
  //@ contract Advances a valid session at non-negative nowSeconds preserving validity, plan, phase, activePartIndex, and completed-part state while monotonically advancing totalElapsedSeconds, emitting at most 2 alerts, doing nothing when not .running, and never re-firing an already latched part/talk alert.
  //@ verify
  //@ requires isValid
  //@ requires nowSeconds >= 0
  //@ ensures isValid
  //@ ensures plan == \old(plan)
  //@ ensures phase == \old(phase)
  //@ ensures activePartIndex == \old(activePartIndex)
  //@ ensures completedParts == \old(completedParts)
  //@ ensures completedPlannedSeconds == \old(completedPlannedSeconds)
  //@ ensures completedActualSeconds == \old(completedActualSeconds)
  //@ ensures totalElapsedSeconds >= \old(totalElapsedSeconds)
  //@ ensures \result.count <= 2
  //@ ensures \old(phase) != .running ==> (self == \old(self) && \result.isEmpty)
  //@ ensures \old(firedPartWrapUp) ==> (firedPartWrapUp && \result.allSatisfy { !PlaybackSession.isPartWrapUpAlert($0) })
  //@ ensures \old(firedPartOvertime) ==> (firedPartOvertime && \result.allSatisfy { !PlaybackSession.isPartOvertimeAlert($0) })
  //@ ensures \old(firedTalkWrapUp) ==> (firedTalkWrapUp && \result.allSatisfy { !PlaybackSession.isTalkWrapUpAlert($0) })
  //@ ensures \old(firedTalkOvertime) ==> (firedTalkOvertime && \result.allSatisfy { !PlaybackSession.isTalkOvertimeAlert($0) })
  public mutating func tick(at nowSeconds: Int) -> [PlaybackAlert] {
    if phase != .running {
      return []
    }
    let rawDelta = nowSeconds > lastClockSeconds ? nowSeconds - lastClockSeconds : 0
    let remainingCapacity = TalkLimits.maxElapsedSeconds - totalElapsedSeconds
    let delta = rawDelta < remainingCapacity ? rawDelta : remainingCapacity

    currentPartElapsedSeconds += delta
    totalElapsedSeconds += delta
    if nowSeconds > lastClockSeconds {
      lastClockSeconds = nowSeconds
    }

    var alerts: [PlaybackAlert] = []
    let part = plan.parts[activePartIndex]
    let remainingCount = plan.parts.count - activePartIndex
    let budget = PacingEngine.effectivePartBudget(
      plannedSeconds: part.plannedSeconds,
      completedDriftSeconds: completedDriftSeconds,
      remainingPartCount: remainingCount,
      isCurrentPart: true,
      bonusSeconds: currentPartBonusSeconds,
      mode: plan.pacingMode
    )
    let status = PacingEngine.partPaceStatus(
      elapsedSeconds: currentPartElapsedSeconds,
      effectiveBudgetSeconds: budget,
      warnBeforeSeconds: part.warnBeforeSeconds
    )

    if status == .overtime {
      if !firedPartOvertime {
        firedPartOvertime = true
        firedPartWrapUp = true
        alerts.append(.partOvertime(partId: part.id, overtimeSeconds: currentPartElapsedSeconds - budget))
      }
    } else if status == .wrapUp {
      if !firedPartWrapUp {
        firedPartWrapUp = true
        alerts.append(.partWrapUp(partId: part.id, remainingSeconds: budget - currentPartElapsedSeconds))
      }
    }

    if totalElapsedSeconds >= totalPlannedSeconds {
      if !firedTalkOvertime {
        firedTalkOvertime = true
        firedTalkWrapUp = true
        alerts.append(.talkOvertime(overtimeSeconds: totalElapsedSeconds - totalPlannedSeconds))
      }
    } else if talkWarnBeforeSeconds > 0
      && totalElapsedSeconds >= totalPlannedSeconds - talkWarnBeforeSeconds
    {
      if !firedTalkWrapUp {
        firedTalkWrapUp = true
        alerts.append(.talkWrapUp(remainingSeconds: totalPlannedSeconds - totalElapsedSeconds))
      }
    }

    return alerts
  }

  /// Pauses a running session after flushing any elapsed time up to `nowSeconds`.
  //@ contract Preserves validity; transitions a .running session to .paused while preserving plan, activePartIndex, and completedParts, advancing totalElapsedSeconds monotonically, and returning at most 2 alerts; leaves non-running sessions unchanged with no alerts.
  //@ verify
  //@ requires isValid
  //@ requires nowSeconds >= 0
  //@ ensures isValid
  //@ ensures \old(phase) == .running ==> (phase == .paused && plan == \old(plan) && activePartIndex == \old(activePartIndex) && completedParts == \old(completedParts) && totalElapsedSeconds >= \old(totalElapsedSeconds) && \result.count <= 2)
  //@ ensures \old(phase) != .running ==> (self == \old(self) && \result.isEmpty)
  public mutating func pause(at nowSeconds: Int) -> [PlaybackAlert] {
    if phase != .running {
      return []
    }
    let alerts = tick(at: nowSeconds)
    phase = .paused
    return alerts
  }

  /// Resumes a paused session at `nowSeconds` without adding paused wall-clock time.
  //@ contract Preserves validity, totalElapsedSeconds, and currentPartElapsedSeconds; transitions .paused to .running with lastClockSeconds == nowSeconds, and leaves non-paused sessions unchanged.
  //@ verify
  //@ requires isValid
  //@ requires nowSeconds >= 0
  //@ ensures isValid
  //@ ensures totalElapsedSeconds == \old(totalElapsedSeconds)
  //@ ensures currentPartElapsedSeconds == \old(currentPartElapsedSeconds)
  //@ ensures \old(phase) == .paused ==> (phase == .running && lastClockSeconds == nowSeconds)
  //@ ensures \old(phase) != .paused ==> self == \old(self)
  public mutating func resume(at nowSeconds: Int) {
    if phase != .paused {
      return
    }
    phase = .running
    lastClockSeconds = nowSeconds
  }

  /// Builds a validated `CompletedPartRecord` and optional under-time alert for a finished part.
  //@ contract Builds a valid CompletedPartRecord with part.id, part.title, part.plannedSeconds, budget, actual, and completionVerdict, plus .partUnderTime when actual < part.minExpectedSeconds or nil otherwise.
  //@ verify
  //@ requires part.isValid
  //@ requires budget >= TalkLimits.minPartDurationSeconds
  //@ requires budget <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
  //@ requires actual >= 0 && actual <= TalkLimits.maxElapsedSeconds
  //@ ensures \result.0.isValid
  //@ ensures \result.0.id == part.id && \result.0.title == part.title
  //@ ensures \result.0.plannedSeconds == part.plannedSeconds
  //@ ensures \result.0.effectiveTargetSeconds == budget
  //@ ensures \result.0.actualSeconds == actual
  //@ ensures \result.0.verdict == PacingEngine.completionVerdict(actualSeconds: actual, minExpectedSeconds: part.minExpectedSeconds, effectiveBudgetSeconds: budget)
  //@ ensures actual < part.minExpectedSeconds ==> \result.1 == .partUnderTime(partId: part.id, shortBySeconds: part.minExpectedSeconds - actual)
  //@ ensures actual >= part.minExpectedSeconds ==> \result.1 == nil
  public static func makeCompletedRecord(
    part: TalkPart,
    budget: Int,
    actual: Int
  ) -> (CompletedPartRecord, PlaybackAlert?) {
    let verdict = PacingEngine.completionVerdict(
      actualSeconds: actual,
      minExpectedSeconds: part.minExpectedSeconds,
      effectiveBudgetSeconds: budget
    )
    let underTimeAlert: PlaybackAlert?
    if verdict == .underTime {
      underTimeAlert = .partUnderTime(partId: part.id, shortBySeconds: part.minExpectedSeconds - actual)
    } else {
      underTimeAlert = nil
    }
    let record = CompletedPartRecord(
      id: part.id,
      title: part.title,
      plannedSeconds: part.plannedSeconds,
      effectiveTargetSeconds: budget,
      actualSeconds: actual,
      verdict: verdict
    )
    return (record, underTimeAlert)
  }

  /// Commits the currently active part into `completedParts`, resets per-part counters
  /// and alert latches, and either advances to the next part or transitions to `.finished`.
  //@ contract On a running or paused valid session, commits the active part (preserving validity, plan, totalElapsedSeconds, and prior completedParts, appending a record for plan.parts[old(activePartIndex)] with old(currentPartElapsedSeconds), resetting currentPartElapsedSeconds to 0) and either finishes when forceFinish or on the last part, or advances activePartIndex by 1 keeping the same phase.
  //@ verify
  //@ requires isValid
  //@ requires phase == .running || phase == .paused
  //@ ensures isValid
  //@ ensures plan == \old(plan)
  //@ ensures totalElapsedSeconds == \old(totalElapsedSeconds)
  //@ ensures completedParts.count == \old(completedParts.count) + 1
  //@ ensures Array(completedParts[0 ..< \old(completedParts.count)]) == \old(completedParts)
  //@ ensures completedParts[\old(completedParts.count)].id == \old(plan).parts[\old(activePartIndex)].id && completedParts[\old(completedParts.count)].actualSeconds == \old(currentPartElapsedSeconds)
  //@ ensures currentPartElapsedSeconds == 0
  //@ ensures forceFinish ==> (phase == .finished && completedActualSeconds == totalElapsedSeconds)
  //@ ensures (!forceFinish && \old(activePartIndex) + 1 < \old(plan).parts.count) ==> (activePartIndex == \old(activePartIndex) + 1 && phase == \old(phase))
  //@ ensures (!forceFinish && \old(activePartIndex) + 1 == \old(plan).parts.count) ==> (activePartIndex == \old(plan).parts.count && phase == .finished)
  public mutating func commitActivePart(forceFinish: Bool) -> PlaybackAlert? {
    let part = plan.parts[activePartIndex]
    let remainingCount = plan.parts.count - activePartIndex
    let budget = PacingEngine.effectivePartBudget(
      plannedSeconds: part.plannedSeconds,
      completedDriftSeconds: completedDriftSeconds,
      remainingPartCount: remainingCount,
      isCurrentPart: true,
      bonusSeconds: currentPartBonusSeconds,
      mode: plan.pacingMode
    )
    let actual = currentPartElapsedSeconds
    let built = PlaybackSession.makeCompletedRecord(part: part, budget: budget, actual: actual)
    let record = built.0
    let underTimeAlert = built.1

    var nextCompleted = completedParts
    nextCompleted.append(record)
    //@ assert Array(nextCompleted[0 ..< (nextCompleted.count - 1)]) == completedParts
    //@ assert PlaybackSession.sumCompletedActual(nextCompleted) == completedActualSeconds + actual
    //@ assert PlaybackSession.sumCompletedPlanned(nextCompleted) == completedPlannedSeconds + part.plannedSeconds
    //@ assert nextCompleted.allSatisfy { $0.isValid }
    let nextCompletedPlanned = completedPlannedSeconds + part.plannedSeconds
    let nextCompletedActual = completedActualSeconds + actual
    let nextIndex = forceFinish ? activePartIndex : (activePartIndex + 1)
    let nextPhase: PlaybackPhase = (forceFinish || nextIndex == plan.parts.count) ? .finished : phase
    self = PlaybackSession(
      plan: plan,
      totalPlannedSeconds: totalPlannedSeconds,
      talkWarnBeforeSeconds: talkWarnBeforeSeconds,
      phase: nextPhase,
      activePartIndex: nextIndex,
      completedParts: nextCompleted,
      completedPlannedSeconds: nextCompletedPlanned,
      completedActualSeconds: nextCompletedActual,
      currentPartElapsedSeconds: 0,
      currentPartBonusSeconds: 0,
      totalElapsedSeconds: totalElapsedSeconds,
      lastClockSeconds: lastClockSeconds,
      firedPartWrapUp: false,
      firedPartOvertime: false,
      firedTalkWrapUp: firedTalkWrapUp,
      firedTalkOvertime: firedTalkOvertime
    )
    return underTimeAlert
  }

  /// Advances from the active part to the next part (or `.finished` on the last part).
  /// Emits `.partUnderTime` if the speaker finished significantly early (`actual < minExpectedSeconds`).
  /// Strictly conserves `totalElapsedSeconds` across the transition.
  //@ contract Preserves validity, plan, and monotonic totalElapsedSeconds; on running/paused sessions commits the active part (incrementing completedParts, resetting currentPartElapsedSeconds to 0, advancing activePartIndex or transitioning to .finished on the last part); leaves idle/finished sessions unchanged with no alerts.
  //@ verify
  //@ requires isValid
  //@ requires nowSeconds >= 0
  //@ ensures isValid
  //@ ensures plan == \old(plan)
  //@ ensures totalElapsedSeconds >= \old(totalElapsedSeconds)
  //@ ensures (\old(phase) == .running || \old(phase) == .paused) ==> (completedParts.count == \old(completedParts.count) + 1 && currentPartElapsedSeconds == 0)
  //@ ensures ((\old(phase) == .running || \old(phase) == .paused) && \old(activePartIndex) + 1 < \old(plan).parts.count) ==> (activePartIndex == \old(activePartIndex) + 1 && phase == \old(phase))
  //@ ensures ((\old(phase) == .running || \old(phase) == .paused) && \old(activePartIndex) + 1 == \old(plan).parts.count) ==> (activePartIndex == \old(plan).parts.count && phase == .finished)
  //@ ensures (\old(phase) != .running && \old(phase) != .paused) ==> (self == \old(self) && \result.isEmpty)
  public mutating func advancePart(at nowSeconds: Int) -> [PlaybackAlert] {
    if phase != .running && phase != .paused {
      return []
    }
    var alerts: [PlaybackAlert] = []
    if phase == .running {
      alerts = tick(at: nowSeconds)
    }
    let underTimeAlert = commitActivePart(forceFinish: false)
    if let alert = underTimeAlert {
      alerts.append(alert)
    }
    return alerts
  }

  /// Undoes an accidental advance by returning to the previous part and folding any seconds
  /// spent on the accidental part back into the previous part so zero seconds are lost.
  //@ contract Preserves validity, plan, phase, and monotonic totalElapsedSeconds; leaves idle, finished, or part-0 sessions unchanged; when running or paused past part 0, decrements activePartIndex, pops the last completedPart, resets currentPartBonusSeconds to 0, and sets currentPartElapsedSeconds to the popped part's actualSeconds plus old currentPartElapsedSeconds plus any newly accrued elapsed seconds (0 when paused).
  //@ verify
  //@ requires isValid
  //@ requires nowSeconds >= 0
  //@ ensures isValid
  //@ ensures plan == \old(plan) && phase == \old(phase)
  //@ ensures totalElapsedSeconds >= \old(totalElapsedSeconds)
  //@ ensures \old(phase) == .paused ==> totalElapsedSeconds == \old(totalElapsedSeconds)
  //@ ensures ((\old(phase) != .running && \old(phase) != .paused) || \old(activePartIndex) <= 0) ==> self == \old(self)
  //@ ensures ((\old(phase) == .running || \old(phase) == .paused) && \old(activePartIndex) > 0) ==> (activePartIndex == \old(activePartIndex) - 1 && completedParts == Array(\old(completedParts)[0 ..< (\old(completedParts.count) - 1)]) && currentPartBonusSeconds == 0 && currentPartElapsedSeconds == \old(completedParts)[\old(completedParts.count) - 1].actualSeconds + \old(currentPartElapsedSeconds) + (totalElapsedSeconds - \old(totalElapsedSeconds)))
  public mutating func rewindPart(at nowSeconds: Int) {
    if (phase != .running && phase != .paused) || activePartIndex <= 0 {
      return
    }
    if phase == .running {
      let _ = tick(at: nowSeconds)
    }
    let oldCompleted = completedParts
    let prefix = Array(oldCompleted[0 ..< (oldCompleted.count - 1)])
    let previous = oldCompleted[oldCompleted.count - 1]
    //@ assert PlaybackSession.sumCompletedActual(oldCompleted) == PlaybackSession.sumCompletedActual(prefix) + previous.actualSeconds
    //@ assert PlaybackSession.sumCompletedPlanned(oldCompleted) == PlaybackSession.sumCompletedPlanned(prefix) + previous.plannedSeconds
    let prefixActual = PlaybackSession.sumCompletedActual(prefix)
    let prefixPlanned = PlaybackSession.sumCompletedPlanned(prefix)
    //@ assert prefixActual >= 0 && prefixPlanned >= 0
    //@ assert prefixPlanned <= prefix.count * TalkLimits.maxPartDurationSeconds
    completedParts = prefix
    activePartIndex -= 1
    completedPlannedSeconds = prefixPlanned
    completedActualSeconds = prefixActual
    currentPartElapsedSeconds = previous.actualSeconds + currentPartElapsedSeconds
    currentPartBonusSeconds = 0

    let part = plan.parts[activePartIndex]
    let remainingCount = plan.parts.count - activePartIndex
    let budget = PacingEngine.effectivePartBudget(
      plannedSeconds: part.plannedSeconds,
      completedDriftSeconds: completedDriftSeconds,
      remainingPartCount: remainingCount,
      isCurrentPart: true,
      bonusSeconds: 0,
      mode: plan.pacingMode
    )
    let status = PacingEngine.partPaceStatus(
      elapsedSeconds: currentPartElapsedSeconds,
      effectiveBudgetSeconds: budget,
      warnBeforeSeconds: part.warnBeforeSeconds
    )
    firedPartOvertime = (status == .overtime)
    firedPartWrapUp = (status == .wrapUp || status == .overtime)
  }

  /// Grants extra seconds to the active part (e.g., `+30s` live button) up to `maxBonusSeconds`.
  /// Re-arms `firedPartOvertime` if the extension moves the speaker strictly back under budget.
  //@ contract Preserves validity and totalElapsedSeconds; leaves idle/finished sessions unchanged; when running or paused adds extraSeconds to currentPartBonusSeconds capped at maxBonusSeconds and clears firedPartOvertime if currentPartElapsedSeconds falls strictly below the new effective budget.
  //@ verify
  //@ requires isValid
  //@ requires extraSeconds > 0 && extraSeconds <= TalkLimits.maxBonusSeconds
  //@ ensures isValid
  //@ ensures totalElapsedSeconds == \old(totalElapsedSeconds)
  //@ ensures (\old(phase) != .running && \old(phase) != .paused) ==> self == \old(self)
  //@ ensures (\old(phase) == .running || \old(phase) == .paused) ==> currentPartBonusSeconds == (\old(currentPartBonusSeconds) + extraSeconds <= TalkLimits.maxBonusSeconds ? \old(currentPartBonusSeconds) + extraSeconds : TalkLimits.maxBonusSeconds)
  //@ ensures ((\old(phase) == .running || \old(phase) == .paused) && currentPartEffectiveBudget() != nil && currentPartElapsedSeconds < currentPartEffectiveBudget()!) ==> !firedPartOvertime
  public mutating func extendCurrentPart(by extraSeconds: Int) {
    if phase != .running && phase != .paused {
      return
    }
    let remainingBonusRoom = TalkLimits.maxBonusSeconds - currentPartBonusSeconds
    let added = extraSeconds < remainingBonusRoom ? extraSeconds : remainingBonusRoom
    currentPartBonusSeconds += added

    let part = plan.parts[activePartIndex]
    let remainingCount = plan.parts.count - activePartIndex
    let newBudget = PacingEngine.effectivePartBudget(
      plannedSeconds: part.plannedSeconds,
      completedDriftSeconds: completedDriftSeconds,
      remainingPartCount: remainingCount,
      isCurrentPart: true,
      bonusSeconds: currentPartBonusSeconds,
      mode: plan.pacingMode
    )
    if currentPartElapsedSeconds < newBudget {
      firedPartOvertime = false
    }
  }

  /// Ends the talk early, recording the active part's elapsed time and transitioning to `.finished`.
  //@ contract Preserves validity; on running/paused sessions transitions to .finished with currentPartElapsedSeconds == 0 and completedActualSeconds == totalElapsedSeconds; leaves idle/finished sessions unchanged with no alerts.
  //@ verify
  //@ requires isValid
  //@ requires nowSeconds >= 0
  //@ ensures isValid
  //@ ensures (\old(phase) == .running || \old(phase) == .paused) ==> (phase == .finished && currentPartElapsedSeconds == 0 && completedActualSeconds == totalElapsedSeconds)
  //@ ensures (\old(phase) != .running && \old(phase) != .paused) ==> (self == \old(self) && \result.isEmpty)
  public mutating func finishEarly(at nowSeconds: Int) -> [PlaybackAlert] {
    if phase != .running && phase != .paused {
      return []
    }
    var alerts: [PlaybackAlert] = []
    if phase == .running {
      alerts = tick(at: nowSeconds)
    }
    let underTimeAlert = commitActivePart(forceFinish: true)
    if let alert = underTimeAlert {
      alerts.append(alert)
    }
    return alerts
  }

  /// Resets the session back to `.idle` for another rehearsal.
  //@ contract Resets a valid session back to a valid .idle state with totalElapsedSeconds == 0 and empty completedParts.
  //@ verify
  //@ requires isValid
  //@ ensures isValid
  //@ ensures phase == .idle && totalElapsedSeconds == 0 && completedParts.isEmpty
  public mutating func reset() {
    phase = .idle
    activePartIndex = 0
    completedParts = []
    completedPlannedSeconds = 0
    completedActualSeconds = 0
    currentPartElapsedSeconds = 0
    currentPartBonusSeconds = 0
    totalElapsedSeconds = 0
    lastClockSeconds = 0
    firedPartWrapUp = false
    firedPartOvertime = false
    firedTalkWrapUp = false
    firedTalkOvertime = false
  }
}
