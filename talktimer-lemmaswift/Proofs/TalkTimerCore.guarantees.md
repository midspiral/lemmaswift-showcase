# Guarantees: TalkTimerCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **40** verified contracts: 40 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `EditHistory.make` | Creates a valid EditHistory with current == initial, empty past and future stacks, and maxDepth clamped into HistoryLimits.minDepth...HistoryLimits.maxDepth. | ✅ confirmed |
| `EditHistory.record` | Preserves validity and maxDepth; leaves self unchanged if nextState == current, otherwise sets current to nextState, clears future, and pushes old current onto past (appending without dropping entries when past had room). | ✅ confirmed |
| `EditHistory.undo` | Preserves validity and maxDepth; returns false without changing self when past is empty, otherwise returns true, pops the last past state into current, and pushes old current onto future (without dropping entries when future had room). | ✅ confirmed |
| `EditHistory.redo` | Preserves validity and maxDepth; returns false without changing self when future is empty, otherwise returns true, pops the last future state into current, and pushes old current onto past (without dropping entries when past had room). | ✅ confirmed |
| `PacingEngine.effectivePartBudget` | Bounds contract for effectivePartBudget: given valid bounded inputs, returns a budget in minPartDurationSeconds...(maxPartCount * maxPartDurationSeconds + maxBonusSeconds). | ✅ confirmed |
| `PacingEngine.partRemainingSeconds` | Returns effectiveBudgetSeconds - elapsedSeconds for bounded elapsed and effective budget values. | ✅ confirmed |
| `PacingEngine.partPaceStatus` | Classifies elapsedSeconds into .overtime (>= effectiveBudgetSeconds), .wrapUp (within the clamped warnBeforeSeconds window before effectiveBudgetSeconds), or .onTrack (strictly earlier). | ✅ confirmed |
| `PacingEngine.completionVerdict` | Classifies actualSeconds as .underTime iff actualSeconds < minExpectedSeconds, .overTime iff actualSeconds >= minExpectedSeconds and > effectiveBudgetSeconds, and .onTarget otherwise. | ✅ confirmed |
| `PacingEngine.liveProjectedDrift` | Computes live projected drift as completedDriftSeconds plus max(0, currentElapsedSeconds - currentPlannedSeconds), always >= completedDriftSeconds. | ✅ confirmed |
| `PacingEngine.schedulePaceStatus` | Classifies liveDriftSeconds against toleranceSeconds as .ahead(-liveDriftSeconds) when < -tolerance, .behind(liveDriftSeconds) when > tolerance, and .onSchedule when within [-tolerance, +tolerance]. | ✅ confirmed |
| `PacingEngine.projectedTotalSeconds` | Projects total talk duration as totalPlannedSeconds plus liveProjectedDrift, guaranteed to be at least completedActualSeconds + currentElapsedSeconds. | ✅ confirmed |
| `PlaybackSession.make` | Creates a valid PlaybackSession in .idle phase with totalElapsedSeconds == 0 for a valid TalkPlan. | ✅ confirmed |
| `PlaybackSession.currentPartEffectiveBudget` | On a valid session, returns nil when phase is .finished and a non-nil effective part budget otherwise. | ✅ confirmed |
| `PlaybackSession.currentProjectedTotalSeconds` | On a valid session, returns totalElapsedSeconds when finished or when planned duration would exceed totalPlannedSeconds, and PacingEngine.projectedTotalSeconds otherwise; always >= totalElapsedSeconds. | ✅ confirmed |
| `PlaybackSession.start` | Preserves validity; transitions .idle to .running with lastClockSeconds == nowSeconds and totalElapsedSeconds == 0, and leaves non-idle sessions unchanged. | ✅ confirmed |
| `PlaybackSession.tick` | Advances a valid session at non-negative nowSeconds preserving validity, plan, phase, activePartIndex, and completed-part state while monotonically advancing totalElapsedSeconds, emitting at most 2 alerts, doing nothing when not .running, and never re-firing an already latched part/talk alert. | ✅ confirmed |
| `PlaybackSession.pause` | Preserves validity; transitions a .running session to .paused while preserving plan, activePartIndex, and completedParts, advancing totalElapsedSeconds monotonically, and returning at most 2 alerts; leaves non-running sessions unchanged with no alerts. | ✅ confirmed |
| `PlaybackSession.resume` | Preserves validity, totalElapsedSeconds, and currentPartElapsedSeconds; transitions .paused to .running with lastClockSeconds == nowSeconds, and leaves non-paused sessions unchanged. | ✅ confirmed |
| `PlaybackSession.makeCompletedRecord` | Builds a valid CompletedPartRecord with part.id, part.title, part.plannedSeconds, budget, actual, and completionVerdict, plus .partUnderTime when actual < part.minExpectedSeconds or nil otherwise. | ✅ confirmed |
| `PlaybackSession.commitActivePart` | On a running or paused valid session, commits the active part (preserving validity, plan, totalElapsedSeconds, and prior completedParts, appending a record for plan.parts[old(activePartIndex)] with old(currentPartElapsedSeconds), resetting currentPartElapsedSeconds to 0) and either finishes when forceFinish or on the last part, or advances activePartIndex by 1 keeping the same phase. | ✅ confirmed |
| `PlaybackSession.advancePart` | Preserves validity, plan, and monotonic totalElapsedSeconds; on running/paused sessions commits the active part (incrementing completedParts, resetting currentPartElapsedSeconds to 0, advancing activePartIndex or transitioning to .finished on the last part); leaves idle/finished sessions unchanged with no alerts. | ✅ confirmed |
| `PlaybackSession.rewindPart` | Preserves validity, plan, phase, and monotonic totalElapsedSeconds; leaves idle, finished, or part-0 sessions unchanged; when running or paused past part 0, decrements activePartIndex, pops the last completedPart, resets currentPartBonusSeconds to 0, and sets currentPartElapsedSeconds to the popped part's actualSeconds plus old currentPartElapsedSeconds plus any newly accrued elapsed seconds (0 when paused). | ✅ confirmed |
| `PlaybackSession.extendCurrentPart` | Preserves validity and totalElapsedSeconds; leaves idle/finished sessions unchanged; when running or paused adds extraSeconds to currentPartBonusSeconds capped at maxBonusSeconds and clears firedPartOvertime if currentPartElapsedSeconds falls strictly below the new effective budget. | ✅ confirmed |
| `PlaybackSession.finishEarly` | Preserves validity; on running/paused sessions transitions to .finished with currentPartElapsedSeconds == 0 and completedActualSeconds == totalElapsedSeconds; leaves idle/finished sessions unchanged with no alerts. | ✅ confirmed |
| `PlaybackSession.reset` | Resets a valid session back to a valid .idle state with totalElapsedSeconds == 0 and empty completedParts. | ✅ confirmed |
| `TalkEditor.appendPart` | Appends part to the end of a valid plan with distinct part IDs, preserving validity, prior parts, and UUID uniqueness; throws invalidDuration if !part.isValid, tooManyParts when full, or duplicatePartId on ID collision. | ✅ confirmed |
| `TalkEditor.updatePart` | Replaces the part at in-bounds index in a valid plan while preserving validity, untouched parts, and distinct part IDs; throws indexOutOfBounds, invalidDuration, or duplicatePartId on invalid input. | ✅ confirmed |
| `TalkEditor.removePart` | Removes the part at in-bounds index from a valid plan, preserving validity, remaining parts' relative order, and distinct part IDs; throws indexOutOfBounds when index is out of range or emptyPartList when the plan has only one part. | ✅ confirmed |
| `TalkEditor.swapAdjacent` | Swaps parts[index] and parts[index + 1] while leaving all other indices unchanged, returning a same-length valid multiset permutation with pairwise distinct IDs. | ✅ confirmed |
| `TalkEditor.movePart` | Moves the part from sourceIndex to destinationIndex in a valid plan, returning a valid plan whose parts are a multiset permutation with the moved part at destinationIndex and distinct IDs; throws indexOutOfBounds if and only if either index is out of range. | ✅ confirmed |
| `TalkEditor.syncTargetsToActuals` | Updates each part's plannedSeconds (clamped from records[k].actualSeconds into minPartDurationSeconds...maxPartDurationSeconds) and clamped warning thresholds while preserving part count, order of part IDs, and distinct IDs; throws invalidActualsCount if and only if records.count != plan.parts.count. | ✅ confirmed |
| `TalkPart.defaultMinExpected` | For a valid plannedSeconds in minPartDurationSeconds...maxPartDurationSeconds, returns (plannedSeconds * 3) / 4 when plannedSeconds >= 20 and 0 otherwise, bounded in 0...plannedSeconds. | ✅ confirmed |
| `TalkPart.defaultWarnBefore` | For a valid plannedSeconds, returns min(plannedSeconds / 4, 30), bounded in 0...min(30, plannedSeconds). | ✅ confirmed |
| `TalkPart.clampedThresholds` | Clamps warnBeforeSeconds into 0...plannedSeconds and then clamps minExpectedSeconds into 0...(plannedSeconds - clampedWarn), returning (clampedMin, clampedWarn) with both non-negative and summing to at most plannedSeconds. | ✅ confirmed |
| `TalkPart.make` | Constructs a valid TalkPart preserving all provided fields when plannedSeconds and thresholds are in valid range; throws invalidDuration when plannedSeconds is out of range, or invalidThresholds when thresholds are negative or sum past plannedSeconds. | ✅ confirmed |
| `TalkPart.makeWithDefaults` | Constructs a valid TalkPart preserving id, title, notes, plannedSeconds, and accent with defaultMinExpected and defaultWarnBefore thresholds when plannedSeconds is in range, or throws invalidDuration otherwise. | ✅ confirmed |
| `TalkPlan.hasDistinctPartIds` | Returns true if and only if all part IDs in parts (count <= maxPartCount) are pairwise distinct. | ✅ confirmed |
| `TalkPlan.make` | Constructs a valid TalkPlan preserving all provided fields with pairwise distinct part IDs, throwing emptyPartList, tooManyParts, invalidDuration, duplicatePartId, invalidTargetSlot, or invalidTolerance on the corresponding validation failure. | ✅ confirmed |
| `TalkPlan.sumPlannedPrefix` | Sums plannedSeconds of the first count valid parts cleanly without overflow, equaling plannedPrefixSpec(parts, count: count) and bounded in (count * minPartDurationSeconds)...(count * maxPartDurationSeconds). | ✅ confirmed |
| `TalkPlan.totalPlannedSeconds` | Returns the total planned duration in seconds across all parts of a valid TalkPlan, equaling plannedPrefixSpec(parts, count: parts.count) and bounded within (parts.count * minPartDurationSeconds)...(parts.count * maxPartDurationSeconds). | ✅ confirmed |

