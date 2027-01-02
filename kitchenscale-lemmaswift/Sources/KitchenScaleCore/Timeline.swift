import Foundation

public enum StepResource: Equatable, Hashable, Codable, Sendable {
    case none
    case oven(tempF: Int)
}

public enum StepStatus: String, CaseIterable, Equatable, Hashable, Codable, Sendable {
    case pending
    case inProgress
    case completed
}

public struct CookingStep: Equatable, Hashable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let dishName: String
    public let title: String
    public let durationMinutes: Int
    public let dependencies: [UUID]
    public let resource: StepResource

    public init(
        id: UUID,
        dishName: String,
        title: String,
        durationMinutes: Int,
        dependencies: [UUID],
        resource: StepResource
    ) {
        self.id = id
        self.dishName = dishName
        self.title = title
        self.durationMinutes = durationMinutes
        self.dependencies = dependencies
        self.resource = resource
    }
}

public struct MealPlan: Equatable, Hashable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let title: String
    public let targetServeMinute: Int
    public let ovenRackCapacity: Int
    public let steps: [CookingStep]

    public init(
        id: UUID,
        title: String,
        targetServeMinute: Int,
        ovenRackCapacity: Int,
        steps: [CookingStep]
    ) {
        self.id = id
        self.title = title
        self.targetServeMinute = targetServeMinute
        self.ovenRackCapacity = ovenRackCapacity
        self.steps = steps
    }
}

public struct ScheduledStep: Equatable, Hashable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let step: CookingStep
    public let startMinute: Int
    public let endMinute: Int
    public let status: StepStatus

    public init(
        id: UUID,
        step: CookingStep,
        startMinute: Int,
        endMinute: Int,
        status: StepStatus
    ) {
        self.id = id
        self.step = step
        self.startMinute = startMinute
        self.endMinute = endMinute
        self.status = status
    }
}

public struct CookingSchedule: Equatable, Hashable, Codable, Sendable {
    public let planID: UUID
    public let title: String
    public let targetServeMinute: Int
    public let projectedServeMinute: Int
    public let ovenRackCapacity: Int
    public let entries: [ScheduledStep]

    public init(
        planID: UUID,
        title: String,
        targetServeMinute: Int,
        projectedServeMinute: Int,
        ovenRackCapacity: Int,
        entries: [ScheduledStep]
    ) {
        self.planID = planID
        self.title = title
        self.targetServeMinute = targetServeMinute
        self.projectedServeMinute = projectedServeMinute
        self.ovenRackCapacity = ovenRackCapacity
        self.entries = entries
    }
}

public enum TimelineScheduler {
    public static let horizonMinutes: Int = 1_000_000_000
    public static let maxSteps: Int = 10_000

    //@ verify
    //@ pure
    public static func usesOven(_ resource: StepResource) -> Bool {
        switch resource {
        case .none:
            return false
        case .oven:
            return true
        }
    }

    //@ verify
    //@ pure
    public static func ovenTemp(_ resource: StepResource) -> Int {
        switch resource {
        case .none:
            return 0
        case .oven(let tempF):
            return tempF
        }
    }

    //@ verify
    //@ pure
    public static func intervalsOverlap(_ s1: Int, _ e1: Int, _ s2: Int, _ e2: Int) -> Bool {
        return s1 < e2 && s2 < e1
    }

    //@ verify
    //@ pure
    public static func hasTemperatureConflict(_ a: ScheduledStep, _ b: ScheduledStep) -> Bool {
        if !usesOven(a.step.resource) || !usesOven(b.step.resource) {
            return false
        }
        if ovenTemp(a.step.resource) == ovenTemp(b.step.resource) {
            return false
        }
        return intervalsOverlap(a.startMinute, a.endMinute, b.startMinute, b.endMinute)
    }

    //@ contract Bounds contract for activeOvenCountPrefix: for 0 <= count <= entries.count, returns an integer in 0...count.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires 0 <= count && count <= entries.count
    //@ decreases count
    //@ ensures \result >= 0 && \result <= count
    public static func activeOvenCountPrefix(_ entries: [ScheduledStep], minute: Int, count: Int) -> Int {
        if count == 0 {
            return 0
        }
        let prev = activeOvenCountPrefix(entries, minute: minute, count: count - 1)
        let entry = entries[count - 1]
        if usesOven(entry.step.resource) && entry.startMinute <= minute && minute < entry.endMinute {
            return prev + 1
        }
        return prev
    }

    //@ contract Bounds contract for ovenStartBeforeCount: for 0 <= count <= entries.count, returns an integer in 0...count.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires 0 <= count && count <= entries.count
    //@ decreases count
    //@ ensures \result >= 0 && \result <= count
    public static func ovenStartBeforeCount(_ entries: [ScheduledStep], bound: Int, count: Int) -> Int {
        if count == 0 {
            return 0
        }
        let prev = ovenStartBeforeCount(entries, bound: bound, count: count - 1)
        let entry = entries[count - 1]
        if usesOven(entry.step.resource) && entry.startMinute < bound {
            return prev + 1
        }
        return prev
    }

    //@ contract Bounds contract for ovenEndAfterCount: for 0 <= count <= entries.count, returns an integer in 0...count.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires 0 <= count && count <= entries.count
    //@ decreases count
    //@ ensures \result >= 0 && \result <= count
    public static func ovenEndAfterCount(_ entries: [ScheduledStep], bound: Int, count: Int) -> Int {
        if count == 0 {
            return 0
        }
        let prev = ovenEndAfterCount(entries, bound: bound, count: count - 1)
        let entry = entries[count - 1]
        if usesOven(entry.step.resource) && entry.endMinute > bound {
            return prev + 1
        }
        return prev
    }

    /// Computes active oven count and maximum `startMinute` among active oven steps at `minute`.
    //@ contract Returns the active oven count at minute (matching activeOvenCountPrefix) and, when count > 0, sets hasMax to true with maxStart <= minute equal to the maximum startMinute among all active oven steps at minute.
    //@ verify
    //@ ensures \result.count == activeOvenCountPrefix(entries, minute: minute, count: entries.count)
    //@ ensures \result.count > 0 ==> (\result.hasMax && \result.maxStart <= minute && exists(k: int, 0 <= k && k < entries.count && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute && entries[k].startMinute == \result.maxStart) && forall(k: int, 0 <= k && k < entries.count && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute ==> entries[k].startMinute <= \result.maxStart))
    static func ovenOccupancyWithMaxStart(
        _ entries: [ScheduledStep],
        at minute: Int
    ) -> (count: Int, hasMax: Bool, maxStart: Int) {
        var count = 0
        var hasMax = false
        var maxStart = 0
        var i = 0
        while i < entries.count {
            //@ invariant 0 <= i && i <= entries.count
            //@ invariant count == activeOvenCountPrefix(entries, minute: minute, count: i)
            //@ invariant count == 0 ==> (!hasMax && forall(k: int, 0 <= k && k < i ==> !(usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute)))
            //@ invariant count > 0 ==> (hasMax && maxStart <= minute && exists(k: int, 0 <= k && k < i && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute && entries[k].startMinute == maxStart))
            //@ invariant count > 0 ==> forall(k: int, 0 <= k && k < i && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute ==> entries[k].startMinute <= maxStart)
            //@ decreases entries.count - i
            let e = entries[i]
            if usesOven(e.step.resource) && e.startMinute <= minute && minute < e.endMinute {
                count += 1
                if !hasMax || e.startMinute > maxStart {
                    maxStart = e.startMinute
                    hasMax = true
                }
            }
            i += 1
        }
        return (count: count, hasMax: hasMax, maxStart: maxStart)
    }

