# Guarantees: SayingsCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **13** verified contracts: 13 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `AppState.initial` | Creates a valid initial AppState anchored at non-negative anchorMinute with empty sayings, order, deck, and upcoming lists. | ✅ confirmed |
| `AppState.scheduleOne` | Schedules one upcoming reminder from a valid AppState, returning a valid state: either nil (leaving state unchanged when no saying is drawn) or a newly scheduled reminder appended to upcoming. | ✅ confirmed |
| `AppState.planUpcomingBatch` | Plans up to count (non-negative) upcoming reminders from a valid AppState, preserving validity and all existing upcoming reminders as a prefix while appending between 0 and count reminders. | ✅ confirmed |
| `AppState.reduce` | Applies an AppAction to a valid AppState and returns a valid next state together with its side effects. | ✅ confirmed |
| `CadencePreset.defaultIntervalMinutes` | Returns a strictly positive default reminder interval in minutes for this cadence preset. | ✅ confirmed |
| `Saying.recordedDelivery` | Records a delivery at nowMinute on a valid saying, returning a valid saying with shownCount incremented by 1 and lastShownAt set to nowMinute. | ✅ confirmed |
| `QuietWindow.quietLengthMinutes` | Returns the duration in minutes of a valid quiet window in [0, 1440): 0 if startMinute == endMinute, endMinute - startMinute if startMinute < endMinute, and (1440 - startMinute) + endMinute if wrapping overnight. | ✅ confirmed |
| `SchedulePolicy.defaultPolicy` | Returns a valid default SchedulePolicy. | ✅ confirmed |
| `nextPrngSeed` | Returns a normalized PRNG seed in the inclusive range [1, 2147483646] for any integer seed. | ✅ confirmed |
| `prngIndex` | Given a positive bound, returns a pseudo-random index in the range [0, bound). | ✅ confirmed |
| `minuteOfDay` | Maps a non-negative epoch minute to minute % 1440 in [0, 1440). | ✅ confirmed |
| `projectOutOfQuietHours` | Projects a non-negative candidate minute forward by less than one day (1440 minutes) so the resulting minute is >= candidateMinute and falls outside the valid quiet window. | ✅ confirmed |
| `computeWindowFireMinute` | Computes a fire minute (and next PRNG seed) for the given non-negative window index under a valid policy, guaranteeing the fire minute is at or after the window start, outside quiet hours, and at least minGapMinutes after lastScheduledAt when present. | ✅ confirmed |

## Confirmed Guarantees

**Creates a valid initial AppState anchored at non-negative anchorMinute with empty sayings, order, deck, and upcoming lists.** — `AppState.initial`
```swift
public static func initial(anchorMinute: Int, seed: Int) -> AppState
  requires anchorMinute >= 0
  ensures \result.isValid
  ensures \result.anchorMinute == anchorMinute
  ensures \result.sayings.isEmpty && \result.order.isEmpty && \result.deck.isEmpty && \result.upcoming.isEmpty
```
- Back-translation: For any non-negative anchorMinute and any integer seed, the returned state is valid, stores the given anchorMinute, and has empty sayings, order, deck and upcoming collections. The contract says nothing about how seed is used or what any other field contains.

**Schedules one upcoming reminder from a valid AppState, returning a valid state: either nil (leaving state unchanged when no saying is drawn) or a newly scheduled reminder appended to upcoming.** — `AppState.scheduleOne`
```swift
public func scheduleOne(nowMinute: Int) -> (AppState, ScheduledReminder?)
  requires isValid
  ensures \result.0.isValid
  ensures switch \result.1 { case .some(let rem): \result.0.upcoming.count == upcoming.count + 1 && Array(\result.0.upcoming[0 ..< upcoming.count]) == upcoming && \result.0.upcoming[upcoming.count] == rem; case .none: \result.0 == self }
```
- Back-translation: Called on a valid state, this returns a valid state and an optional reminder. If a reminder is returned, the new upcoming list is the old one, unchanged and in order, with exactly that reminder added at the end. If no reminder is returned, the whole state equals the original. The contract does not say when a reminder is or is not produced, so always returning none with the state unchanged would satisfy it. It places no constraint on the reminder's contents or its relation to nowMinute, or on other fields when a reminder is added.

**Plans up to count (non-negative) upcoming reminders from a valid AppState, preserving validity and all existing upcoming reminders as a prefix while appending between 0 and count reminders.** — `AppState.planUpcomingBatch`
```swift
public func planUpcomingBatch(nowMinute: Int, count: Int) -> AppState
  requires isValid
  requires count >= 0
  ensures \result.isValid
  ensures \result.upcoming.count >= upcoming.count
  ensures \result.upcoming.count <= upcoming.count + count
  ensures Array(\result.upcoming[0 ..< upcoming.count]) == upcoming
```
- Back-translation: Called on a valid state with a non-negative count, this returns a valid state whose upcoming list starts with the entire previous list and has between 0 and count extra entries. It does not require that any entry be added, so returning the state unchanged would satisfy the contract. Nothing is said about the added entries, their relation to nowMinute, or other state fields.

**Applies an AppAction to a valid AppState and returns a valid next state together with its side effects.** — `AppState.reduce`
```swift
public func reduce(action: AppAction) -> (AppState, [AppEffect])
  requires isValid
  ensures \result.0.isValid
```
- Back-translation: Applying any action to a valid state yields a valid state. The contract says nothing about what the action changes or which effects are returned; ignoring the action and returning the same state would satisfy it.