## Confirmed Guarantees

**Creates a valid EditHistory with current == initial, empty past and future stacks, and maxDepth clamped into HistoryLimits.minDepth...HistoryLimits.maxDepth.** — `EditHistory.make`
```swift
public static func make(initial: State, maxDepth: Int) -> EditHistory<State>
  ensures \result.isValid
  ensures \result.current == initial
  ensures \result.past.isEmpty && \result.future.isEmpty
  ensures maxDepth < HistoryLimits.minDepth ==> \result.maxDepth == HistoryLimits.minDepth
  ensures maxDepth > HistoryLimits.maxDepth ==> \result.maxDepth == HistoryLimits.maxDepth
  ensures (HistoryLimits.minDepth <= maxDepth && maxDepth <= HistoryLimits.maxDepth) ==> \result.maxDepth == maxDepth
```
- Back-translation: Creating a history from any initial state and depth gives a valid, empty history at that state, with the depth clamped to the allowed limits.

**Preserves validity and maxDepth; leaves self unchanged if nextState == current, otherwise sets current to nextState, clears future, and pushes old current onto past (appending without dropping entries when past had room).** — `EditHistory.record`
```swift
public mutating func record(_ nextState: State)
  requires isValid
  ensures isValid
  ensures maxDepth == \old(maxDepth)
  ensures nextState == \old(current) ==> self == \old(self)
  ensures nextState != \old(current) ==> (current == nextState && future.isEmpty && !past.isEmpty && past[past.count - 1] == \old(current))
  ensures (nextState != \old(current) && \old(past).count < maxDepth) ==> (past.count == \old(past).count + 1 && Array(past[0 ..< \old(past).count]) == \old(past))
```
- Back-translation: Recording a different state makes it current, pushes the old current onto past and clears future. Recording an equal state does nothing. Flag: when past already holds maxDepth or more entries, the contract fixes only its last element. It says nothing about its length or which older entries are kept, beyond what isValid may impose.

**Preserves validity and maxDepth; returns false without changing self when past is empty, otherwise returns true, pops the last past state into current, and pushes old current onto future (without dropping entries when future had room).** — `EditHistory.undo`
```swift
public mutating func undo() -> Bool
  requires isValid
  ensures isValid
  ensures maxDepth == \old(maxDepth)
  ensures \old(past).isEmpty ==> (!\result && self == \old(self))
  ensures !\old(past).isEmpty ==> (\result && current == \old(past)[\old(past).count - 1] && past == Array(\old(past)[0 ..< (\old(past).count - 1)]) && !future.isEmpty && future[future.count - 1] == \old(current))
  ensures (!\old(past).isEmpty && \old(future).count < maxDepth) ==> (future.count == \old(future).count + 1 && Array(future[0 ..< \old(future).count]) == \old(future))
```
- Back-translation: Undo moves one step back and saves the old current state at the end of future. It does nothing and returns false when there is no past. Flag: if future was already at or above maxDepth, its length and older entries are not specified here.

**Preserves validity and maxDepth; returns false without changing self when future is empty, otherwise returns true, pops the last future state into current, and pushes old current onto past (without dropping entries when past had room).** — `EditHistory.redo`
```swift
public mutating func redo() -> Bool
  requires isValid
  ensures isValid
  ensures maxDepth == \old(maxDepth)
  ensures \old(future).isEmpty ==> (!\result && self == \old(self))
  ensures !\old(future).isEmpty ==> (\result && current == \old(future)[\old(future).count - 1] && future == Array(\old(future)[0 ..< (\old(future).count - 1)]) && !past.isEmpty && past[past.count - 1] == \old(current))
  ensures (!\old(future).isEmpty && \old(past).count < maxDepth) ==> (past.count == \old(past).count + 1 && Array(past[0 ..< \old(past).count]) == \old(past))
```
- Back-translation: Redo moves one step forward and saves the old current state at the end of past. It does nothing and returns false when there is no future. Flag: if past was already at or above maxDepth, its length and older entries are not specified here.

