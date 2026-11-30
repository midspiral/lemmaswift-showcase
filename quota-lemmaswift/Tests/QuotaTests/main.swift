import Foundation
import QuotaCore

@main struct QuotaTests {
  static func main() {
    var state = BookingState.empty
    assert(state.isValid)

    // Create a slot with capacity 2
    let (s1, e1) = state.reduce(action: .createSlot(id: "talk-1", title: "Verified Swift", capacity: 2))
    assert(e1.isEmpty && s1.isValid)
    state = s1

    // Add & remove tags via Slot methods
    let (s2, _) = state.reduce(action: .addTag(slotId: "talk-1", tag: "formal"))
    assert(s2.slots["talk-1"]?.tags.contains("formal") == true)
    state = s2

    // Book Alice -> confirmed
    let (s3, e3) = state.reduce(action: .book(slotId: "talk-1", userId: "alice"))
    assert(e3 == [.confirmed(slotId: "talk-1", userId: "alice")])
    assert(s3.confirmedCount(for: "talk-1") == 1)
    assert(s3.bookedUsers(for: "talk-1") == ["alice"])
    state = s3

    // Retry Alice -> idempotent alreadyBooked
    let (s4, e4) = state.reduce(action: .book(slotId: "talk-1", userId: "alice"))
    assert(e4 == [.alreadyBooked(slotId: "talk-1", userId: "alice")])
    assert(s4 == state)

    // Book Bob -> confirmed (now at capacity 2)
    let (s5, e5) = state.reduce(action: .book(slotId: "talk-1", userId: "bob"))
    assert(e5 == [.confirmed(slotId: "talk-1", userId: "bob")])
    assert(!s5.hasRoom(for: "talk-1"))
    state = s5

    // Book Carol -> rejectedFull (no overbooking!)
    let (s6, e6) = state.reduce(action: .book(slotId: "talk-1", userId: "carol"))
    assert(e6 == [.rejectedFull(slotId: "talk-1", userId: "carol")])
    assert(s6.confirmedCount(for: "talk-1") == 2)

    // Cancel Alice -> frees seat -> Carol succeeds!
    let (s7, e7) = state.reduce(action: .cancel(slotId: "talk-1", userId: "alice"))
    assert(e7 == [.cancelled(slotId: "talk-1", userId: "alice")])
    assert(s7.hasRoom(for: "talk-1"))
    let (s8, e8) = s7.reduce(action: .book(slotId: "talk-1", userId: "carol"))
    assert(e8 == [.confirmed(slotId: "talk-1", userId: "carol")])
    assert(s8.confirmedCount(for: "talk-1") == 2)
    assert(countConfirmedImperative(bookings: s8.bookings, slotId: "talk-1") == 2)

    // Generic History<BookingState> undo/redo
    var history = History.initial(BookingState.empty)
    history = history.commit(s3)
    history = history.commit(s5)
    assert(history.canUndo && !history.canRedo)
    let undone = history.undo()
    assert(undone.present == s3 && undone.canRedo)
    let redone = undone.redo()
    assert(redone.present == s5)

    // Batch replay
    let replayed = replay(initial: .empty, actions: [
      .createSlot(id: "s1", title: "Room A", capacity: 1),
      .book(slotId: "s1", userId: "u1"),
      .book(slotId: "s1", userId: "u2"),
    ])
    assert(replayed.isValid && replayed.confirmedCount(for: "s1") == 1)

    // Mutating Slot method
    var mutableSlot = Slot(id: "x", title: "Test", capacity: 1, status: .open, tags: [])
    mutableSlot.setStatus(.paused)
    assert(mutableSlot.status == .paused && mutableSlot.statusRank == 1 && !mutableSlot.isBookable)

    // Generic Equatable helper
    assert(hasEntry(in: replayed.bookings, matching: Booking(slotId: "s1", userId: "u1")))

    print("QuotaTests passed all runtime checks!")
  }
}