    /// Computes active oven count and minimum `endMinute` among active oven steps at `minute`.
    //@ contract Returns the active oven count at minute (matching activeOvenCountPrefix) and, when count > 0, sets hasMin to true with minEnd > minute equal to the minimum endMinute among all active oven steps at minute.
    //@ verify
    //@ ensures \result.count == activeOvenCountPrefix(entries, minute: minute, count: entries.count)
    //@ ensures \result.count > 0 ==> (\result.hasMin && \result.minEnd > minute && exists(k: int, 0 <= k && k < entries.count && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute && entries[k].endMinute == \result.minEnd) && forall(k: int, 0 <= k && k < entries.count && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute ==> \result.minEnd <= entries[k].endMinute))
    static func ovenOccupancyWithMinEnd(
        _ entries: [ScheduledStep],
        at minute: Int
    ) -> (count: Int, hasMin: Bool, minEnd: Int) {
        var count = 0
        var hasMin = false
        var minEnd = 0
        var i = 0
        while i < entries.count {
            //@ invariant 0 <= i && i <= entries.count
            //@ invariant count == activeOvenCountPrefix(entries, minute: minute, count: i)
            //@ invariant count == 0 ==> (!hasMin && forall(k: int, 0 <= k && k < i ==> !(usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute)))
            //@ invariant count > 0 ==> (hasMin && minEnd > minute && exists(k: int, 0 <= k && k < i && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute && entries[k].endMinute == minEnd))
            //@ invariant count > 0 ==> forall(k: int, 0 <= k && k < i && usesOven(entries[k].step.resource) && entries[k].startMinute <= minute && minute < entries[k].endMinute ==> minEnd <= entries[k].endMinute)
            //@ decreases entries.count - i
            let e = entries[i]
            if usesOven(e.step.resource) && e.startMinute <= minute && minute < e.endMinute {
                count += 1
                if !hasMin || e.endMinute < minEnd {
                    minEnd = e.endMinute
                    hasMin = true
                }
            }
            i += 1
        }
        return (count: count, hasMin: hasMin, minEnd: minEnd)
    }

    /// Finds the latest valid `endMinute <= latestEnd` for an oven step of length `duration` at `tempF`
    /// that avoids all different-temperature overlaps and satisfies `ovenRackCapacity` at every minute.
    //@ contract Returns a valid endMinute in minBound...latestEnd for an oven step of length duration at tempF that avoids all different-temperature oven overlaps with existing steps and keeps active oven occupancy strictly below capacity at every minute in [end - duration, end).
    //@ verify
    //@ requires capacity >= 1 && duration > 0 && duration <= 1_000_000_000 && tempF > 0
    //@ requires minBound >= -2_000_000_000 && minBound <= latestEnd && latestEnd <= 1_000_000_000
    //@ requires forall(i: int, 0 <= i && i < existing.count ==> existing[i].startMinute >= minBound && existing[i].startMinute < existing[i].endMinute)
    //@ ensures minBound <= \result && \result <= latestEnd
    //@ ensures forall(i: int, 0 <= i && i < existing.count ==> !(usesOven(existing[i].step.resource) && ovenTemp(existing[i].step.resource) != tempF && intervalsOverlap(\result - duration, \result, existing[i].startMinute, existing[i].endMinute)))
    //@ ensures forall(t: int, \result - duration <= t && t < \result ==> activeOvenCountPrefix(existing, minute: t, count: existing.count) < capacity)
    static func findLatestValidOvenEnd(
        existing: [ScheduledStep],
        duration: Int,
        tempF: Int,
        latestEnd: Int,
        capacity: Int,
        minBound: Int
    ) -> Int {
        var candidateEnd = latestEnd
        while true {
            //@ invariant minBound <= candidateEnd && candidateEnd <= latestEnd
            //@ decreases ovenStartBeforeCount(existing, bound: candidateEnd, count: existing.count)
            let candidateStart = candidateEnd - duration
            var shifted = false

            // 1. Check different-temperature oven overlaps.
            var i = 0
            while i < existing.count {
                //@ invariant 0 <= i && i <= existing.count
                //@ invariant forall(k: int, 0 <= k && k < i ==> !(usesOven(existing[k].step.resource) && ovenTemp(existing[k].step.resource) != tempF && intervalsOverlap(candidateStart, candidateEnd, existing[k].startMinute, existing[k].endMinute)))
                //@ decreases existing.count - i
                let e = existing[i]
                if usesOven(e.step.resource) && ovenTemp(e.step.resource) != tempF && intervalsOverlap(candidateStart, candidateEnd, e.startMinute, e.endMinute) {
                    candidateEnd = e.startMinute
                    shifted = true
                    break
                }
                i += 1
            }
            if shifted {
                continue
            }

            // 2. Check rack capacity at critical point `candidateStart`.
            let startOcc = ovenOccupancyWithMaxStart(existing, at: candidateStart)
            if startOcc.count >= capacity {
                candidateEnd = startOcc.maxStart
                continue
            }

            // 3. Check rack capacity at all critical points `e.startMinute` inside `[candidateStart, candidateEnd)`.
            var j = 0
            while j < existing.count {
                //@ invariant 0 <= j && j <= existing.count
                //@ invariant forall(k: int, 0 <= k && k < j ==> !(usesOven(existing[k].step.resource) && candidateStart <= existing[k].startMinute && existing[k].startMinute < candidateEnd && activeOvenCountPrefix(existing, minute: existing[k].startMinute, count: existing.count) >= capacity))
                //@ decreases existing.count - j
                let e = existing[j]
                if usesOven(e.step.resource) && candidateStart <= e.startMinute && e.startMinute < candidateEnd {
                    let occ = ovenOccupancyWithMaxStart(existing, at: e.startMinute)
                    if occ.count >= capacity {
                        candidateEnd = occ.maxStart
                        shifted = true
                        break
                    }
                }
                j += 1
            }
            if !shifted {
                return candidateEnd
            }
        }
    }

    /// Finds the earliest valid `startMinute >= earliestStart` for an oven step of length `duration` at `tempF`
    /// that avoids all different-temperature overlaps and satisfies `ovenRackCapacity` at every minute.
    //@ contract Returns a valid startMinute in earliestStart...maxBound for an oven step of length duration at tempF that avoids all different-temperature oven overlaps with existing steps and keeps active oven occupancy strictly below capacity at every minute in [start, start + duration).
    //@ verify
    //@ requires capacity >= 1 && duration > 0 && duration <= 1_000_000_000 && tempF > 0
    //@ requires earliestStart >= -3_000_000_000 && earliestStart <= maxBound && maxBound <= 3_000_000_000
    //@ requires forall(i: int, 0 <= i && i < existing.count ==> existing[i].startMinute < existing[i].endMinute && existing[i].endMinute <= maxBound)
    //@ ensures earliestStart <= \result && \result <= maxBound
    //@ ensures forall(i: int, 0 <= i && i < existing.count ==> !(usesOven(existing[i].step.resource) && ovenTemp(existing[i].step.resource) != tempF && intervalsOverlap(\result, \result + duration, existing[i].startMinute, existing[i].endMinute)))
    //@ ensures forall(t: int, \result <= t && t < \result + duration ==> activeOvenCountPrefix(existing, minute: t, count: existing.count) < capacity)
    static func findEarliestValidOvenStart(
        existing: [ScheduledStep],
        duration: Int,
        tempF: Int,
        earliestStart: Int,
        capacity: Int,
        maxBound: Int
    ) -> Int {
        var candidateStart = earliestStart
        while true {
            //@ invariant earliestStart <= candidateStart && candidateStart <= maxBound
            //@ decreases ovenEndAfterCount(existing, bound: candidateStart, count: existing.count)
            let candidateEnd = candidateStart + duration
            var shifted = false

            // 1. Check different-temperature oven overlaps.
            var i = 0
            while i < existing.count {
                //@ invariant 0 <= i && i <= existing.count
                //@ invariant forall(k: int, 0 <= k && k < i ==> !(usesOven(existing[k].step.resource) && ovenTemp(existing[k].step.resource) != tempF && intervalsOverlap(candidateStart, candidateEnd, existing[k].startMinute, existing[k].endMinute)))
                //@ decreases existing.count - i
                let e = existing[i]
                if usesOven(e.step.resource) && ovenTemp(e.step.resource) != tempF && intervalsOverlap(candidateStart, candidateEnd, e.startMinute, e.endMinute) {
                    candidateStart = e.endMinute
                    shifted = true
                    break
                }
                i += 1
            }
            if shifted {
                continue
            }

            // 2. Check rack capacity at critical point `candidateStart`.
            let startOcc = ovenOccupancyWithMinEnd(existing, at: candidateStart)
            if startOcc.count >= capacity {
                candidateStart = startOcc.minEnd
                continue
            }

            // 3. Check rack capacity at all critical points `e.startMinute` inside `[candidateStart, candidateEnd)`.
            var j = 0
            while j < existing.count {
                //@ invariant 0 <= j && j <= existing.count
                //@ invariant forall(k: int, 0 <= k && k < j ==> !(usesOven(existing[k].step.resource) && candidateStart <= existing[k].startMinute && existing[k].startMinute < candidateEnd && activeOvenCountPrefix(existing, minute: existing[k].startMinute, count: existing.count) >= capacity))
                //@ decreases existing.count - j
                let e = existing[j]
                if usesOven(e.step.resource) && candidateStart <= e.startMinute && e.startMinute < candidateEnd {
                    let occ = ovenOccupancyWithMinEnd(existing, at: e.startMinute)
                    if occ.count >= capacity {
                        candidateStart = occ.minEnd
                        shifted = true
                        break
                    }
                }
                j += 1
            }
            if !shifted {
                return candidateStart
            }
        }
    }