**Bounds contract for effectivePartBudget: given valid bounded inputs, returns a budget in minPartDurationSeconds...(maxPartCount * maxPartDurationSeconds + maxBonusSeconds).** — `PacingEngine.effectivePartBudget`
```swift
public static func effectivePartBudget(
    plannedSeconds: Int,
    completedDriftSeconds: Int,
    remainingPartCount: Int,
    isCurrentPart: Bool,
    bonusSeconds: Int,
    mode: PacingMode
  ) -> Int
  requires plannedSeconds >= TalkLimits.minPartDurationSeconds
  requires plannedSeconds <= TalkLimits.maxPartDurationSeconds
  requires remainingPartCount >= 1 && remainingPartCount <= TalkLimits.maxPartCount
  requires completedDriftSeconds >= -(TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds)
  requires completedDriftSeconds <= TalkLimits.maxElapsedSeconds
  requires bonusSeconds >= 0 && bonusSeconds <= TalkLimits.maxBonusSeconds
  ensures \result >= TalkLimits.minPartDurationSeconds
  ensures \result <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
```
- Back-translation: The effective budget stays within fixed global bounds. Flag: nothing relates the result to plannedSeconds, drift, remaining count, isCurrentPart, bonus or mode. Any constant in range would satisfy this contract.

**Returns effectiveBudgetSeconds - elapsedSeconds for bounded elapsed and effective budget values.** — `PacingEngine.partRemainingSeconds`
```swift
public static func partRemainingSeconds(
    elapsedSeconds: Int,
    effectiveBudgetSeconds: Int
  ) -> Int
  requires elapsedSeconds >= 0 && elapsedSeconds <= TalkLimits.maxElapsedSeconds
  requires effectiveBudgetSeconds >= TalkLimits.minPartDurationSeconds
  requires effectiveBudgetSeconds <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
  ensures \result == effectiveBudgetSeconds - elapsedSeconds
```
- Back-translation: Remaining time is the budget minus the elapsed time, and may be negative. The contract fully determines the output but essentially restates the function's definition.

**Classifies elapsedSeconds into .overtime (>= effectiveBudgetSeconds), .wrapUp (within the clamped warnBeforeSeconds window before effectiveBudgetSeconds), or .onTrack (strictly earlier).** — `PacingEngine.partPaceStatus`
```swift
public static func partPaceStatus(
    elapsedSeconds: Int,
    effectiveBudgetSeconds: Int,
    warnBeforeSeconds: Int
  ) -> PartPaceStatus
  requires elapsedSeconds >= 0 && elapsedSeconds <= TalkLimits.maxElapsedSeconds
  requires effectiveBudgetSeconds >= TalkLimits.minPartDurationSeconds
  requires effectiveBudgetSeconds <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
  requires warnBeforeSeconds >= 0 && warnBeforeSeconds <= TalkLimits.maxPartDurationSeconds
  ensures (\result == .overtime) <==> (elapsedSeconds >= effectiveBudgetSeconds)
  ensures (\result == .wrapUp) <==> (elapsedSeconds < effectiveBudgetSeconds && elapsedSeconds >= effectiveBudgetSeconds - (warnBeforeSeconds < effectiveBudgetSeconds ? warnBeforeSeconds : effectiveBudgetSeconds))
  ensures (\result == .onTrack) <==> (elapsedSeconds < effectiveBudgetSeconds - (warnBeforeSeconds < effectiveBudgetSeconds ? warnBeforeSeconds : effectiveBudgetSeconds))
```
- Back-translation: The pace status is fully determined by three non-overlapping time ranges that cover all in-range elapsed values. Reaching the budget exactly counts as overtime.

**Classifies actualSeconds as .underTime iff actualSeconds < minExpectedSeconds, .overTime iff actualSeconds >= minExpectedSeconds and > effectiveBudgetSeconds, and .onTarget otherwise.** — `PacingEngine.completionVerdict`
```swift
public static func completionVerdict(
    actualSeconds: Int,
    minExpectedSeconds: Int,
    effectiveBudgetSeconds: Int
  ) -> PartCompletionVerdict
  requires actualSeconds >= 0 && actualSeconds <= TalkLimits.maxElapsedSeconds
  requires minExpectedSeconds >= 0 && minExpectedSeconds <= TalkLimits.maxPartDurationSeconds
  requires effectiveBudgetSeconds >= TalkLimits.minPartDurationSeconds
  requires effectiveBudgetSeconds <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
  ensures (\result == .underTime) <==> (actualSeconds < minExpectedSeconds)
  ensures (\result == .overTime) <==> (actualSeconds >= minExpectedSeconds && actualSeconds > effectiveBudgetSeconds)
```
- Back-translation: Under-time takes priority over over-time. Finishing exactly at the budget is not over-time. Every other input yields some verdict other than these two, and the contract does not name it.

**Computes live projected drift as completedDriftSeconds plus max(0, currentElapsedSeconds - currentPlannedSeconds), always >= completedDriftSeconds.** — `PacingEngine.liveProjectedDrift`
```swift
public static func liveProjectedDrift(
    completedDriftSeconds: Int,
    currentElapsedSeconds: Int,
    currentPlannedSeconds: Int
  ) -> Int
  requires completedDriftSeconds >= -(TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds)
  requires completedDriftSeconds <= TalkLimits.maxElapsedSeconds
  requires currentElapsedSeconds >= 0 && currentElapsedSeconds <= TalkLimits.maxElapsedSeconds
  requires currentPlannedSeconds >= TalkLimits.minPartDurationSeconds
  requires currentPlannedSeconds <= TalkLimits.maxPartDurationSeconds
  ensures \result >= completedDriftSeconds
  ensures \result == completedDriftSeconds + (currentElapsedSeconds > currentPlannedSeconds ? currentElapsedSeconds - currentPlannedSeconds : 0)
```
- Back-translation: Live drift is the completed drift plus only the current part's overrun. Being under plan on the current part does not reduce it. The lower-bound clause follows from the equality.

**Classifies liveDriftSeconds against toleranceSeconds as .ahead(-liveDriftSeconds) when < -tolerance, .behind(liveDriftSeconds) when > tolerance, and .onSchedule when within [-tolerance, +tolerance].** — `PacingEngine.schedulePaceStatus`
```swift
public static func schedulePaceStatus(
    liveDriftSeconds: Int,
    toleranceSeconds: Int
  ) -> SchedulePaceStatus
  requires liveDriftSeconds >= -(TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds)
  requires liveDriftSeconds <= 2 * TalkLimits.maxElapsedSeconds
  requires toleranceSeconds >= 0 && toleranceSeconds <= TalkLimits.maxToleranceSeconds
  ensures switch \result { case .ahead(let s): s == -liveDriftSeconds && s > toleranceSeconds; case .behind(let s): s == liveDriftSeconds && s > toleranceSeconds; case .onSchedule: liveDriftSeconds >= -toleranceSeconds && liveDriftSeconds <= toleranceSeconds }
```
- Back-translation: The schedule status classifies drift as ahead, behind or on schedule against a symmetric, inclusive tolerance, reporting the magnitude as s. Since the three conditions are mutually exclusive, this determines the result.

