# Guarantees: QuotaCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **9** verified contracts: 9 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `BookingState.confirmedCount` | Returns the number of bookings in this state matching slotId. | ✅ confirmed |
| `BookingState.reduce` | Applies action to a valid booking state and returns a valid next state together with its effects. | ✅ confirmed |
| `countConfirmedImperative` | Counts bookings matching slotId, returning the exact count matching bookings.filter { $0.slotId == slotId }.count. | ✅ confirmed |
| `replay` | Replays a sequence of actions starting from a valid initial booking state, preserving isValid on the final state. | ✅ confirmed |
| `Slot.setStatus` | Updates the slot's status to newStatus without changing any other field. | ✅ confirmed |
| `History.commit` | Commits nextState as the new present state, pushing the prior present state onto past and clearing future. | ✅ confirmed |
| `History.undo` | Steps back to the most recent past state (moving present onto future), or returns self unchanged when undo is unavailable. | ✅ confirmed |
| `History.redo` | Steps forward to the next future state (moving present onto past), or returns self unchanged when redo is unavailable. | ✅ confirmed |
| `hasEntry` | Returns true if and only if items contains an element equal to target. | ✅ confirmed |

## Confirmed Guarantees

**Returns the number of bookings in this state matching slotId.** — `BookingState.confirmedCount`
```swift
public func confirmedCount(for slotId: String) -> Int
  ensures \result == self.bookings.filter { $0.slotId == slotId }.count
```
- Back-translation: For any booking state and slot ID, the result equals the number of entries in the state's bookings whose slotId equals the given ID. Flag: the name says 'confirmed', but the contract filters only on slotId. It does not check booking status, so any booking for the slot is counted, whatever its status, assuming bookings can hold non-confirmed entries (the contract does not show this).

**Applies action to a valid booking state and returns a valid next state together with its effects.** — `BookingState.reduce`
```swift
public func reduce(action: BookingAction) -> (BookingState, [BookingEffect])
  requires self.isValid
  ensures \result.0.isValid
```
- Back-translation: If the current state is valid (isValid), then the state returned after applying any booking action is also valid. The contract says nothing about how the state changes, whether the action has any effect, or what effects are returned. An implementation that always returned the input state unchanged would satisfy it. What 'valid' guarantees depends on the definition of isValid, which is not shown.

**Counts bookings matching slotId, returning the exact count matching bookings.filter { $0.slotId == slotId }.count.** — `countConfirmedImperative`
```swift
public func countConfirmedImperative(bookings: [Booking], slotId: String) -> Int
  ensures \result >= 0
  ensures \result <= bookings.count
  ensures \result == bookings.filter { $0.slotId == slotId }.count
```
- Back-translation: For any list of bookings and slot ID, the result is the number of bookings in the list whose slotId equals the given ID. It is also stated to be at least 0 and at most the length of the list. Both bounds already follow from the equality, so they add nothing. Flag: the name says 'Confirmed', but no confirmation status is checked.

**Replays a sequence of actions starting from a valid initial booking state, preserving isValid on the final state.** — `replay`
```swift
public func replay(initial: BookingState, actions: [BookingAction]) -> BookingState
  requires initial.isValid
  ensures \result.isValid
```
- Back-translation: Starting from a valid state, the state returned by replay with any list of actions is also valid. The contract does not say that the actions are applied, in what order, or how the result relates to them. Returning the initial state unchanged would satisfy it.

**Updates the slot's status to newStatus without changing any other field.** — `Slot.setStatus`
```swift
public mutating func setStatus(_ newStatus: SlotStatus)
  ensures self.status == newStatus
  ensures self.id == \old(self).id && self.title == \old(self).title && self.capacity == \old(self).capacity && self.tags == \old(self).tags
```
- Back-translation: After setting a slot's status, the status equals the new value, and the slot's id, title, capacity and tags are the same as before. Any other fields Slot may have are not mentioned.

**Commits nextState as the new present state, pushing the prior present state onto past and clearing future.** — `History.commit`
```swift
public func commit(_ nextState: State) -> History<State>
  ensures \result.present == nextState
  ensures \result.past == self.past + [self.present]
  ensures \result.past.count == self.past.count + 1
  ensures \result.future.isEmpty
```
- Back-translation: Committing a new state returns a history whose present is that state. Its past is the old past with the old present appended at the end, so the past is one element longer, and its future is empty. The length clause already follows from the append clause.

**Steps back to the most recent past state (moving present onto future), or returns self unchanged when undo is unavailable.** — `History.undo`
```swift
public func undo() -> History<State>
  ensures !self.canUndo ==> \result == self
  ensures self.canUndo ==> (\result.present == self.past[self.past.count - 1] && \result.past == Array(self.past.prefix(self.past.count - 1)) && \result.future == [self.present] + self.future)
```
- Back-translation: If the history cannot undo (canUndo is false), undo returns it unchanged. If it can, the new present is the last element of the old past, the new past is the old past without that last element, and the new future is the old present followed by the old future. The contract does not define canUndo. In particular, it does not itself state that canUndo means the past is non-empty, which the indexing relies on.

**Steps forward to the next future state (moving present onto past), or returns self unchanged when redo is unavailable.** — `History.redo`
```swift
public func redo() -> History<State>
  ensures !self.canRedo ==> \result == self
  ensures self.canRedo ==> (\result.present == self.future[0] && \result.future == Array(self.future.dropFirst()) && \result.past == self.past + [self.present])
```
- Back-translation: If the history cannot redo (canRedo is false), redo returns it unchanged. If it can, the new present is the first element of the old future, the new future is the old future without that first element, and the new past is the old past with the old present appended. The contract does not define canRedo. It does not itself state that canRedo means the future is non-empty, which the indexing relies on.

**Returns true if and only if items contains an element equal to target.** — `hasEntry`
```swift
public func hasEntry<T: Equatable>(in items: [T], matching target: T) -> Bool
  ensures \result == items.contains(target)
```
- Back-translation: The result is true exactly when the list contains the target, as determined by items.contains(target). This fully determines the output, but it is stated directly in terms of the standard library's contains. If the body is just that call, the contract follows trivially from it; the body is not shown.

