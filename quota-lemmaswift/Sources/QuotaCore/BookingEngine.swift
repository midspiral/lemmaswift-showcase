// Verified quota counting, invariants, and pure (BookingState, [BookingEffect]) reducer.

extension BookingState {
  //@ verify
  //@ pure
  public static var empty: BookingState {
    return BookingState(slots: [:], bookings: [])
  }

  //@ contract Returns the number of bookings in this state matching slotId.
  //@ verify
  //@ pure
  //@ ensures \result == self.bookings.filter { $0.slotId == slotId }.count
  public func confirmedCount(for slotId: String) -> Int {
    return bookings.filter { $0.slotId == slotId }.count
  }

  //@ verify
  //@ pure
  public func hasBooking(slotId: String, userId: String) -> Bool {
    return bookings.contains { $0.slotId == slotId && $0.userId == userId }
  }

  //@ verify
  //@ pure
  public func hasRoom(for slotId: String) -> Bool {
    guard let slot = slots[slotId] else { return false }
    return slot.isBookable && confirmedCount(for: slotId) < slot.capacity
  }

  //@ verify
  //@ pure
  public func bookedUsers(for slotId: String) -> [String] {
    return bookings.filter { $0.slotId == slotId }.map { $0.userId }
  }

  //@ verify
  //@ pure
  public func activeSlotIds() -> Set<String> {
    return Set(slots.keys)
  }

  // Structural booking invariant:
  // 1. Every booking references an existing slot.
  // 2. Every slot has non-negative capacity and never exceeds it (no overbooking).
  // 3. No duplicate (slotId, userId) bookings exist.
  //@ verify
  //@ pure
  public var isValid: Bool {
    let slotsValid = bookings.allSatisfy { booking in
      slots.keys.contains(booking.slotId)
    }
    return slotsValid && allBookingsUnique(bookings) && allCapacitiesRespected(slots: slots, bookings: bookings)
  }

  // Core pure reducer: returns (nextState, effects) tuple while preserving isValid!
  //@ contract Applies action to a valid booking state and returns a valid next state together with its effects.
  //@ verify
  //@ pure
  //@ requires self.isValid
  //@ ensures \result.0.isValid
  public func reduce(action: BookingAction) -> (BookingState, [BookingEffect]) {
    switch action {
    case .createSlot(let id, let title, let capacity):
      if slots[id] != nil || capacity < 0 {
        return (self, [])
      }
      var next = self
      var updatedSlots = next.slots
      updatedSlots[id] = Slot(id: id, title: title, capacity: capacity, status: .open, tags: [])
      next.slots = updatedSlots
      return (next, [])

    case .book(let slotId, let userId):
      guard let slot = slots[slotId] else {
        return (self, [.rejectedClosed(slotId: slotId, userId: userId)])
      }
      if hasBooking(slotId: slotId, userId: userId) {
        return (self, [.alreadyBooked(slotId: slotId, userId: userId)])
      }
      if !slot.isBookable {
        return (self, [.rejectedClosed(slotId: slotId, userId: userId)])
      }
      if confirmedCount(for: slotId) >= slot.capacity {
        return (self, [.rejectedFull(slotId: slotId, userId: userId)])
      }
      var next = self
      next.bookings = next.bookings + [Booking(slotId: slotId, userId: userId)]
      return (next, [.confirmed(slotId: slotId, userId: userId)])

    case .cancel(let slotId, let userId):
      if !hasBooking(slotId: slotId, userId: userId) {
        return (self, [])
      }
      var next = self
      next.bookings = bookings.filter { $0.slotId != slotId || $0.userId != userId }
      return (next, [.cancelled(slotId: slotId, userId: userId)])

    case .setStatus(let slotId, let status):
      guard var slot = slots[slotId] else {
        return (self, [])
      }
      slot.status = status
      var next = self
      var updatedSlots = next.slots
      updatedSlots[slotId] = slot
      next.slots = updatedSlots
      return (next, [])

    case .addTag(let slotId, let tag):
      guard let slot = slots[slotId] else {
        return (self, [])
      }
      var next = self
      var updatedSlots = next.slots
      updatedSlots[slotId] = slot.withTag(tag)
      next.slots = updatedSlots
      return (next, [])

    case .removeTag(let slotId, let tag):
      guard let slot = slots[slotId] else {
        return (self, [])
      }
      var next = self
      var updatedSlots = next.slots
      updatedSlots[slotId] = slot.withoutTag(tag)
      next.slots = updatedSlots
      return (next, [])
    }
  }
}

// ═══════════════════════════════════════════════════════════════
// Pure invariant predicates & imperative loop counter with ghost state
// ═══════════════════════════════════════════════════════════════

//@ verify
//@ pure
//@ decreases bookings.count
public func allBookingsUnique(_ bookings: [Booking]) -> Bool {
  guard let head = bookings.first else { return true }
  let tail = Array(bookings.dropFirst())
  return !tail.contains(head) && allBookingsUnique(tail)
}

//@ verify
//@ pure
public func allCapacitiesRespected(slots: [String: Slot], bookings: [Booking]) -> Bool {
  return bookings.allSatisfy { booking in
    switch slots[booking.slotId] {
    case .some(let slot):
      slot.capacity >= 0 && bookings.filter { $0.slotId == booking.slotId }.count <= slot.capacity
    case .none:
      false
    }
  }
}

// Imperative `for` loop with `+=` and `//@ ghost` variable proving agreement with filter count.
//@ contract Counts bookings matching slotId, returning the exact count matching bookings.filter { $0.slotId == slotId }.count.
//@ verify
//@ ensures \result >= 0
//@ ensures \result <= bookings.count
//@ ensures \result == bookings.filter { $0.slotId == slotId }.count
public func countConfirmedImperative(bookings: [Booking], slotId: String) -> Int {
  var total = 0
  //@ ghost let seen = 0
  //@ assert Array(bookings[0..<bookings.count]) == bookings
  for i in 0..<bookings.count {
    //@ invariant 0 <= total && total <= i
    //@ invariant seen == i
    //@ invariant total + Array(bookings[i..<bookings.count]).filter { $0.slotId == slotId }.count == bookings.filter { $0.slotId == slotId }.count
    if bookings[i].slotId == slotId {
      total += 1
    }
    //@ ghost seen = seen + 1
  }
  return total
}

// Batch replay using `for action in actions`: preserves `isValid` across any action sequence!
//@ contract Replays a sequence of actions starting from a valid initial booking state, preserving isValid on the final state.
//@ verify
//@ requires initial.isValid
//@ ensures \result.isValid
public func replay(initial: BookingState, actions: [BookingAction]) -> BookingState {
  var current = initial
  for i in 0..<actions.count {
    //@ invariant current.isValid
    let step = current.reduce(action: actions[i])
    current = step.0
  }
  return current
}