**Projects total talk duration as totalPlannedSeconds plus liveProjectedDrift, guaranteed to be at least completedActualSeconds + currentElapsedSeconds.** — `PacingEngine.projectedTotalSeconds`
```swift
public static func projectedTotalSeconds(
    totalPlannedSeconds: Int,
    completedPlannedSeconds: Int,
    completedActualSeconds: Int,
    currentElapsedSeconds: Int,
    currentPlannedSeconds: Int
  ) -> Int
  requires totalPlannedSeconds >= TalkLimits.minPartDurationSeconds
  requires totalPlannedSeconds <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds
  requires completedPlannedSeconds >= 0 && completedPlannedSeconds <= totalPlannedSeconds
  requires completedActualSeconds >= 0 && completedActualSeconds <= TalkLimits.maxElapsedSeconds
  requires currentElapsedSeconds >= 0 && currentElapsedSeconds <= TalkLimits.maxElapsedSeconds
  requires currentPlannedSeconds >= TalkLimits.minPartDurationSeconds
  requires currentPlannedSeconds <= TalkLimits.maxPartDurationSeconds
  requires completedPlannedSeconds + currentPlannedSeconds <= totalPlannedSeconds
  ensures \result >= completedActualSeconds + currentElapsedSeconds
  ensures \result == totalPlannedSeconds + PacingEngine.liveProjectedDrift(completedDriftSeconds: completedActualSeconds - completedPlannedSeconds, currentElapsedSeconds: currentElapsedSeconds, currentPlannedSeconds: currentPlannedSeconds)
```
- Back-translation: The projected total is the planned total adjusted by the completed drift and any current overrun. It is never less than the time already spent.

**Creates a valid PlaybackSession in .idle phase with totalElapsedSeconds == 0 for a valid TalkPlan.** — `PlaybackSession.make`
```swift
public static func make(plan: TalkPlan, talkWarnBeforeSeconds: Int) -> PlaybackSession
  requires plan.isValid
  ensures \result.isValid
  ensures \result.phase == .idle
  ensures \result.totalElapsedSeconds == 0
```
- Back-translation: A new session is valid, idle and has no elapsed time. Flag: nothing says the session holds the given plan, starts at part 0, has no completed parts, or uses talkWarnBeforeSeconds, which is also unconstrained.

**On a valid session, returns nil when phase is .finished and a non-nil effective part budget otherwise.** — `PlaybackSession.currentPartEffectiveBudget`
```swift
public func currentPartEffectiveBudget() -> Int?
  requires isValid
  ensures phase == .finished ==> \result == nil
  ensures phase != .finished ==> \result != nil
```
- Back-translation: A current budget exists exactly when the session is not finished. Flag: the value of the budget is not constrained at all.

**On a valid session, returns totalElapsedSeconds when finished or when planned duration would exceed totalPlannedSeconds, and PacingEngine.projectedTotalSeconds otherwise; always >= totalElapsedSeconds.** — `PlaybackSession.currentProjectedTotalSeconds`
```swift
public func currentProjectedTotalSeconds() -> Int
  requires isValid
  ensures \result >= totalElapsedSeconds
  ensures (phase == .finished || completedPlannedSeconds + plan.parts[activePartIndex].plannedSeconds > totalPlannedSeconds) ==> \result == totalElapsedSeconds
  ensures (phase != .finished && completedPlannedSeconds + plan.parts[activePartIndex].plannedSeconds <= totalPlannedSeconds) ==> \result == PacingEngine.projectedTotalSeconds(totalPlannedSeconds: totalPlannedSeconds, completedPlannedSeconds: completedPlannedSeconds, completedActualSeconds: completedActualSeconds, currentElapsedSeconds: currentPartElapsedSeconds, currentPlannedSeconds: plan.parts[activePartIndex].plannedSeconds)
```
- Back-translation: The projected total is the elapsed time in the finished or inconsistent-totals case, and otherwise the pacing engine's projection. It is never below the elapsed time.

**Preserves validity; transitions .idle to .running with lastClockSeconds == nowSeconds and totalElapsedSeconds == 0, and leaves non-idle sessions unchanged.** — `PlaybackSession.start`
```swift
public mutating func start(at nowSeconds: Int)
  requires isValid
  requires nowSeconds >= 0
  ensures isValid
  ensures \old(phase) == .idle ==> (phase == .running && lastClockSeconds == nowSeconds && totalElapsedSeconds == 0)
  ensures \old(phase) != .idle ==> self == \old(self)
```
- Back-translation: Start moves an idle session to running with its clock anchored at now and has no effect otherwise. For the idle case, other fields such as the plan and active part are not stated to be preserved.

**Advances a valid session at non-negative nowSeconds preserving validity, plan, phase, activePartIndex, and completed-part state while monotonically advancing totalElapsedSeconds, emitting at most 2 alerts, doing nothing when not .running, and never re-firing an already latched part/talk alert.** — `PlaybackSession.tick`
```swift
public mutating func tick(at nowSeconds: Int) -> [PlaybackAlert]
  requires isValid
  requires nowSeconds >= 0
  ensures isValid
  ensures plan == \old(plan)
  ensures phase == \old(phase)
  ensures activePartIndex == \old(activePartIndex)
  ensures completedParts == \old(completedParts)
  ensures completedPlannedSeconds == \old(completedPlannedSeconds)
  ensures completedActualSeconds == \old(completedActualSeconds)
  ensures totalElapsedSeconds >= \old(totalElapsedSeconds)
  ensures \result.count <= 2
  ensures \old(phase) != .running ==> (self == \old(self) && \result.isEmpty)
  ensures \old(firedPartWrapUp) ==> (firedPartWrapUp && \result.allSatisfy { !PlaybackSession.isPartWrapUpAlert($0) })
  ensures \old(firedPartOvertime) ==> (firedPartOvertime && \result.allSatisfy { !PlaybackSession.isPartOvertimeAlert($0) })
  ensures \old(firedTalkWrapUp) ==> (firedTalkWrapUp && \result.allSatisfy { !PlaybackSession.isTalkWrapUpAlert($0) })
  ensures \old(firedTalkOvertime) ==> (firedTalkOvertime && \result.allSatisfy { !PlaybackSession.isTalkOvertimeAlert($0) })
```
- Back-translation: A tick preserves the session's structure, never decreases elapsed time and never repeats an alert whose flag is already set. Flag: nothing says how much time advances, how current-part elapsed time changes, when any alert must fire, or that firing an alert sets its flag.

