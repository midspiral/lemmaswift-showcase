// Randomized-yet-regular scheduler:
// - Stratified jittered windows anchor long-run spacing to `policy.intervalMinutes`
//   while still randomizing exact delivery times inside each window.
// - Minimum-gap clamping prevents clumping across window boundaries.
// - Quiet-window projection guarantees reminders never fire during quiet hours.
// - Shuffle-bag deck rotation guarantees fair coverage and avoids back-to-back repeats.

// Pure Park-Miller multiplicative PRNG step over [1, 2147483646].
//@ contract Returns a normalized PRNG seed in the inclusive range [1, 2147483646] for any integer seed.
//@ verify
//@ pure
//@ ensures 1 <= \result && \result < 2147483647
public func nextPrngSeed(_ seed: Int) -> Int {
  let normalized = ((seed % 2147483646) + 2147483646) % 2147483646 + 1
  let stepped = (normalized * 48271) % 2147483647
  return stepped == 0 ? 1 : stepped
}

//@ contract Given a positive bound, returns a pseudo-random index in the range [0, bound).
//@ verify
//@ pure
//@ requires bound > 0
//@ ensures 0 <= \result && \result < bound
public func prngIndex(_ seed: Int, bound: Int) -> Int {
  let next = nextPrngSeed(seed)
  return next % bound
}

//@ contract Maps a non-negative epoch minute to minute % 1440 in [0, 1440).
//@ verify
//@ pure
//@ requires minute >= 0
//@ ensures 0 <= \result && \result < 1440
//@ ensures \result == minute % 1440
public func minuteOfDay(_ minute: Int) -> Int {
  return minute % 1440
}

// Push a candidate epoch minute forward out of quiet hours if needed.
//@ contract Projects a non-negative candidate minute forward by less than one day (1440 minutes) so the resulting minute is >= candidateMinute and falls outside the valid quiet window.
//@ verify
//@ pure
//@ requires candidateMinute >= 0
//@ requires quiet.isValid
//@ ensures \result >= candidateMinute
//@ ensures \result < candidateMinute + 1440
//@ ensures !quiet.contains(minuteOfDay: minuteOfDay(\result))
public func projectOutOfQuietHours(_ candidateMinute: Int, quiet: QuietWindow) -> Int {
  let mod = minuteOfDay(candidateMinute)
  if !quiet.contains(minuteOfDay: mod) {
    return candidateMinute
  }
  if quiet.startMinute < quiet.endMinute {
    return candidateMinute + (quiet.endMinute - mod)
  } else {
    if mod >= quiet.startMinute {
      return candidateMinute + (1440 - mod) + quiet.endMinute
    } else {
      return candidateMinute + (quiet.endMinute - mod)
    }
  }
}

// Compute the randomized fire minute for stratified window `windowIndex`.
// Window k covers [anchorMinute + k * interval, anchorMinute + (k + 1) * interval).
// Within that window, the target lies inside [center - halfSpan, center + halfSpan],
// where halfSpan = (interval * jitterPercent) / 100.
//@ contract Computes a fire minute (and next PRNG seed) for the given non-negative window index under a valid policy, guaranteeing the fire minute is at or after the window start, outside quiet hours, and at least minGapMinutes after lastScheduledAt when present.
//@ verify
//@ pure
//@ requires policy.isValid
//@ requires anchorMinute >= 0
//@ requires windowIndex >= 0
//@ ensures \result.0 >= anchorMinute + windowIndex * policy.intervalMinutes
//@ ensures !policy.quietWindow.contains(minuteOfDay: minuteOfDay(\result.0))
//@ ensures lastScheduledAt == nil || \result.0 >= lastScheduledAt! + policy.minGapMinutes
public func computeWindowFireMinute(
  anchorMinute: Int,
  windowIndex: Int,
  policy: SchedulePolicy,
  lastScheduledAt: Int?,
  seed: Int
) -> (Int, Int) {
  let interval = policy.intervalMinutes
  let windowStart = anchorMinute + windowIndex * interval
  let halfSpan = (interval * policy.jitterPercent) / 100
  let center = windowStart + interval / 2
  let low = center - halfSpan
  let width = 2 * halfSpan + 1
  let nextSeed = nextPrngSeed(seed)
  let offset = nextSeed % width
  let rawCandidate = low + offset
  let floored: Int
  if let prev = lastScheduledAt {
    let minAllowed = prev + policy.minGapMinutes
    floored = rawCandidate < minAllowed ? minAllowed : rawCandidate
  } else {
    floored = rawCandidate
  }
  let safeCandidate = floored < windowStart ? windowStart : floored
  let finalMinute = projectOutOfQuietHours(safeCandidate, quiet: policy.quietWindow)
  return (finalMinute, nextSeed)
}

// Helper: check whether all IDs in a deck are distinct.
//@ verify
//@ pure
//@ decreases ids.count
public func allIdsDistinct(_ ids: [Int]) -> Bool {
  guard let head = ids.first else { return true }
  let tail = Array(ids.dropFirst())
  return !tail.contains(head) && allIdsDistinct(tail)
}

// Eligible saying IDs in deterministic order (filtered from ordered catalog IDs).
//@ verify
//@ pure
public func eligibleSayingIds(
  order: [Int],
  sayings: Dictionary<Int, Saying>,
  activeTags: Set<String>
) -> [Int] {
  order.filter { id in
    if let saying = sayings[id] {
      return saying.isEligible(for: activeTags)
    } else {
      return false
    }
  }
}

// Keep only currently eligible IDs in the shuffle deck.
//@ verify
//@ pure
public func pruneDeck(
  _ deck: [Int],
  sayings: Dictionary<Int, Saying>,
  activeTags: Set<String>
) -> [Int] {
  deck.filter { id in
    if let saying = sayings[id] {
      return saying.isEligible(for: activeTags)
    } else {
      return false
    }
  }
}

// Draw the next saying ID from the shuffle bag, refilling when empty.
// Guarantees:
// - Returns nil iff no sayings are eligible.
// - Otherwise returns (chosenId, remainingDeck, nextSeed) where chosenId is eligible,
//   removed from remainingDeck, and differs from lastShownId whenever >= 2 choices exist.
//@ verify
//@ pure
public func drawNextSaying(
  deck: [Int],
  order: [Int],
  sayings: Dictionary<Int, Saying>,
  activeTags: Set<String>,
  lastShownId: Int?,
  seed: Int
) -> (Int?, [Int], Int) {
  let pruned = pruneDeck(deck, sayings: sayings, activeTags: activeTags)
  let activeDeck = pruned.isEmpty ? eligibleSayingIds(order: order, sayings: sayings, activeTags: activeTags) : pruned
  if activeDeck.isEmpty {
    return (nil, [], seed)
  }
  let nextSeed = nextPrngSeed(seed)
  let rawIdx = nextSeed % activeDeck.count
  let chosenIdx: Int
  if let prev = lastShownId, activeDeck.count > 1, activeDeck[rawIdx] == prev {
    chosenIdx = (rawIdx + 1) % activeDeck.count
  } else {
    chosenIdx = rawIdx
  }
  let chosenId = activeDeck[chosenIdx]
  let remaining = Array(activeDeck.prefix(chosenIdx)) + Array(activeDeck.dropFirst(chosenIdx + 1))
  return (chosenId, remaining, nextSeed)
}