**Returns a strictly positive default reminder interval in minutes for this cadence preset.** — `CadencePreset.defaultIntervalMinutes`
```swift
public var defaultIntervalMinutes: Int
  ensures \result > 0
```
- Back-translation: Every cadence preset has a default interval that is a positive number of minutes. The specific value for each preset is not stated.

**Records a delivery at nowMinute on a valid saying, returning a valid saying with shownCount incremented by 1 and lastShownAt set to nowMinute.** — `Saying.recordedDelivery`
```swift
public func recordedDelivery(at nowMinute: Int) -> Saying
  requires isValid
  ensures \result.isValid
  ensures \result.shownCount == shownCount + 1
  ensures \result.lastShownAt == nowMinute
```
- Back-translation: Recording a delivery on a valid saying gives a valid saying whose shown count is one higher than before and whose last-shown time is the supplied minute. The contract does not say that other fields, such as text or identity, are preserved. It does not require nowMinute to be non-negative or later than the previous last-shown time.

**Returns the duration in minutes of a valid quiet window in [0, 1440): 0 if startMinute == endMinute, endMinute - startMinute if startMinute < endMinute, and (1440 - startMinute) + endMinute if wrapping overnight.** — `QuietWindow.quietLengthMinutes`
```swift
public var quietLengthMinutes: Int
  requires isValid
  ensures 0 <= \result && \result < 1440
  ensures startMinute == endMinute ==> \result == 0
  ensures startMinute < endMinute ==> \result == endMinute - startMinute
  ensures startMinute > endMinute ==> \result == (1440 - startMinute) + endMinute
```
- Back-translation: For a valid quiet window, the length is from 0 to 1439 minutes. It is 0 when start equals end, end minus start when start is before end, and (1440 - start) + end when start is after end (wrapping past midnight). The three cases cover every possibility, so the value is completely determined. Equal start and end means length 0, not a full day.

**Returns a valid default SchedulePolicy.** — `SchedulePolicy.defaultPolicy`
```swift
public static var defaultPolicy: SchedulePolicy
  ensures \result.isValid
```
- Back-translation: The built-in default schedule policy is valid. None of its actual settings are stated.

**Returns a normalized PRNG seed in the inclusive range [1, 2147483646] for any integer seed.** — `nextPrngSeed`
```swift
public func nextPrngSeed(_ seed: Int) -> Int
  ensures 1 <= \result && \result < 2147483647
```
- Back-translation: For any integer seed, the next seed is between 1 and 2147483646 inclusive. The contract does not say how it is computed, that it differs from the input, or anything about randomness; always returning 1 would satisfy it.

**Given a positive bound, returns a pseudo-random index in the range [0, bound).** — `prngIndex`
```swift
public func prngIndex(_ seed: Int, bound: Int) -> Int
  requires bound > 0
  ensures 0 <= \result && \result < bound
```
- Back-translation: For any seed and positive bound, the returned index is at least 0 and less than bound. Nothing is said about which index is chosen or how indices are distributed; always returning 0 would satisfy it.

**Maps a non-negative epoch minute to minute % 1440 in [0, 1440).** — `minuteOfDay`
```swift
public func minuteOfDay(_ minute: Int) -> Int
  requires minute >= 0
  ensures 0 <= \result && \result < 1440
  ensures \result == minute % 1440
```
- Back-translation: For a non-negative minute count, the result is the remainder of that count divided by 1440, so it lies from 0 to 1439. The range clause is redundant because it already follows from the remainder equality for non-negative input. If the function body is just minute % 1440, the equality only restates the definition.

**Projects a non-negative candidate minute forward by less than one day (1440 minutes) so the resulting minute is >= candidateMinute and falls outside the valid quiet window.** — `projectOutOfQuietHours`
```swift
public func projectOutOfQuietHours(_ candidateMinute: Int, quiet: QuietWindow) -> Int
  requires candidateMinute >= 0
  requires quiet.isValid
  ensures \result >= candidateMinute
  ensures \result < candidateMinute + 1440
  ensures !quiet.contains(minuteOfDay: minuteOfDay(\result))
```
- Back-translation: Given a non-negative candidate minute and a valid quiet window, the result is no earlier than the candidate, less than 1440 minutes after it, and its minute of day is not contained in the quiet window. The contract does not say the result is the earliest such minute, or that a candidate already outside quiet hours is returned unchanged.

**Computes a fire minute (and next PRNG seed) for the given non-negative window index under a valid policy, guaranteeing the fire minute is at or after the window start, outside quiet hours, and at least minGapMinutes after lastScheduledAt when present.** — `computeWindowFireMinute`
```swift
public func computeWindowFireMinute(
  anchorMinute: Int,
  windowIndex: Int,
  policy: SchedulePolicy,
  lastScheduledAt: Int?,
  seed: Int
) -> (Int, Int)
  requires policy.isValid
  requires anchorMinute >= 0
  requires windowIndex >= 0
  ensures \result.0 >= anchorMinute + windowIndex * policy.intervalMinutes
  ensures !policy.quietWindow.contains(minuteOfDay: minuteOfDay(\result.0))
  ensures lastScheduledAt == nil || \result.0 >= lastScheduledAt! + policy.minGapMinutes
```
- Back-translation: For a valid policy and non-negative anchor and window index, the first returned number is at least anchorMinute + windowIndex * intervalMinutes, falls outside the policy's quiet window, and, if a previous scheduled time is given, is at least minGapMinutes after it. There is no upper bound, so the fire time need not lie within the indexed window or anywhere near it. The second returned number is completely unconstrained, and nothing says how seed affects either output.