**Preserves validity; transitions a .running session to .paused while preserving plan, activePartIndex, and completedParts, advancing totalElapsedSeconds monotonically, and returning at most 2 alerts; leaves non-running sessions unchanged with no alerts.** — `PlaybackSession.pause`
```swift
public mutating func pause(at nowSeconds: Int) -> [PlaybackAlert]
  requires isValid
  requires nowSeconds >= 0
  ensures isValid
  ensures \old(phase) == .running ==> (phase == .paused && plan == \old(plan) && activePartIndex == \old(activePartIndex) && completedParts == \old(completedParts) && totalElapsedSeconds >= \old(totalElapsedSeconds) && \result.count <= 2)
  ensures \old(phase) != .running ==> (self == \old(self) && \result.isEmpty)
```
- Back-translation: Pausing a running session makes it paused while keeping its position and history. It has no effect in other phases. The amount of time accrued by the pause call is not specified.

**Preserves validity, totalElapsedSeconds, and currentPartElapsedSeconds; transitions .paused to .running with lastClockSeconds == nowSeconds, and leaves non-paused sessions unchanged.** — `PlaybackSession.resume`
```swift
public mutating func resume(at nowSeconds: Int)
  requires isValid
  requires nowSeconds >= 0
  ensures isValid
  ensures totalElapsedSeconds == \old(totalElapsedSeconds)
  ensures currentPartElapsedSeconds == \old(currentPartElapsedSeconds)
  ensures \old(phase) == .paused ==> (phase == .running && lastClockSeconds == nowSeconds)
  ensures \old(phase) != .paused ==> self == \old(self)
```
- Back-translation: Resume restarts a paused session from now without counting the paused interval. It has no effect in other phases. Other fields are not stated to be preserved in the paused case.

**Builds a valid CompletedPartRecord with part.id, part.title, part.plannedSeconds, budget, actual, and completionVerdict, plus .partUnderTime when actual < part.minExpectedSeconds or nil otherwise.** — `PlaybackSession.makeCompletedRecord`
```swift
public static func makeCompletedRecord(
    part: TalkPart,
    budget: Int,
    actual: Int
  ) -> (CompletedPartRecord, PlaybackAlert?)
  requires part.isValid
  requires budget >= TalkLimits.minPartDurationSeconds
  requires budget <= TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds + TalkLimits.maxBonusSeconds
  requires actual >= 0 && actual <= TalkLimits.maxElapsedSeconds
  ensures \result.0.isValid
  ensures \result.0.id == part.id && \result.0.title == part.title
  ensures \result.0.plannedSeconds == part.plannedSeconds
  ensures \result.0.effectiveTargetSeconds == budget
  ensures \result.0.actualSeconds == actual
  ensures \result.0.verdict == PacingEngine.completionVerdict(actualSeconds: actual, minExpectedSeconds: part.minExpectedSeconds, effectiveBudgetSeconds: budget)
  ensures actual < part.minExpectedSeconds ==> \result.1 == .partUnderTime(partId: part.id, shortBySeconds: part.minExpectedSeconds - actual)
  ensures actual >= part.minExpectedSeconds ==> \result.1 == nil
```
- Back-translation: The completed record faithfully reflects the part, budget and actual time, and an under-time alert is produced exactly when the part fell short of its minimum.

**On a running or paused valid session, commits the active part (preserving validity, plan, totalElapsedSeconds, and prior completedParts, appending a record for plan.parts[old(activePartIndex)] with old(currentPartElapsedSeconds), resetting currentPartElapsedSeconds to 0) and either finishes when forceFinish or on the last part, or advances activePartIndex by 1 keeping the same phase.** — `PlaybackSession.commitActivePart`
```swift
public mutating func commitActivePart(forceFinish: Bool) -> PlaybackAlert?
  requires isValid
  requires phase == .running || phase == .paused
  ensures isValid
  ensures plan == \old(plan)
  ensures totalElapsedSeconds == \old(totalElapsedSeconds)
  ensures completedParts.count == \old(completedParts.count) + 1
  ensures Array(completedParts[0 ..< \old(completedParts.count)]) == \old(completedParts)
  ensures completedParts[\old(completedParts.count)].id == \old(plan).parts[\old(activePartIndex)].id && completedParts[\old(completedParts.count)].actualSeconds == \old(currentPartElapsedSeconds)
  ensures currentPartElapsedSeconds == 0
  ensures forceFinish ==> (phase == .finished && completedActualSeconds == totalElapsedSeconds)
  ensures (!forceFinish && \old(activePartIndex) + 1 < \old(plan).parts.count) ==> (activePartIndex == \old(activePartIndex) + 1 && phase == \old(phase))
  ensures (!forceFinish && \old(activePartIndex) + 1 == \old(plan).parts.count) ==> (activePartIndex == \old(plan).parts.count && phase == .finished)
```
- Back-translation: Committing records the active part and then either advances or finishes the session. Flag: the returned alert is unconstrained, and the active index under forceFinish is not specified.

**Preserves validity, plan, and monotonic totalElapsedSeconds; on running/paused sessions commits the active part (incrementing completedParts, resetting currentPartElapsedSeconds to 0, advancing activePartIndex or transitioning to .finished on the last part); leaves idle/finished sessions unchanged with no alerts.** — `PlaybackSession.advancePart`
```swift
public mutating func advancePart(at nowSeconds: Int) -> [PlaybackAlert]
  requires isValid
  requires nowSeconds >= 0
  ensures isValid
  ensures plan == \old(plan)
  ensures totalElapsedSeconds >= \old(totalElapsedSeconds)
  ensures (\old(phase) == .running || \old(phase) == .paused) ==> (completedParts.count == \old(completedParts.count) + 1 && currentPartElapsedSeconds == 0)
  ensures ((\old(phase) == .running || \old(phase) == .paused) && \old(activePartIndex) + 1 < \old(plan).parts.count) ==> (activePartIndex == \old(activePartIndex) + 1 && phase == \old(phase))
  ensures ((\old(phase) == .running || \old(phase) == .paused) && \old(activePartIndex) + 1 == \old(plan).parts.count) ==> (activePartIndex == \old(plan).parts.count && phase == .finished)
  ensures (\old(phase) != .running && \old(phase) != .paused) ==> (self == \old(self) && \result.isEmpty)
```
- Back-translation: Advancing moves to the next part, or finishes after the last one, and does nothing when idle or finished. Flag: only the count of completed records is constrained. The contract does not say earlier records are preserved or what the new record contains, and alerts in the active case are unconstrained.