    //@ contract Sorts entries in non-decreasing order of startMinute, returning a same-length multiset permutation containing the exact same elements.
    //@ verify
    //@ ensures \result.count == entries.count
    //@ ensures perm(\result, entries)
    //@ ensures forall(i: int, 0 <= i && i < \result.count ==> exists(j: int, 0 <= j && j < entries.count && \result[i] == entries[j]))
    //@ ensures forall(j: int, 0 <= j && j < entries.count ==> exists(i: int, 0 <= i && i < \result.count && \result[i] == entries[j]))
    //@ ensures forall(i: int, 0 <= i && i + 1 < \result.count ==> \result[i].startMinute <= \result[i + 1].startMinute)
    static func sortChronologically(_ entries: [ScheduledStep]) -> [ScheduledStep] {
        var result: [ScheduledStep] = []
        var i = 0
        while i < entries.count {
            //@ invariant 0 <= i && i <= entries.count
            //@ invariant result.count == i
            //@ invariant forall(a: int, 0 <= a && a + 1 < result.count ==> result[a].startMinute <= result[a + 1].startMinute)
            //@ decreases entries.count - i
            let next = entries[i]
            var pos = 0
            while pos < result.count {
                //@ invariant 0 <= pos && pos <= result.count
                //@ invariant forall(k: int, 0 <= k && k < pos ==> result[k].startMinute <= next.startMinute)
                //@ decreases result.count - pos
                if next.startMinute < result[pos].startMinute {
                    break
                }
                pos += 1
            }
            result.insert(next, at: pos)
            i += 1
        }
        return result
    }

