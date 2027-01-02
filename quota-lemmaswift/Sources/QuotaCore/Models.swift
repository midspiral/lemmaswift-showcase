// Idiomatic Swift value-semantics domain model for Quota: a limited-capacity
// slot-booking engine with idempotent reservations, tag sets, undo/redo history,
// and pure (State, [Effect]) transitions.

public enum SlotStatus: String, Equatable, Hashable, Sendable {
  case open
  case paused
  case closed
}

public struct Slot: Equatable, Hashable, Sendable {
  public let id: String
  public let title: String
  public var capacity: Int
  public var status: SlotStatus
  public var tags: Set<String>

  public init(id: String, title: String, capacity: Int, status: SlotStatus, tags: Set<String>) {
    self.id = id
    self.title = title
    self.capacity = capacity
    self.status = status
    self.tags = tags
  }
}

public struct Booking: Equatable, Hashable, Sendable {
  public let slotId: String
  public let userId: String

  public init(slotId: String, userId: String) {
    self.slotId = slotId
    self.userId = userId
  }
}

public enum BookingAction: Equatable, Sendable {
  case createSlot(id: String, title: String, capacity: Int)
  case book(slotId: String, userId: String)
  case cancel(slotId: String, userId: String)
  case setStatus(slotId: String, status: SlotStatus)
  case addTag(slotId: String, tag: String)
  case removeTag(slotId: String, tag: String)
}

public enum BookingEffect: Equatable, Sendable {
  case confirmed(slotId: String, userId: String)
  case alreadyBooked(slotId: String, userId: String)
  case rejectedFull(slotId: String, userId: String)
  case rejectedClosed(slotId: String, userId: String)
  case cancelled(slotId: String, userId: String)
}

public struct BookingState: Equatable, Sendable {
  public var slots: [String: Slot]
  public var bookings: [Booking]

  public init(slots: [String: Slot], bookings: [Booking]) {
    self.slots = slots
    self.bookings = bookings
  }
}

// Generic undo/redo history value type parameterized by any Equatable state type.
public struct History<State: Equatable>: Equatable {
  public let past: [State]
  public let present: State
  public let future: [State]

  public init(past: [State], present: State, future: [State]) {
    self.past = past
    self.present = present
    self.future = future
  }
}

// ═══════════════════════════════════════════════════════════════
// Value-type methods, pure computed properties, and generic helpers
// ═══════════════════════════════════════════════════════════════

extension Slot {
  //@ verify
  //@ pure
  public var isBookable: Bool {
    return status == .open && capacity > 0
  }

  //@ verify
  //@ pure
  public var statusRank: Int {
    return switch status {
    case .open: 2
    case .paused: 1
    case .closed: 0
    }
  }

  //@ verify
  //@ pure
  public func withTag(_ tag: String) -> Slot {
    var next = self
    var updatedTags = next.tags
    updatedTags.insert(tag)
    next.tags = updatedTags
    return next
  }

  //@ verify
  //@ pure
  public func withoutTag(_ tag: String) -> Slot {
    var next = self
    var updatedTags = next.tags
    updatedTags.remove(tag)
    next.tags = updatedTags
    return next
  }

  //@ contract Updates the slot's status to newStatus without changing any other field.
  //@ verify
  //@ ensures self.status == newStatus
  //@ ensures self.id == \old(self).id && self.title == \old(self).title && self.capacity == \old(self).capacity && self.tags == \old(self).tags
  public mutating func setStatus(_ newStatus: SlotStatus) {
    self.status = newStatus
  }
}

extension History {
  //@ verify
  //@ pure
  public static func initial(_ state: State) -> History<State> {
    return History(past: [], present: state, future: [])
  }

  //@ verify
  //@ pure
  public var canUndo: Bool {
    return !past.isEmpty
  }

  //@ verify
  //@ pure
  public var canRedo: Bool {
    return !future.isEmpty
  }

  //@ contract Commits nextState as the new present state, pushing the prior present state onto past and clearing future.
  //@ verify
  //@ pure
  //@ ensures \result.present == nextState
  //@ ensures \result.past == self.past + [self.present]
  //@ ensures \result.past.count == self.past.count + 1
  //@ ensures \result.future.isEmpty
  public func commit(_ nextState: State) -> History<State> {
    return History(past: past + [present], present: nextState, future: [])
  }

  //@ contract Steps back to the most recent past state (moving present onto future), or returns self unchanged when undo is unavailable.
  //@ verify
  //@ pure
  //@ ensures !self.canUndo ==> \result == self
  //@ ensures self.canUndo ==> (\result.present == self.past[self.past.count - 1] && \result.past == Array(self.past.prefix(self.past.count - 1)) && \result.future == [self.present] + self.future)
  public func undo() -> History<State> {
    guard let prev = past.last else { return self }
    let remaining = Array(past.prefix(past.count - 1))
    return History(past: remaining, present: prev, future: [present] + future)
  }

  //@ contract Steps forward to the next future state (moving present onto past), or returns self unchanged when redo is unavailable.
  //@ verify
  //@ pure
  //@ ensures !self.canRedo ==> \result == self
  //@ ensures self.canRedo ==> (\result.present == self.future[0] && \result.future == Array(self.future.dropFirst()) && \result.past == self.past + [self.present])
  public func redo() -> History<State> {
    guard let next = future.first else { return self }
    let remaining = Array(future.dropFirst())
    return History(past: past + [present], present: next, future: remaining)
  }
}

// Generic Equatable helper using T: Equatable -> Dafny <T(==)>
//@ contract Returns true if and only if items contains an element equal to target.
//@ verify
//@ pure
//@ ensures \result == items.contains(target)
public func hasEntry<T: Equatable>(in items: [T], matching target: T) -> Bool {
  return items.contains(target)
}