**Preserves validity, plan, phase, and monotonic totalElapsedSeconds; leaves idle, finished, or part-0 sessions unchanged; when running or paused past part 0, decrements activePartIndex, pops the last completedPart, resets currentPartBonusSeconds to 0, and sets currentPartElapsedSeconds to the popped part's actualSeconds plus old currentPartElapsedSeconds plus any newly accrued elapsed seconds (0 when paused).** — `PlaybackSession.rewindPart`
```swift
public mutating func rewindPart(at nowSeconds: Int)
  requires isValid
  requires nowSeconds >= 0
  ensures isValid
  ensures plan == \old(plan) && phase == \old(phase)
  ensures totalElapsedSeconds >= \old(totalElapsedSeconds)
  ensures \old(phase) == .paused ==> totalElapsedSeconds == \old(totalElapsedSeconds)
  ensures ((\old(phase) != .running && \old(phase) != .paused) || \old(activePartIndex) <= 0) ==> self == \old(self)
  ensures ((\old(phase) == .running || \old(phase) == .paused) && \old(activePartIndex) > 0) ==> (activePartIndex == \old(activePartIndex) - 1 && completedParts == Array(\old(completedParts)[0 ..< (\old(completedParts.count) - 1)]) && currentPartBonusSeconds == 0 && currentPartElapsedSeconds == \old(completedParts)[\old(completedParts.count) - 1].actualSeconds + \old(currentPartElapsedSeconds) + (totalElapsedSeconds - \old(totalElapsedSeconds)))
```
- Back-translation: Rewind reopens the previous part and merges its recorded time with the current part's time. Note that the 'nothing changes' clause also covers a running session at index 0, so even time is not accrued there.

**Preserves validity and totalElapsedSeconds; leaves idle/finished sessions unchanged; when running or paused adds extraSeconds to currentPartBonusSeconds capped at maxBonusSeconds and clears firedPartOvertime if currentPartElapsedSeconds falls strictly below the new effective budget.** — `PlaybackSession.extendCurrentPart`
```swift
public mutating func extendCurrentPart(by extraSeconds: Int)
  requires isValid
  requires extraSeconds > 0 && extraSeconds <= TalkLimits.maxBonusSeconds
  ensures isValid
  ensures totalElapsedSeconds == \old(totalElapsedSeconds)
  ensures (\old(phase) != .running && \old(phase) != .paused) ==> self == \old(self)
  ensures (\old(phase) == .running || \old(phase) == .paused) ==> currentPartBonusSeconds == (\old(currentPartBonusSeconds) + extraSeconds <= TalkLimits.maxBonusSeconds ? \old(currentPartBonusSeconds) + extraSeconds : TalkLimits.maxBonusSeconds)
  ensures ((\old(phase) == .running || \old(phase) == .paused) && currentPartEffectiveBudget() != nil && currentPartElapsedSeconds < currentPartEffectiveBudget()!) ==> !firedPartOvertime
```
- Back-translation: Extending adds capped bonus time, and clears the overtime flag if the part is now within budget. Flag: nothing is said about that flag when still over budget. Plan, active part, completed records and current-part elapsed time are not stated to be preserved.

**Preserves validity; on running/paused sessions transitions to .finished with currentPartElapsedSeconds == 0 and completedActualSeconds == totalElapsedSeconds; leaves idle/finished sessions unchanged with no alerts.** — `PlaybackSession.finishEarly`
```swift
public mutating func finishEarly(at nowSeconds: Int) -> [PlaybackAlert]
  requires isValid
  requires nowSeconds >= 0
  ensures isValid
  ensures (\old(phase) == .running || \old(phase) == .paused) ==> (phase == .finished && currentPartElapsedSeconds == 0 && completedActualSeconds == totalElapsedSeconds)
  ensures (\old(phase) != .running && \old(phase) != .paused) ==> (self == \old(self) && \result.isEmpty)
```
- Back-translation: Finishing early ends an active session with all elapsed time accounted as completed actual time. Flag: plan, existing records and total elapsed time are not stated to be preserved or monotone, no record for the active part is guaranteed, and alerts are unconstrained.

**Resets a valid session back to a valid .idle state with totalElapsedSeconds == 0 and empty completedParts.** — `PlaybackSession.reset`
```swift
public mutating func reset()
  requires isValid
  ensures isValid
  ensures phase == .idle && totalElapsedSeconds == 0 && completedParts.isEmpty
```
- Back-translation: Reset returns to an idle, empty-history state. Flag: the plan is not stated to be preserved, and the active index, current-part elapsed time, bonus and alert flags are not explicitly specified.

**Appends part to the end of a valid plan with distinct part IDs, preserving validity, prior parts, and UUID uniqueness; throws invalidDuration if !part.isValid, tooManyParts when full, or duplicatePartId on ID collision.** — `TalkEditor.appendPart`
```swift
public static func appendPart(
    _ part: TalkPart,
    to plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan
  requires plan.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  ensures switch \result { case .success(let next): part.isValid && plan.parts.count < TalkLimits.maxPartCount && forall(k: int, 0 <= k && k < plan.parts.count ==> plan.parts[k].id != part.id) && next.isValid && next.parts.count == plan.parts.count + 1 && next.parts[plan.parts.count] == part && forall(k: int, 0 <= k && k < plan.parts.count ==> next.parts[k] == plan.parts[k]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): (!part.isValid && e == .invalidDuration) || (part.isValid && plan.parts.count >= TalkLimits.maxPartCount && e == .tooManyParts) || (part.isValid && plan.parts.count < TalkLimits.maxPartCount && exists(k: int, 0 <= k && k < plan.parts.count && plan.parts[k].id == part.id) && e == .duplicatePartId) }
```
- Back-translation: Appending succeeds only for a valid, uniquely identified part with room, and otherwise reports the matching error in that priority order. Flag: the plan's non-part fields are not stated to be preserved.

**Replaces the part at in-bounds index in a valid plan while preserving validity, untouched parts, and distinct part IDs; throws indexOutOfBounds, invalidDuration, or duplicatePartId on invalid input.** — `TalkEditor.updatePart`
```swift
public static func updatePart(
    at index: Int,
    with part: TalkPart,
    in plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan
  requires plan.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  ensures switch \result { case .success(let next): 0 <= index && index < plan.parts.count && part.isValid && next.isValid && next.parts.count == plan.parts.count && next.parts[index] == part && forall(k: int, 0 <= k && k < plan.parts.count && k != index ==> next.parts[k] == plan.parts[k]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): ((index < 0 || index >= plan.parts.count) && e == .indexOutOfBounds) || (0 <= index && index < plan.parts.count && !part.isValid && e == .invalidDuration) || (0 <= index && index < plan.parts.count && part.isValid && exists(k: int, 0 <= k && k < plan.parts.count && k != index && plan.parts[k].id == part.id) && e == .duplicatePartId) }
```
- Back-translation: Updating replaces exactly one part, or reports why it cannot. Flag: the plan's non-part fields are not stated to be preserved.

**Removes the part at in-bounds index from a valid plan, preserving validity, remaining parts' relative order, and distinct part IDs; throws indexOutOfBounds when index is out of range or emptyPartList when the plan has only one part.** — `TalkEditor.removePart`
```swift
public static func removePart(
    at index: Int,
    from plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan
  requires plan.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  ensures switch \result { case .success(let next): 0 <= index && index < plan.parts.count && plan.parts.count > 1 && next.isValid && next.parts.count == plan.parts.count - 1 && forall(k: int, 0 <= k && k < index ==> next.parts[k] == plan.parts[k]) && forall(k: int, index <= k && k < next.parts.count ==> next.parts[k] == plan.parts[k + 1]) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): ((index < 0 || index >= plan.parts.count) && e == .indexOutOfBounds) || (0 <= index && index < plan.parts.count && plan.parts.count <= 1 && e == .emptyPartList) }
```
- Back-translation: Removing deletes exactly the indexed part, preserving order, and refuses to remove the only part. Flag: non-part fields are not stated to be preserved.