    /// Computes a backward-scheduled cooking timeline satisfying exact duration, deadline,
    /// DAG precedence, single-oven temperature exclusivity, and rack capacity at every minute.
    //@ contract On success, builds a CookingSchedule containing every step of plan.steps (via containsStepPrefix) and only steps from plan.steps (via containsPlanStepPrefix) as pending entries with unique IDs, exact positive durations, finishing at or before targetServeMinute, respecting DAG dependencies, avoiding oven temperature conflicts, and staying within ovenRackCapacity at every minute; may throw TimelineError on invalid plan or cycle.
    //@ verify
    //@ ensures switch \result { case .success(let s): plan.ovenRackCapacity >= 1 && s.planID == plan.id && s.title == plan.title && s.targetServeMinute == plan.targetServeMinute && s.projectedServeMinute == plan.targetServeMinute && s.ovenRackCapacity == plan.ovenRackCapacity && s.entries.count == plan.steps.count; case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < s.entries.count ==> containsPlanStepPrefix(plan.steps, step: s.entries[i].step, count: plan.steps.count)) && forall(j: int, 0 <= j && j < plan.steps.count ==> containsStepPrefix(s.entries, step: plan.steps[j], count: s.entries.count)); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < s.entries.count ==> s.entries[i].id == s.entries[i].step.id && s.entries[i].endMinute - s.entries[i].startMinute == s.entries[i].step.durationMinutes && s.entries[i].step.durationMinutes > 0 && s.entries[i].endMinute <= plan.targetServeMinute && s.entries[i].status == .pending); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && i != j ==> s.entries[i].id != s.entries[j].id)); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && s.entries[i].step.dependencies.contains(s.entries[j].id) ==> s.entries[j].endMinute <= s.entries[i].startMinute)); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && i != j ==> !hasTemperatureConflict(s.entries[i], s.entries[j]))); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(t: int, -9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807 ==> activeOvenCountPrefix(s.entries, minute: t, count: s.entries.count) <= plan.ovenRackCapacity); case .failure: true }
    public static func buildSchedule(_ plan: MealPlan) throws(TimelineError) -> CookingSchedule {
        if plan.ovenRackCapacity < 1 {
            throw .invalidOvenRackCapacity
        }
        if plan.targetServeMinute < -1_000_000_000 || plan.targetServeMinute > 1_000_000_000 {
            throw .scheduleOverflow
        }
        if plan.steps.count > 10_000 {
            throw .scheduleOverflow
        }

        let n = plan.steps.count
        var idToIndex: [UUID: Int] = [:]
        var totalDuration = 0
        var i = 0
        while i < n {
            //@ invariant 0 <= i && i <= n
            //@ invariant 0 <= totalDuration && totalDuration <= 1_000_000_000
            //@ invariant forall(k: int, 0 <= k && k < i ==> plan.steps[k].durationMinutes > 0 && plan.steps[k].durationMinutes <= totalDuration)
            //@ invariant forall(k: int, 0 <= k && k < i ==> (!usesOven(plan.steps[k].resource) || ovenTemp(plan.steps[k].resource) > 0))
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < i && 0 <= b && b < i && a != b ==> plan.steps[a].id != plan.steps[b].id))
            //@ invariant forall(k: int, 0 <= k && k < i ==> idToIndex[plan.steps[k].id] == k)
            //@ invariant idToIndex.count <= i
            //@ decreases n - i
            let step = plan.steps[i]
            if step.durationMinutes <= 0 {
                throw .nonPositiveDuration
            }
            if step.durationMinutes > 1_000_000_000 - totalDuration {
                throw .scheduleOverflow
            }
            if usesOven(step.resource) && ovenTemp(step.resource) <= 0 {
                throw .nonPositiveOvenTemperature
            }
            if idToIndex[step.id] != nil {
                throw .duplicateStepID
            }
            idToIndex[step.id] = i
            totalDuration += step.durationMinutes
            i += 1
        }

        // Validate dependencies exist and contain no self-loops.
        var vi = 0
        while vi < n {
            //@ invariant 0 <= vi && vi <= n
            //@ invariant forall(a: int, 0 <= a && a < vi ==> forall(d: int, 0 <= d && d < plan.steps[a].dependencies.count ==> plan.steps[a].dependencies[d] != plan.steps[a].id && idToIndex[plan.steps[a].dependencies[d]] != nil))
            //@ decreases n - vi
            let step = plan.steps[vi]
            var di = 0
            while di < step.dependencies.count {
                //@ invariant 0 <= di && di <= step.dependencies.count
                //@ invariant forall(d: int, 0 <= d && d < di ==> step.dependencies[d] != step.id && idToIndex[step.dependencies[d]] != nil)
                //@ decreases step.dependencies.count - di
                let depID = step.dependencies[di]
                if depID == step.id {
                    throw .selfDependency
                }
                if idToIndex[depID] == nil {
                    throw .unknownDependency
                }
                di += 1
            }
            vi += 1
        }

        // Reverse topological sort (sinks first, then dependencies).
        var placed: [Bool] = []
        var pi = 0
        while pi < n {
            //@ invariant 0 <= pi && pi <= n && placed.count == pi
            //@ invariant forall(k: int, 0 <= k && k < pi ==> !placed[k])
            //@ decreases n - pi
            placed.append(false)
            pi += 1
        }

        var revTopo: [Int] = []
        while revTopo.count < n {
            //@ invariant 0 <= revTopo.count && revTopo.count <= n
            //@ invariant placed.count == n
            //@ invariant forall(k: int, 0 <= k && k < revTopo.count ==> 0 <= revTopo[k] && revTopo[k] < n && placed[revTopo[k]])
            //@ invariant forall(k: int, 0 <= k && k < n ==> (placed[k] <==> exists(p: int, 0 <= p && p < revTopo.count && revTopo[p] == k)))
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < revTopo.count && 0 <= b && b < revTopo.count && a != b ==> revTopo[a] != revTopo[b]))
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < revTopo.count && 0 <= b && b < revTopo.count && plan.steps[revTopo[b]].dependencies.contains(plan.steps[revTopo[a]].id) ==> b < a))
            //@ invariant forall(u: int, forall(v: int, 0 <= u && u < n && 0 <= v && v < n && !placed[v] && placed[u] ==> !plan.steps[v].dependencies.contains(plan.steps[u].id)))
            //@ decreases n - revTopo.count
            var chosen = -1
            var cand = 0
            while cand < n {
                //@ invariant 0 <= cand && cand <= n
                //@ invariant chosen == -1 || (0 <= chosen && chosen < cand && !placed[chosen] && forall(v: int, 0 <= v && v < n && !placed[v] ==> !plan.steps[v].dependencies.contains(plan.steps[chosen].id)))
                //@ decreases n - cand
                if !placed[cand] {
                    var hasUnplacedDependent = false
                    var depCheck = 0
                    while depCheck < n {
                        //@ invariant 0 <= depCheck && depCheck <= n
                        //@ invariant !hasUnplacedDependent ==> forall(v: int, 0 <= v && v < depCheck && !placed[v] ==> !plan.steps[v].dependencies.contains(plan.steps[cand].id))
                        //@ decreases n - depCheck
                        if !placed[depCheck] && plan.steps[depCheck].dependencies.contains(plan.steps[cand].id) {
                            hasUnplacedDependent = true
                            break
                        }
                        depCheck += 1
                    }
                    if !hasUnplacedDependent {
                        chosen = cand
                        break
                    }
                }
                cand += 1
            }
            if chosen < 0 {
                throw .dependencyCycle
            }
            placed[chosen] = true
            revTopo.append(chosen)
        }

        // Schedule steps backward in reverse topological order.
        var scheduled: [ScheduledStep] = []
        var minStartSoFar = plan.targetServeMinute
        var k = 0
        while k < n {
            //@ invariant 0 <= k && k <= n && scheduled.count == k
            //@ invariant minStartSoFar >= plan.targetServeMinute - totalDuration
            //@ invariant minStartSoFar <= plan.targetServeMinute
            //@ invariant forall(a: int, 0 <= a && a < k ==> scheduled[a].step == plan.steps[revTopo[a]] && scheduled[a].id == scheduled[a].step.id && scheduled[a].endMinute - scheduled[a].startMinute == scheduled[a].step.durationMinutes && scheduled[a].step.durationMinutes > 0 && scheduled[a].endMinute <= plan.targetServeMinute && scheduled[a].startMinute >= minStartSoFar && scheduled[a].status == .pending)
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < k && 0 <= b && b < k && a != b ==> scheduled[a].id != scheduled[b].id))
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < k && 0 <= b && b < k && scheduled[a].step.dependencies.contains(scheduled[b].id) ==> scheduled[b].endMinute <= scheduled[a].startMinute))
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < k && 0 <= b && b < k && a != b ==> !hasTemperatureConflict(scheduled[a], scheduled[b])))
            //@ invariant forall(t: int, -9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807 ==> activeOvenCountPrefix(scheduled, minute: t, count: scheduled.count) <= plan.ovenRackCapacity)
            //@ decreases n - k
            let stepIdx = revTopo[k]
            let step = plan.steps[stepIdx]
            var latestEnd = plan.targetServeMinute
            var j = 0
            while j < k {
                //@ invariant 0 <= j && j <= k
                //@ invariant minStartSoFar <= latestEnd && latestEnd <= plan.targetServeMinute
                //@ invariant forall(a: int, 0 <= a && a < j && scheduled[a].step.dependencies.contains(step.id) ==> latestEnd <= scheduled[a].startMinute)
                //@ decreases k - j
                if scheduled[j].step.dependencies.contains(step.id) {
                    if scheduled[j].startMinute < latestEnd {
                        latestEnd = scheduled[j].startMinute
                    }
                }
                j += 1
            }

            let chosenEnd: Int
            if usesOven(step.resource) {
                chosenEnd = findLatestValidOvenEnd(
                    existing: scheduled,
                    duration: step.durationMinutes,
                    tempF: ovenTemp(step.resource),
                    latestEnd: latestEnd,
                    capacity: plan.ovenRackCapacity,
                    minBound: minStartSoFar
                )
            } else {
                chosenEnd = latestEnd
            }

            let chosenStart = chosenEnd - step.durationMinutes
            if chosenStart < plan.targetServeMinute - totalDuration {
                throw .scheduleOverflow
            }
            if chosenStart < minStartSoFar {
                minStartSoFar = chosenStart
            }
            scheduled.append(
                ScheduledStep(
                    id: step.id,
                    step: step,
                    startMinute: chosenStart,
                    endMinute: chosenEnd,
                    status: .pending
                )
            )
            k += 1
        }

        let sorted = sortChronologically(scheduled)
        return CookingSchedule(
            planID: plan.id,
            title: plan.title,
            targetServeMinute: plan.targetServeMinute,
            projectedServeMinute: plan.targetServeMinute,
            ovenRackCapacity: plan.ovenRackCapacity,
            entries: sorted
        )
    }

    /// Live Cooking Mode: updates a step's status (`.pending`, `.inProgress`, `.completed`)
    /// without altering any scheduled times or invariants.
    //@ contract Updates the status of the step matching stepID to newStatus while preserving planID, title, scheduled times, metadata, and all other steps' statuses; throws unknownStep if and only if stepID is not present in schedule.entries.
    //@ verify
    //@ ensures switch \result { case .success(let updated): exists(i: int, 0 <= i && i < schedule.entries.count && schedule.entries[i].id == stepID) && updated.planID == schedule.planID && updated.title == schedule.title && updated.entries.count == schedule.entries.count && updated.projectedServeMinute == schedule.projectedServeMinute && updated.targetServeMinute == schedule.targetServeMinute && updated.ovenRackCapacity == schedule.ovenRackCapacity && forall(i: int, 0 <= i && i < schedule.entries.count ==> updated.entries[i].id == schedule.entries[i].id && updated.entries[i].step == schedule.entries[i].step && updated.entries[i].startMinute == schedule.entries[i].startMinute && updated.entries[i].endMinute == schedule.entries[i].endMinute && (updated.entries[i].id == stepID ==> updated.entries[i].status == newStatus) && (updated.entries[i].id != stepID ==> updated.entries[i].status == schedule.entries[i].status)); case .failure(let e): e == .unknownStep && forall(i: int, 0 <= i && i < schedule.entries.count ==> schedule.entries[i].id != stepID) }
    public static func setStepStatus(
        _ schedule: CookingSchedule,
        stepID: UUID,
        status newStatus: StepStatus
    ) throws(TimelineError) -> CookingSchedule {
        var found = false
        var updated: [ScheduledStep] = []
        var i = 0
        while i < schedule.entries.count {
            //@ invariant 0 <= i && i <= schedule.entries.count
            //@ invariant updated.count == i
            //@ invariant found <==> exists(k: int, 0 <= k && k < i && schedule.entries[k].id == stepID)
            //@ invariant forall(k: int, 0 <= k && k < i ==> updated[k].id == schedule.entries[k].id && updated[k].step == schedule.entries[k].step && updated[k].startMinute == schedule.entries[k].startMinute && updated[k].endMinute == schedule.entries[k].endMinute && (updated[k].id == stepID ==> updated[k].status == newStatus) && (updated[k].id != stepID ==> updated[k].status == schedule.entries[k].status))
            //@ decreases schedule.entries.count - i
            let e = schedule.entries[i]
            if e.id == stepID {
                updated.append(
                    ScheduledStep(
                        id: e.id,
                        step: e.step,
                        startMinute: e.startMinute,
                        endMinute: e.endMinute,
                        status: newStatus
                    )
                )
                found = true
            } else {
                updated.append(e)
            }
            i += 1
        }
        if !found {
            throw .unknownStep
        }
        return CookingSchedule(
            planID: schedule.planID,
            title: schedule.title,
            targetServeMinute: schedule.targetServeMinute,
            projectedServeMinute: schedule.projectedServeMinute,
            ovenRackCapacity: schedule.ovenRackCapacity,
            entries: updated
        )
    }

    //@ contract On success, validates schedule bounds, distinct step IDs, positive extraMinutes, and existence of a non-completed target stepID, returning base entries with only the target step's duration and endMinute extended by extraMinutes (preserving dishName, title, dependencies, resource, status, and all other entries); may throw TimelineError on invalid input.
    //@ verify
    //@ ensures switch \result { case .success(let baseEntries): extraMinutes > 0 && extraMinutes <= 1_000_000_000 && schedule.ovenRackCapacity >= 1 && schedule.targetServeMinute >= -1_000_000_000 && schedule.targetServeMinute <= 1_000_000_000 && schedule.projectedServeMinute >= -1_000_000_000 && schedule.projectedServeMinute <= 1_000_000_000 && baseEntries.count == schedule.entries.count && baseEntries.count <= 10_000 && exists(t: int, 0 <= t && t < schedule.entries.count && schedule.entries[t].id == stepID && schedule.entries[t].status != .completed); case .failure: true }
    //@ ensures switch \result { case .success(let baseEntries): forall(k: int, 0 <= k && k < schedule.entries.count ==> schedule.entries[k].id == schedule.entries[k].step.id && baseEntries[k].id == schedule.entries[k].id && baseEntries[k].id == baseEntries[k].step.id && baseEntries[k].step.dishName == schedule.entries[k].step.dishName && baseEntries[k].step.title == schedule.entries[k].step.title && baseEntries[k].status == schedule.entries[k].status && baseEntries[k].step.dependencies == schedule.entries[k].step.dependencies && baseEntries[k].step.resource == schedule.entries[k].step.resource); case .failure: true }
    //@ ensures switch \result { case .success(let baseEntries): forall(k: int, 0 <= k && k < schedule.entries.count ==> baseEntries[k].startMinute == schedule.entries[k].startMinute && baseEntries[k].startMinute >= -2_000_000_000 && baseEntries[k].startMinute <= schedule.projectedServeMinute && baseEntries[k].step.durationMinutes > 0 && baseEntries[k].step.durationMinutes <= 1_000_000_000 && baseEntries[k].endMinute - baseEntries[k].startMinute == baseEntries[k].step.durationMinutes && baseEntries[k].endMinute >= schedule.entries[k].endMinute && baseEntries[k].endMinute <= 2_000_000_000 && (!usesOven(baseEntries[k].step.resource) || ovenTemp(baseEntries[k].step.resource) > 0)); case .failure: true }
    //@ ensures switch \result { case .success(let baseEntries): forall(a: int, forall(b: int, 0 <= a && a < schedule.entries.count && 0 <= b && b < schedule.entries.count && a != b ==> schedule.entries[a].id != schedule.entries[b].id && baseEntries[a].id != baseEntries[b].id)); case .failure: true }
    //@ ensures switch \result { case .success(let baseEntries): forall(k: int, 0 <= k && k < schedule.entries.count ==> (schedule.entries[k].id == stepID ==> schedule.entries[k].status != .completed && baseEntries[k].endMinute == schedule.entries[k].endMinute + extraMinutes && baseEntries[k].step.durationMinutes == schedule.entries[k].step.durationMinutes + extraMinutes) && (schedule.entries[k].id != stepID ==> baseEntries[k] == schedule.entries[k])); case .failure: true }
    private static func delayValidateAndBuildBase(
        _ schedule: CookingSchedule,
        stepID: UUID,
        extraMinutes: Int
    ) throws(TimelineError) -> [ScheduledStep] {
        if extraMinutes <= 0 {
            throw .nonPositiveDelay
        }
        if extraMinutes > 1_000_000_000 {
            throw .scheduleOverflow
        }
        if schedule.ovenRackCapacity < 1 {
            throw .invalidOvenRackCapacity
        }
        if schedule.targetServeMinute < -1_000_000_000 || schedule.targetServeMinute > 1_000_000_000 {
            throw .scheduleOverflow
        }
        if schedule.projectedServeMinute < -1_000_000_000 || schedule.projectedServeMinute > 1_000_000_000 {
            throw .scheduleOverflow
        }
        let n = schedule.entries.count
        if n > 10_000 {
            throw .scheduleOverflow
        }

        // Validate schedule entries, safe bounds FIRST (before subtracting end - start!), unique IDs, and locate target step.
        var idToIndex: [UUID: Int] = [:]
        var targetIndex = -1
        var totalDuration = extraMinutes
        var i = 0
        while i < n {
            //@ invariant 0 <= i && i <= n
            //@ invariant extraMinutes <= totalDuration && totalDuration <= 2_000_000_000
            //@ invariant targetIndex == -1 || (0 <= targetIndex && targetIndex < i && schedule.entries[targetIndex].id == stepID)
            //@ invariant forall(k: int, 0 <= k && k < i ==> schedule.entries[k].id == schedule.entries[k].step.id && schedule.entries[k].step.durationMinutes > 0 && schedule.entries[k].step.durationMinutes <= 1_000_000_000 && schedule.entries[k].endMinute - schedule.entries[k].startMinute == schedule.entries[k].step.durationMinutes && schedule.entries[k].startMinute >= -2_000_000_000 && schedule.entries[k].endMinute <= 1_000_000_000 && schedule.entries[k].endMinute <= schedule.projectedServeMinute && (!usesOven(schedule.entries[k].step.resource) || ovenTemp(schedule.entries[k].step.resource) > 0))
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < i && 0 <= b && b < i && a != b ==> schedule.entries[a].id != schedule.entries[b].id))
            //@ invariant forall(k: int, 0 <= k && k < i ==> idToIndex[schedule.entries[k].id] == k)
            //@ invariant idToIndex.count <= i
            //@ decreases n - i
            let e = schedule.entries[i]
            if e.startMinute < -2_000_000_000 || e.startMinute > 1_000_000_000 || e.endMinute < -2_000_000_000 || e.endMinute > 1_000_000_000 {
                throw .scheduleOverflow
            }
            if e.id != e.step.id || e.step.durationMinutes <= 0 || e.endMinute - e.startMinute != e.step.durationMinutes || e.endMinute > schedule.projectedServeMinute {
                throw .invalidScheduleState
            }
            if e.step.durationMinutes > 1_000_000_000 || e.step.durationMinutes > 2_000_000_000 - totalDuration {
                throw .scheduleOverflow
            }
            if usesOven(e.step.resource) && ovenTemp(e.step.resource) <= 0 {
                throw .nonPositiveOvenTemperature
            }
            if idToIndex[e.id] != nil {
                throw .duplicateStepID
            }
            idToIndex[e.id] = i
            totalDuration += e.step.durationMinutes
            if e.id == stepID {
                targetIndex = i
            }
            i += 1
        }

        if targetIndex < 0 {
            throw .unknownStep
        }
        if schedule.entries[targetIndex].status == .completed {
            throw .cannotDelayCompletedStep
        }

        var baseEntries: [ScheduledStep] = []
        var bi = 0
        while bi < n {
            //@ invariant 0 <= bi && bi <= n && baseEntries.count == bi
            //@ invariant forall(k: int, 0 <= k && k < bi ==> baseEntries[k].id == schedule.entries[k].id && baseEntries[k].id == baseEntries[k].step.id && baseEntries[k].step.dishName == schedule.entries[k].step.dishName && baseEntries[k].step.title == schedule.entries[k].step.title && baseEntries[k].status == schedule.entries[k].status && baseEntries[k].step.dependencies == schedule.entries[k].step.dependencies && baseEntries[k].step.resource == schedule.entries[k].step.resource)
            //@ invariant forall(k: int, 0 <= k && k < bi ==> baseEntries[k].startMinute == schedule.entries[k].startMinute && baseEntries[k].startMinute >= -2_000_000_000 && baseEntries[k].startMinute <= schedule.projectedServeMinute && baseEntries[k].step.durationMinutes > 0 && baseEntries[k].step.durationMinutes <= 1_000_000_000 && baseEntries[k].endMinute - baseEntries[k].startMinute == baseEntries[k].step.durationMinutes && baseEntries[k].endMinute >= schedule.entries[k].endMinute && baseEntries[k].endMinute <= 2_000_000_000 && (!usesOven(baseEntries[k].step.resource) || ovenTemp(baseEntries[k].step.resource) > 0))
            //@ invariant forall(k: int, 0 <= k && k < bi ==> (schedule.entries[k].id == stepID ==> baseEntries[k].endMinute == schedule.entries[k].endMinute + extraMinutes && baseEntries[k].step.durationMinutes == schedule.entries[k].step.durationMinutes + extraMinutes) && (schedule.entries[k].id != stepID ==> baseEntries[k] == schedule.entries[k]))
            //@ decreases n - bi
            let e = schedule.entries[bi]
            if bi == targetIndex {
                if e.step.durationMinutes > 1_000_000_000 - extraMinutes {
                    throw .scheduleOverflow
                }
                let newDur = e.step.durationMinutes + extraMinutes
                let updatedStep = CookingStep(
                    id: e.step.id,
                    dishName: e.step.dishName,
                    title: e.step.title,
                    durationMinutes: newDur,
                    dependencies: e.step.dependencies,
                    resource: e.step.resource
                )
                baseEntries.append(
                    ScheduledStep(
                        id: e.id,
                        step: updatedStep,
                        startMinute: e.startMinute,
                        endMinute: e.startMinute + newDur,
                        status: e.status
                    )
                )
            } else {
                baseEntries.append(e)
            }
            bi += 1
        }
        return baseEntries
    }

    //@ contract On success, computes a forward topological permutation of indices 0..<baseEntries.count where every dependency present in baseEntries appears earlier than its dependent; may throw dependencyCycle if a cycle exists.
    //@ verify
    //@ ensures switch \result { case .success(let fwdTopo): fwdTopo.count == baseEntries.count && forall(k: int, 0 <= k && k < fwdTopo.count ==> 0 <= fwdTopo[k] && fwdTopo[k] < baseEntries.count) && forall(a: int, forall(b: int, 0 <= a && a < fwdTopo.count && 0 <= b && b < fwdTopo.count && a != b ==> fwdTopo[a] != fwdTopo[b])) && forall(a: int, forall(b: int, 0 <= a && a < fwdTopo.count && 0 <= b && b < fwdTopo.count && baseEntries[fwdTopo[a]].step.dependencies.contains(baseEntries[fwdTopo[b]].id) ==> b < a)); case .failure(let e): e == .dependencyCycle }
    private static func delayComputeForwardTopo(
        _ baseEntries: [ScheduledStep]
    ) throws(TimelineError) -> [Int] {
        let n = baseEntries.count
        var isPlacedTopo: [Bool] = []
        var ti = 0
        while ti < n {
            //@ invariant 0 <= ti && ti <= n && isPlacedTopo.count == ti
            //@ invariant forall(k: int, 0 <= k && k < ti ==> !isPlacedTopo[k])
            //@ decreases n - ti
            isPlacedTopo.append(false)
            ti += 1
        }
        var fwdTopo: [Int] = []
        while fwdTopo.count < n {
            //@ invariant 0 <= fwdTopo.count && fwdTopo.count <= n && isPlacedTopo.count == n
            //@ invariant forall(k: int, 0 <= k && k < fwdTopo.count ==> 0 <= fwdTopo[k] && fwdTopo[k] < n && isPlacedTopo[fwdTopo[k]])
            //@ invariant forall(k: int, 0 <= k && k < n ==> (isPlacedTopo[k] <==> exists(p: int, 0 <= p && p < fwdTopo.count && fwdTopo[p] == k)))
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < fwdTopo.count && 0 <= b && b < fwdTopo.count && a != b ==> fwdTopo[a] != fwdTopo[b]))
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < fwdTopo.count && 0 <= b && b < fwdTopo.count && baseEntries[fwdTopo[a]].step.dependencies.contains(baseEntries[fwdTopo[b]].id) ==> b < a))
            //@ invariant forall(u: int, forall(v: int, 0 <= u && u < n && 0 <= v && v < n && isPlacedTopo[u] && !isPlacedTopo[v] ==> !baseEntries[u].step.dependencies.contains(baseEntries[v].id)))
            //@ decreases n - fwdTopo.count
            var chosen = -1
            var cand = 0
            while cand < n {
                //@ invariant 0 <= cand && cand <= n
                //@ invariant chosen == -1 || (0 <= chosen && chosen < cand && !isPlacedTopo[chosen] && forall(v: int, 0 <= v && v < n && !isPlacedTopo[v] ==> !baseEntries[chosen].step.dependencies.contains(baseEntries[v].id)))
                //@ decreases n - cand
                if !isPlacedTopo[cand] {
                    var hasUnplacedDep = false
                    var depIdx = 0
                    while depIdx < n {
                        //@ invariant 0 <= depIdx && depIdx <= n
                        //@ invariant !hasUnplacedDep ==> forall(v: int, 0 <= v && v < depIdx && !isPlacedTopo[v] ==> !baseEntries[cand].step.dependencies.contains(baseEntries[v].id))
                        //@ decreases n - depIdx
                        if !isPlacedTopo[depIdx] && baseEntries[cand].step.dependencies.contains(baseEntries[depIdx].id) {
                            hasUnplacedDep = true
                            break
                        }
                        depIdx += 1
                    }
                    if !hasUnplacedDep {
                        chosen = cand
                        break
                    }
                }
                cand += 1
            }
            if chosen < 0 {
                throw .dependencyCycle
            }
            isPlacedTopo[chosen] = true
            fwdTopo.append(chosen)
        }
        return fwdTopo
    }

    //@ contract Returns true if and only if some entry in the first count elements of entries has id equal to id.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires 0 <= count && count <= entries.count
    //@ ensures \result <==> exists(i: int, 0 <= i && i < count && entries[i].id == id)
    //@ decreases count
    public static func containsStepIDPrefix(_ entries: [ScheduledStep], id: UUID, count: Int) -> Bool {
        if count == 0 {
            return false
        }
        if entries[count - 1].id == id {
            return true
        }
        return containsStepIDPrefix(entries, id: id, count: count - 1)
    }

    //@ contract Returns true if and only if some entry in the first count elements of entries has step equal to step.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires 0 <= count && count <= entries.count
    //@ ensures \result <==> exists(i: int, 0 <= i && i < count && entries[i].step == step)
    //@ decreases count
    public static func containsStepPrefix(_ entries: [ScheduledStep], step: CookingStep, count: Int) -> Bool {
        if count == 0 {
            return false
        }
        if entries[count - 1].step == step {
            return true
        }
        return containsStepPrefix(entries, step: step, count: count - 1)
    }

    //@ contract Returns true if and only if some element in the first count elements of steps equals step.
    //@ verify
    //@ pure
    //@ opaque
    //@ requires 0 <= count && count <= steps.count
    //@ ensures \result <==> exists(i: int, 0 <= i && i < count && steps[i] == step)
    //@ decreases count
    public static func containsPlanStepPrefix(_ steps: [CookingStep], step: CookingStep, count: Int) -> Bool {
        if count == 0 {
            return false
        }
        if steps[count - 1] == step {
            return true
        }
        return containsPlanStepPrefix(steps, step: step, count: count - 1)
    }

    //@ contract On success, collects every non-pending (completed/inProgress) step from baseEntries into placed (in strictly increasing sourceIndices order, with maxEnd >= initialMaxEnd and >= every placed endMinute) while verifying no temperature conflicts and oven occupancy <= capacity; throws delayConflictsWithActiveStep on conflict.
    //@ verify
    //@ requires capacity >= 1
    //@ requires initialMaxEnd >= -1_000_000_000 && initialMaxEnd <= 1_000_000_000
    //@ requires forall(k: int, 0 <= k && k < baseEntries.count ==> baseEntries[k].id == baseEntries[k].step.id && baseEntries[k].step.durationMinutes > 0 && baseEntries[k].endMinute - baseEntries[k].startMinute == baseEntries[k].step.durationMinutes && baseEntries[k].endMinute <= 2_000_000_000 && (!usesOven(baseEntries[k].step.resource) || ovenTemp(baseEntries[k].step.resource) > 0))
    //@ requires forall(a: int, forall(b: int, 0 <= a && a < baseEntries.count && 0 <= b && b < baseEntries.count && a != b ==> baseEntries[a].id != baseEntries[b].id))
    //@ ensures switch \result { case .success(let out): out.placed.count <= baseEntries.count && out.sourceIndices.count == out.placed.count && out.maxEnd >= initialMaxEnd && out.maxEnd <= 2_000_000_000; case .failure(let e): e == .delayConflictsWithActiveStep }
    //@ ensures switch \result { case .success(let out): forall(a: int, 0 <= a && a < out.placed.count ==> out.placed[a].id == out.placed[a].step.id && out.placed[a].step.durationMinutes > 0 && out.placed[a].endMinute - out.placed[a].startMinute == out.placed[a].step.durationMinutes && out.placed[a].endMinute <= out.maxEnd && out.placed[a].status != .pending); case .failure: true }
    //@ ensures switch \result { case .success(let out): forall(a: int, forall(b: int, 0 <= a && a < out.placed.count && 0 <= b && b < out.placed.count && a != b ==> out.placed[a].id != out.placed[b].id && !hasTemperatureConflict(out.placed[a], out.placed[b]))); case .failure: true }
    //@ ensures switch \result { case .success(let out): forall(p: int, 0 <= p && p < out.placed.count ==> 0 <= out.sourceIndices[p] && out.sourceIndices[p] < baseEntries.count && baseEntries[out.sourceIndices[p]].status != .pending && out.placed[p] == baseEntries[out.sourceIndices[p]]) && forall(p: int, 0 <= p && p + 1 < out.sourceIndices.count ==> out.sourceIndices[p] < out.sourceIndices[p + 1]) && forall(k: int, 0 <= k && k < baseEntries.count && baseEntries[k].status != .pending ==> exists(p: int, 0 <= p && p < out.placed.count && out.sourceIndices[p] == k)); case .failure: true }
    //@ ensures switch \result { case .success(let out): forall(t: int, -9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807 ==> activeOvenCountPrefix(out.placed, minute: t, count: out.placed.count) <= capacity); case .failure: true }
    private static func delayPlaceFixedSteps(
        _ baseEntries: [ScheduledStep],
        capacity: Int,
        initialMaxEnd: Int
    ) throws(TimelineError) -> (placed: [ScheduledStep], sourceIndices: [Int], maxEnd: Int) {
        let n = baseEntries.count
        var placed: [ScheduledStep] = []
        var sourceIndices: [Int] = []
        var maxEndSoFar = initialMaxEnd
        var fi = 0
        while fi < n {
            //@ invariant 0 <= fi && fi <= n && placed.count <= fi && sourceIndices.count == placed.count
            //@ invariant maxEndSoFar >= initialMaxEnd && maxEndSoFar <= 2_000_000_000
            //@ invariant forall(a: int, 0 <= a && a < placed.count ==> placed[a].id == placed[a].step.id && placed[a].step.durationMinutes > 0 && placed[a].endMinute - placed[a].startMinute == placed[a].step.durationMinutes && placed[a].endMinute <= maxEndSoFar && placed[a].status != .pending)
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < placed.count && 0 <= b && b < placed.count && a != b ==> placed[a].id != placed[b].id && !hasTemperatureConflict(placed[a], placed[b])))
            //@ invariant forall(p: int, 0 <= p && p < placed.count ==> 0 <= sourceIndices[p] && sourceIndices[p] < fi && baseEntries[sourceIndices[p]].status != .pending && placed[p] == baseEntries[sourceIndices[p]])
            //@ invariant forall(p: int, 0 <= p && p + 1 < sourceIndices.count ==> sourceIndices[p] < sourceIndices[p + 1])
            //@ invariant forall(k: int, 0 <= k && k < fi && baseEntries[k].status != .pending ==> exists(p: int, 0 <= p && p < placed.count && sourceIndices[p] == k))
            //@ invariant forall(t: int, -9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807 ==> activeOvenCountPrefix(placed, minute: t, count: placed.count) <= capacity)
            //@ decreases n - fi
            let entry = baseEntries[fi]
            if entry.status != .pending {
                var ci = 0
                while ci < placed.count {
                    //@ invariant 0 <= ci && ci <= placed.count
                    //@ invariant forall(k: int, 0 <= k && k < ci ==> !hasTemperatureConflict(placed[k], entry))
                    //@ decreases placed.count - ci
                    if hasTemperatureConflict(placed[ci], entry) {
                        throw .delayConflictsWithActiveStep
                    }
                    ci += 1
                }
                if usesOven(entry.step.resource) {
                    let occ0 = ovenOccupancyWithMinEnd(placed, at: entry.startMinute)
                    if occ0.count >= capacity {
                        throw .delayConflictsWithActiveStep
                    }
                    var oi = 0
                    while oi < placed.count {
                        //@ invariant 0 <= oi && oi <= placed.count
                        //@ invariant forall(k: int, 0 <= k && k < oi ==> !(usesOven(placed[k].step.resource) && entry.startMinute <= placed[k].startMinute && placed[k].startMinute < entry.endMinute && activeOvenCountPrefix(placed, minute: placed[k].startMinute, count: placed.count) >= capacity))
                        //@ decreases placed.count - oi
                        let pe = placed[oi]
                        if usesOven(pe.step.resource) && entry.startMinute <= pe.startMinute && pe.startMinute < entry.endMinute {
                            let occ = ovenOccupancyWithMinEnd(placed, at: pe.startMinute)
                            if occ.count >= capacity {
                                throw .delayConflictsWithActiveStep
                            }
                        }
                        oi += 1
                    }
                }
                if entry.endMinute > maxEndSoFar {
                    maxEndSoFar = entry.endMinute
                }
                placed.append(entry)
                sourceIndices.append(fi)
            }
            fi += 1
        }
        return (placed: placed, sourceIndices: sourceIndices, maxEnd: maxEndSoFar)
    }

    /// Live Cooking Mode: adds `extraMinutes > 0` delay to a non-completed step and ripple-shifts
    /// downstream dependents and oven-conflicting pending steps forward while preserving:
    /// - completed steps (unchanged),
    /// - already-started in-progress steps (unchanged `startMinute`, non-delayed steps unmoved),
    /// - exact durations, DAG precedence, single-oven temperature & rack capacity at every minute,
    /// - monotonic `projectedServeMinute >= schedule.projectedServeMinute`.
    //@ contract On success, delays an existing non-completed target stepID by extraMinutes > 0 (extending its duration by extraMinutes while keeping every other step's duration, dependencies, resource, and metadata identical) and ripple-shifts pending steps forward while keeping completed and non-delayed inProgress steps unmoved, preserving all step IDs and statuses, DAG precedence, oven temperature/rack constraints, and monotonic projectedServeMinute; may throw TimelineError on invalid input or conflict.
    //@ verify
    //@ ensures switch \result { case .success(let s): extraMinutes > 0 && exists(t: int, 0 <= t && t < schedule.entries.count && schedule.entries[t].id == stepID && schedule.entries[t].status != .completed) && s.entries.count == schedule.entries.count && s.ovenRackCapacity == schedule.ovenRackCapacity && s.targetServeMinute == schedule.targetServeMinute && s.projectedServeMinute >= schedule.projectedServeMinute && s.projectedServeMinute >= s.targetServeMinute; case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, 0 <= i && i < s.entries.count ==> s.entries[i].id == s.entries[i].step.id && s.entries[i].endMinute - s.entries[i].startMinute == s.entries[i].step.durationMinutes && s.entries[i].step.durationMinutes > 0 && s.entries[i].endMinute <= s.projectedServeMinute); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && i != j ==> s.entries[i].id != s.entries[j].id)); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && s.entries[i].step.dependencies.contains(s.entries[j].id) ==> s.entries[j].endMinute <= s.entries[i].startMinute)); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(i: int, forall(j: int, 0 <= i && i < s.entries.count && 0 <= j && j < s.entries.count && i != j ==> !hasTemperatureConflict(s.entries[i], s.entries[j]))); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(t: int, -9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807 ==> activeOvenCountPrefix(s.entries, minute: t, count: s.entries.count) <= schedule.ovenRackCapacity); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(a: int, 0 <= a && a < schedule.entries.count ==> containsStepIDPrefix(s.entries, id: schedule.entries[a].id, count: s.entries.count)); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(a: int, forall(b: int, 0 <= a && a < schedule.entries.count && 0 <= b && b < s.entries.count && s.entries[b].id == schedule.entries[a].id ==> s.entries[b].status == schedule.entries[a].status && s.entries[b].startMinute >= schedule.entries[a].startMinute && s.entries[b].endMinute >= schedule.entries[a].endMinute && (schedule.entries[a].status == .completed ==> s.entries[b].startMinute == schedule.entries[a].startMinute && s.entries[b].endMinute == schedule.entries[a].endMinute) && (schedule.entries[a].status == .inProgress && schedule.entries[a].id != stepID ==> s.entries[b].startMinute == schedule.entries[a].startMinute && s.entries[b].endMinute == schedule.entries[a].endMinute) && (schedule.entries[a].status == .inProgress && schedule.entries[a].id == stepID ==> s.entries[b].startMinute == schedule.entries[a].startMinute && s.entries[b].endMinute == schedule.entries[a].endMinute + extraMinutes))); case .failure: true }
    //@ ensures switch \result { case .success(let s): forall(a: int, forall(b: int, 0 <= a && a < schedule.entries.count && 0 <= b && b < s.entries.count && s.entries[b].id == schedule.entries[a].id ==> s.entries[b].step.dependencies == schedule.entries[a].step.dependencies && s.entries[b].step.resource == schedule.entries[a].step.resource && s.entries[b].step.dishName == schedule.entries[a].step.dishName && s.entries[b].step.title == schedule.entries[a].step.title && (schedule.entries[a].id == stepID ==> s.entries[b].step.durationMinutes == schedule.entries[a].step.durationMinutes + extraMinutes) && (schedule.entries[a].id != stepID ==> s.entries[b].step.durationMinutes == schedule.entries[a].step.durationMinutes))); case .failure: true }
    public static func delayStep(
        _ schedule: CookingSchedule,
        stepID: UUID,
        extraMinutes: Int
    ) throws(TimelineError) -> CookingSchedule {
        let baseEntries = try delayValidateAndBuildBase(schedule, stepID: stepID, extraMinutes: extraMinutes)
        let n = baseEntries.count
        let fwdTopo = try delayComputeForwardTopo(baseEntries)

        var initialMaxEnd = schedule.targetServeMinute
        if schedule.projectedServeMinute > initialMaxEnd {
            initialMaxEnd = schedule.projectedServeMinute
        }
        let fixedOut = try delayPlaceFixedSteps(baseEntries, capacity: schedule.ovenRackCapacity, initialMaxEnd: initialMaxEnd)
        var placed = fixedOut.placed
        var placedIndices = fixedOut.sourceIndices
        var placedTopoPos: [Int] = []
        var piInit = 0
        while piInit < placed.count {
            //@ invariant 0 <= piInit && piInit <= placed.count && placedTopoPos.count == piInit
            //@ decreases placed.count - piInit
            placedTopoPos.append(-1)
            piInit += 1
        }
        var maxEndSoFar = fixedOut.maxEnd

        // Place all movable (.pending) steps in forward topological order.
        var mi = 0
        while mi < n {
            //@ invariant 0 <= mi && mi <= n && placed.count <= n && placedIndices.count == placed.count && placedTopoPos.count == placed.count
            //@ invariant maxEndSoFar >= schedule.targetServeMinute && maxEndSoFar >= schedule.projectedServeMinute && maxEndSoFar <= 3_000_000_000
            //@ invariant forall(a: int, 0 <= a && a < placed.count ==> placed[a].id == placed[a].step.id && placed[a].step.durationMinutes > 0 && placed[a].endMinute - placed[a].startMinute == placed[a].step.durationMinutes && placed[a].endMinute <= maxEndSoFar)
            //@ invariant forall(a: int, forall(b: int, 0 <= a && a < placed.count && 0 <= b && b < placed.count && a != b ==> placed[a].id != placed[b].id && !hasTemperatureConflict(placed[a], placed[b])))
            //@ invariant forall(p: int, 0 <= p && p < placed.count ==> 0 <= placedIndices[p] && placedIndices[p] < n && placed[p].id == baseEntries[placedIndices[p]].id && placed[p].step == baseEntries[placedIndices[p]].step && placed[p].status == baseEntries[placedIndices[p]].status && placed[p].startMinute >= baseEntries[placedIndices[p]].startMinute && placed[p].endMinute >= baseEntries[placedIndices[p]].endMinute && (baseEntries[placedIndices[p]].status != .pending ==> placed[p] == baseEntries[placedIndices[p]]) && (baseEntries[placedIndices[p]].status == .pending ==> 0 <= placedTopoPos[p] && placedTopoPos[p] < mi && fwdTopo[placedTopoPos[p]] == placedIndices[p]))
            //@ invariant forall(t: int, -9_223_372_036_854_775_808 <= t && t <= 9_223_372_036_854_775_807 ==> activeOvenCountPrefix(placed, minute: t, count: placed.count) <= schedule.ovenRackCapacity)
            //@ decreases n - mi
            let idx = fwdTopo[mi]
            let entry = baseEntries[idx]
            if entry.status == .pending {
                var earliestStart = entry.startMinute
                var dj = 0
                while dj < placed.count {
                    //@ invariant 0 <= dj && dj <= placed.count
                    //@ invariant entry.startMinute <= earliestStart && earliestStart <= maxEndSoFar
                    //@ invariant forall(k: int, 0 <= k && k < dj && entry.step.dependencies.contains(placed[k].id) ==> placed[k].endMinute <= earliestStart)
                    //@ decreases placed.count - dj
                    if entry.step.dependencies.contains(placed[dj].id) {
                        if placed[dj].endMinute > earliestStart {
                            earliestStart = placed[dj].endMinute
                        }
                    }
                    dj += 1
                }

                let chosenStart: Int
                if usesOven(entry.step.resource) {
                    chosenStart = findEarliestValidOvenStart(
                        existing: placed,
                        duration: entry.step.durationMinutes,
                        tempF: ovenTemp(entry.step.resource),
                        earliestStart: earliestStart,
                        capacity: schedule.ovenRackCapacity,
                        maxBound: maxEndSoFar
                    )
                } else {
                    chosenStart = earliestStart
                }

                if chosenStart > 3_000_000_000 - entry.step.durationMinutes {
                    throw .scheduleOverflow
                }
                let chosenEnd = chosenStart + entry.step.durationMinutes
                if chosenEnd > maxEndSoFar {
                    maxEndSoFar = chosenEnd
                }
                placed.append(
                    ScheduledStep(
                        id: entry.id,
                        step: entry.step,
                        startMinute: chosenStart,
                        endMinute: chosenEnd,
                        status: .pending
                    )
                )
                placedIndices.append(idx)
                placedTopoPos.append(mi)
            }
            mi += 1
        }

        if placed.count != n {
            throw .invalidScheduleState
        }

        // Verify full DAG precedence across all placed steps (catches any fixed step whose dependency shifted past it).
        var a = 0
        while a < placed.count {
            //@ invariant 0 <= a && a <= placed.count
            //@ invariant forall(x: int, forall(y: int, 0 <= x && x < a && 0 <= y && y < placed.count && placed[x].step.dependencies.contains(placed[y].id) ==> placed[y].endMinute <= placed[x].startMinute))
            //@ decreases placed.count - a
            var b = 0
            while b < placed.count {
                //@ invariant 0 <= b && b <= placed.count
                //@ invariant forall(y: int, 0 <= y && y < b && placed[a].step.dependencies.contains(placed[y].id) ==> placed[y].endMinute <= placed[a].startMinute)
                //@ decreases placed.count - b
                if placed[a].step.dependencies.contains(placed[b].id) {
                    if placed[b].endMinute > placed[a].startMinute {
                        throw .delayConflictsWithActiveStep
                    }
                }
                b += 1
            }
            a += 1
        }

        let sorted = sortChronologically(placed)
        return CookingSchedule(
            planID: schedule.planID,
            title: schedule.title,
            targetServeMinute: schedule.targetServeMinute,
            projectedServeMinute: maxEndSoFar,
            ovenRackCapacity: schedule.ovenRackCapacity,
            entries: sorted
        )
    }

    /// Exact floor-division time decomposition supporting previous-day negative minutes.
    //@ contract Decomposes minute in [-2_000_000_000, 2_000_000_000] into (dayOffset, hour24, minuteOfHour) with 0 <= hour24 < 24, 0 <= minuteOfHour < 60, and dayOffset*1440 + hour24*60 + minuteOfHour == minute.
    //@ verify
    //@ pure
    //@ requires minute >= -2_000_000_000 && minute <= 2_000_000_000
    //@ ensures 0 <= \result.hour24 && \result.hour24 < 24
    //@ ensures 0 <= \result.minuteOfHour && \result.minuteOfHour < 60
    //@ ensures \result.dayOffset * 1440 + \result.hour24 * 60 + \result.minuteOfHour == minute
    public static func decomposeMinute(_ minute: Int) -> (dayOffset: Int, hour24: Int, minuteOfHour: Int) {
        let rem = minute % 1440
        let dayOffset: Int
        let minuteInDay: Int
        if rem < 0 {
            dayOffset = (minute / 1440) - 1
            minuteInDay = rem + 1440
        } else {
            dayOffset = minute / 1440
            minuteInDay = rem
        }
        let hour24 = minuteInDay / 60
        let minuteOfHour = minuteInDay % 60
        return (dayOffset: dayOffset, hour24: hour24, minuteOfHour: minuteOfHour)
    }
}