**Swaps parts[index] and parts[index + 1] while leaving all other indices unchanged, returning a same-length valid multiset permutation with pairwise distinct IDs.** — `TalkEditor.swapAdjacent`
```swift
public static func swapAdjacent(_ parts: [TalkPart], at index: Int) -> [TalkPart]
  requires parts.count <= TalkLimits.maxPartCount
  requires 0 <= index && index + 1 < parts.count
  requires parts.allSatisfy { $0.isValid }
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < parts.count ==> parts[i].id != parts[j].id))
  ensures \result.count == parts.count
  ensures \result[index] == parts[index + 1]
  ensures \result[index + 1] == parts[index]
  ensures forall(k: int, 0 <= k && k < parts.count && k != index && k != index + 1 ==> \result[k] == parts[k])
  ensures perm(\result, parts)
  ensures \result.allSatisfy { $0.isValid }
  ensures forall(i: int, forall(j: int, 0 <= i && i < j && j < \result.count ==> \result[i].id != \result[j].id))
```
- Back-translation: Swapping exchanges two neighbouring parts and changes nothing else. The permutation, validity and distinctness clauses follow from the positional clauses and preconditions.

**Moves the part from sourceIndex to destinationIndex in a valid plan, returning a valid plan whose parts are a multiset permutation with the moved part at destinationIndex and distinct IDs; throws indexOutOfBounds if and only if either index is out of range.** — `TalkEditor.movePart`
```swift
public static func movePart(
    from sourceIndex: Int,
    to destinationIndex: Int,
    in plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan
  requires plan.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  ensures switch \result { case .success(let next): 0 <= sourceIndex && sourceIndex < plan.parts.count && 0 <= destinationIndex && destinationIndex < plan.parts.count && next.isValid && next.parts.count == plan.parts.count && next.parts[destinationIndex] == plan.parts[sourceIndex] && perm(next.parts, plan.parts) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): (sourceIndex < 0 || sourceIndex >= plan.parts.count || destinationIndex < 0 || destinationIndex >= plan.parts.count) && e == .indexOutOfBounds }
```
- Back-translation: A move puts the chosen part at the destination without adding or losing parts, and fails only for bad indices. Flag: the order of the other parts is not specified, so any rearrangement of them would satisfy the contract. Non-part fields are also unconstrained.

**Updates each part's plannedSeconds (clamped from records[k].actualSeconds into minPartDurationSeconds...maxPartDurationSeconds) and clamped warning thresholds while preserving part count, order of part IDs, and distinct IDs; throws invalidActualsCount if and only if records.count != plan.parts.count.** — `TalkEditor.syncTargetsToActuals`
```swift
public static func syncTargetsToActuals(
    records: [CompletedPartRecord],
    in plan: TalkPlan
  ) throws(TalkTimerError) -> TalkPlan
  requires plan.isValid
  requires forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id))
  ensures switch \result { case .success(let next): records.count == plan.parts.count && next.isValid && next.parts.count == plan.parts.count && forall(k: int, 0 <= k && k < plan.parts.count ==> next.parts[k].id == plan.parts[k].id && next.parts[k].plannedSeconds == (records[k].actualSeconds < TalkLimits.minPartDurationSeconds ? TalkLimits.minPartDurationSeconds : (records[k].actualSeconds > TalkLimits.maxPartDurationSeconds ? TalkLimits.maxPartDurationSeconds : records[k].actualSeconds)) && next.parts[k].minExpectedSeconds == TalkPart.clampedThresholds(plannedSeconds: next.parts[k].plannedSeconds, minExpectedSeconds: plan.parts[k].minExpectedSeconds, warnBeforeSeconds: plan.parts[k].warnBeforeSeconds).0 && next.parts[k].warnBeforeSeconds == TalkPart.clampedThresholds(plannedSeconds: next.parts[k].plannedSeconds, minExpectedSeconds: plan.parts[k].minExpectedSeconds, warnBeforeSeconds: plan.parts[k].warnBeforeSeconds).1) && forall(i: int, forall(j: int, 0 <= i && i < j && j < next.parts.count ==> next.parts[i].id != next.parts[j].id)); case .failure(let e): records.count != plan.parts.count && e == .invalidActualsCount }
```
- Back-translation: Targets are reset to actual times, clamped, with thresholds re-clamped, and failure happens only on a count mismatch. Flag: records are matched to parts by position, with no requirement that their ids match. Title, notes, accent and non-part plan fields are not stated to be preserved.

**For a valid plannedSeconds in minPartDurationSeconds...maxPartDurationSeconds, returns (plannedSeconds * 3) / 4 when plannedSeconds >= 20 and 0 otherwise, bounded in 0...plannedSeconds.** — `TalkPart.defaultMinExpected`
```swift
public static func defaultMinExpected(for plannedSeconds: Int) -> Int
  requires plannedSeconds >= TalkLimits.minPartDurationSeconds
  requires plannedSeconds <= TalkLimits.maxPartDurationSeconds
  ensures \result >= 0 && \result <= plannedSeconds
  ensures plannedSeconds >= 20 ==> \result == (plannedSeconds * 3) / 4
  ensures plannedSeconds < 20 ==> \result == 0
```
- Back-translation: The default minimum is three quarters of the planned time, or zero for parts under 20 seconds.

**For a valid plannedSeconds, returns min(plannedSeconds / 4, 30), bounded in 0...min(30, plannedSeconds).** — `TalkPart.defaultWarnBefore`
```swift
public static func defaultWarnBefore(for plannedSeconds: Int) -> Int
  requires plannedSeconds >= TalkLimits.minPartDurationSeconds
  requires plannedSeconds <= TalkLimits.maxPartDurationSeconds
  ensures \result >= 0 && \result <= plannedSeconds
  ensures \result <= 30
  ensures \result == (plannedSeconds / 4 < 30 ? plannedSeconds / 4 : 30)
```
- Back-translation: The default warning lead is a quarter of the planned time, capped at 30 seconds. The bound clauses follow from the equality.

**Clamps warnBeforeSeconds into 0...plannedSeconds and then clamps minExpectedSeconds into 0...(plannedSeconds - clampedWarn), returning (clampedMin, clampedWarn) with both non-negative and summing to at most plannedSeconds.** — `TalkPart.clampedThresholds`
```swift
public static func clampedThresholds(
    plannedSeconds: Int,
    minExpectedSeconds: Int,
    warnBeforeSeconds: Int
  ) -> (Int, Int)
  requires plannedSeconds >= TalkLimits.minPartDurationSeconds
  requires plannedSeconds <= TalkLimits.maxPartDurationSeconds
  ensures \result.0 >= 0 && \result.1 >= 0
  ensures \result.0 + \result.1 <= plannedSeconds
  ensures \result.1 == (warnBeforeSeconds < 0 ? 0 : (warnBeforeSeconds > plannedSeconds ? plannedSeconds : warnBeforeSeconds))
  ensures \result.0 == (minExpectedSeconds < 0 ? 0 : (minExpectedSeconds > plannedSeconds - \result.1 ? plannedSeconds - \result.1 : minExpectedSeconds))
```
- Back-translation: The thresholds are clamped to fit within the planned time, with warnBefore taking priority and minExpected getting what remains. Result order is (minExpected, warnBefore).

**Constructs a valid TalkPart preserving all provided fields when plannedSeconds and thresholds are in valid range; throws invalidDuration when plannedSeconds is out of range, or invalidThresholds when thresholds are negative or sum past plannedSeconds.** — `TalkPart.make`
```swift
public static func make(
    id: UUID,
    title: String,
    notes: String,
    plannedSeconds: Int,
    minExpectedSeconds: Int,
    warnBeforeSeconds: Int,
    accent: PartAccent
  ) throws(TalkTimerError) -> TalkPart
  ensures switch \result { case .success(let p): p.isValid && p.id == id && p.title == title && p.notes == notes && p.plannedSeconds == plannedSeconds && p.minExpectedSeconds == minExpectedSeconds && p.warnBeforeSeconds == warnBeforeSeconds && p.accent == accent; case .failure(let e): ((plannedSeconds < TalkLimits.minPartDurationSeconds || plannedSeconds > TalkLimits.maxPartDurationSeconds) && e == .invalidDuration) || (plannedSeconds >= TalkLimits.minPartDurationSeconds && plannedSeconds <= TalkLimits.maxPartDurationSeconds && (minExpectedSeconds < 0 || warnBeforeSeconds < 0 || minExpectedSeconds > plannedSeconds || warnBeforeSeconds > plannedSeconds - minExpectedSeconds) && e == .invalidThresholds) }
```
- Back-translation: Construction either returns a valid part with exactly the given values, or fails with an error that matches an actual input defect, with duration taking priority over thresholds.

**Constructs a valid TalkPart preserving id, title, notes, plannedSeconds, and accent with defaultMinExpected and defaultWarnBefore thresholds when plannedSeconds is in range, or throws invalidDuration otherwise.** — `TalkPart.makeWithDefaults`
```swift
public static func makeWithDefaults(
    id: UUID,
    title: String,
    notes: String,
    plannedSeconds: Int,
    accent: PartAccent
  ) throws(TalkTimerError) -> TalkPart
  ensures switch \result { case .success(let p): p.isValid && p.id == id && p.title == title && p.notes == notes && p.plannedSeconds == plannedSeconds && p.minExpectedSeconds == TalkPart.defaultMinExpected(for: plannedSeconds) && p.warnBeforeSeconds == TalkPart.defaultWarnBefore(for: plannedSeconds) && p.accent == accent; case .failure(let e): (plannedSeconds < TalkLimits.minPartDurationSeconds || plannedSeconds > TalkLimits.maxPartDurationSeconds) && e == .invalidDuration }
```
- Back-translation: Construction with defaults can fail only because of an out-of-range duration.

**Returns true if and only if all part IDs in parts (count <= maxPartCount) are pairwise distinct.** — `TalkPlan.hasDistinctPartIds`
```swift
public static func hasDistinctPartIds(_ parts: [TalkPart]) -> Bool
  requires parts.count <= TalkLimits.maxPartCount
  ensures \result <==> forall(i: int, forall(j: int, 0 <= i && i < j && j < parts.count ==> parts[i].id != parts[j].id))
```
- Back-translation: The function correctly decides whether part ids are unique.

**Constructs a valid TalkPlan preserving all provided fields with pairwise distinct part IDs, throwing emptyPartList, tooManyParts, invalidDuration, duplicatePartId, invalidTargetSlot, or invalidTolerance on the corresponding validation failure.** — `TalkPlan.make`
```swift
public static func make(
    id: UUID,
    title: String,
    parts: [TalkPart],
    targetSlotSeconds: Int?,
    pacingMode: PacingMode,
    scheduleToleranceSeconds: Int
  ) throws(TalkTimerError) -> TalkPlan
  ensures switch \result { case .success(let plan): plan.isValid && plan.id == id && plan.title == title && plan.parts == parts && plan.targetSlotSeconds == targetSlotSeconds && plan.pacingMode == pacingMode && plan.scheduleToleranceSeconds == scheduleToleranceSeconds && forall(i: int, forall(j: int, 0 <= i && i < j && j < plan.parts.count ==> plan.parts[i].id != plan.parts[j].id)); case .failure(let e): (parts.isEmpty && e == .emptyPartList) || (parts.count > TalkLimits.maxPartCount && e == .tooManyParts) || (!parts.isEmpty && parts.count <= TalkLimits.maxPartCount && !parts.allSatisfy { $0.isValid } && e == .invalidDuration) || (!parts.isEmpty && parts.count <= TalkLimits.maxPartCount && parts.allSatisfy { $0.isValid } && exists(i: int, exists(j: int, 0 <= i && i < j && j < parts.count && parts[i].id == parts[j].id)) && e == .duplicatePartId) || (targetSlotSeconds != nil && (targetSlotSeconds! < TalkLimits.minPartDurationSeconds || targetSlotSeconds! > TalkLimits.maxPartCount * TalkLimits.maxPartDurationSeconds) && e == .invalidTargetSlot) || ((scheduleToleranceSeconds < 0 || scheduleToleranceSeconds > TalkLimits.maxToleranceSeconds) && e == .invalidTolerance) }
```
- Back-translation: Construction returns a valid plan with the given values, or an error whose stated cause is true of the inputs. Flag: the target slot and tolerance cases are not ordered relative to the part checks or each other, so with several defects the contract allows any applicable error.

**Sums plannedSeconds of the first count valid parts cleanly without overflow, equaling plannedPrefixSpec(parts, count: count) and bounded in (count * minPartDurationSeconds)...(count * maxPartDurationSeconds).** — `TalkPlan.sumPlannedPrefix`
```swift
public static func sumPlannedPrefix(_ parts: [TalkPart], count: Int) -> Int
  requires parts.count <= TalkLimits.maxPartCount
  requires 0 <= count && count <= parts.count
  requires parts.allSatisfy { $0.isValid }
  ensures \result >= count * TalkLimits.minPartDurationSeconds
  ensures \result <= count * TalkLimits.maxPartDurationSeconds
  ensures \result == TalkPlan.plannedPrefixSpec(parts, count: count)
```
- Back-translation: The prefix sum matches its specification function and lies within the per-part bounds. The meaning of the equality depends on plannedPrefixSpec, which is not shown.

**Returns the total planned duration in seconds across all parts of a valid TalkPlan, equaling plannedPrefixSpec(parts, count: parts.count) and bounded within (parts.count * minPartDurationSeconds)...(parts.count * maxPartDurationSeconds).** — `TalkPlan.totalPlannedSeconds`
```swift
public func totalPlannedSeconds() -> Int
  requires isValid
  ensures \result >= parts.count * TalkLimits.minPartDurationSeconds
  ensures \result <= parts.count * TalkLimits.maxPartDurationSeconds
  ensures \result == TalkPlan.plannedPrefixSpec(parts, count: parts.count)
```
- Back-translation: The total planned time matches the specification sum of all parts and lies within the per-part bounds. The meaning of the equality depends on plannedPrefixSpec, which is not shown.

