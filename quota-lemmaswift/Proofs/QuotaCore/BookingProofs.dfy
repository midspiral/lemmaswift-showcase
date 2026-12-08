// Standalone behavioral proofs for QuotaCore, included via `proofFiles` in lemmaswift.toml
// and verified automatically by `lemmaswift check`.

lemma FilterAppendCount<T>(s: seq<T>, x: T, p: T -> bool)
  ensures |SeqFilter(s + [x], p)| == |SeqFilter(s, p)| + (if p(x) then 1 else 0)
  decreases |s|
{
  if |s| == 0 {
    assert s + [x] == [x];
    assert [x][1..] == [];
  } else {
    assert (s + [x])[0] == s[0];
    assert (s + [x])[1..] == s[1..] + [x];
    FilterAppendCount(s[1..], x, p);
  }
}

lemma FilterSubsetCount<T>(s: seq<T>, p: T -> bool, q: T -> bool)
  ensures |SeqFilter(SeqFilter(s, q), p)| <= |SeqFilter(s, p)|
  decreases |s|
{
  if |s| == 0 {
  } else {
    FilterSubsetCount(s[1..], p, q);
    if q(s[0]) {
      assert SeqFilter(s, q) == [s[0]] + SeqFilter(s[1..], q);
      assert ([s[0]] + SeqFilter(s[1..], q))[0] == s[0];
      assert ([s[0]] + SeqFilter(s[1..], q))[1..] == SeqFilter(s[1..], q);
    }
  }
}

lemma AllBookingsUniqueAppend(s: seq<Booking>, x: Booking)
  requires allBookingsUnique(s)
  requires x !in s
  ensures allBookingsUnique(s + [x])
  decreases |s|
{
  if |s| == 0 {
    assert s + [x] == [x];
    assert DropFirst([x], 1) == [];
  } else {
    assert (s + [x])[0] == s[0];
    assert DropFirst(s, 1) == s[1..];
    assert DropFirst(s + [x], 1) == s[1..] + [x];
    assert x != s[0];
    assert x !in s[1..];
    AllBookingsUniqueAppend(s[1..], x);
  }
}

lemma AllBookingsUniqueFilter(s: seq<Booking>, p: Booking -> bool)
  requires allBookingsUnique(s)
  ensures allBookingsUnique(SeqFilter(s, p))
  decreases |s|
{
  if |s| == 0 {
  } else {
    assert DropFirst(s, 1) == s[1..];
    AllBookingsUniqueFilter(s[1..], p);
    if p(s[0]) {
      var tail := SeqFilter(s[1..], p);
      assert SeqFilter(s, p) == [s[0]] + tail;
      assert DropFirst(SeqFilter(s, p), 1) == tail;
      assert s[0] !in tail;
    }
  }
}

lemma FilterMultisetCount<T>(s: seq<T>, p: T -> bool)
  ensures |SeqFilter(s, p)| == |multiset(SeqFilter(s, p))|
{
}

lemma FilterCountPerm<T>(a: seq<T>, b: seq<T>, p: T -> bool)
  requires Perm(a, b)
  ensures |SeqFilter(a, p)| == |SeqFilter(b, p)|
  decreases |a|
{
  if |a| == 0 {
    assert |multiset(b)| == |multiset(a)| == 0;
    assert |b| == 0;
  } else {
    assert a == [a[0]] + a[1..];
    assert a[0] in multiset(a);
    assert a[0] in multiset(b);
    assert a[0] in b;
    var k :| 0 <= k < |b| && b[k] == a[0];
    var bRest := b[..k] + b[k + 1..];
    assert b == b[..k] + [b[k]] + b[k + 1..];
    assert b == b[..k] + ([b[k]] + b[k + 1..]);
    assert multiset(a) == multiset([a[0]]) + multiset(a[1..]);
    assert multiset(a[1..]) == multiset(a) - multiset([a[0]]);
    assert multiset(b) == multiset(b[..k]) + multiset([b[k]]) + multiset(b[k + 1..]);
    assert multiset(bRest) == multiset(b[..k]) + multiset(b[k + 1..]);
    assert multiset(bRest) == multiset(b) - multiset([b[k]]);
    assert Perm(a[1..], bRest);
    FilterCountPerm(a[1..], bRest, p);
    FilterConcatCount(b[..k], [b[k]] + b[k + 1..], p);
    FilterConcatCount(b[..k], b[k + 1..], p);
    var bTail := [b[k]] + b[k + 1..];
    assert bTail[0] == b[k];
    assert bTail[1..] == b[k + 1..];
    assert |SeqFilter(bTail, p)| == (if p(b[k]) then 1 else 0) + |SeqFilter(b[k + 1..], p)|;
  }
}

lemma {:isolate_assertions} FilterConcatCount<T>(a: seq<T>, b: seq<T>, p: T -> bool)
  ensures |SeqFilter(a + b, p)| == |SeqFilter(a, p)| + |SeqFilter(b, p)|
  decreases |a|
{
  if |a| == 0 {
    assert a + b == b;
  } else {
    var ab := a + b;
    assert ab[0] == a[0];
    assert ab[1..] == a[1..] + b;
    FilterConcatCount(a[1..], b, p);
    if p(a[0]) {
      assert SeqFilter(ab, p) == [ab[0]] + SeqFilter(ab[1..], p);
      assert SeqFilter(a, p) == [a[0]] + SeqFilter(a[1..], p);
    } else {
      assert SeqFilter(ab, p) == SeqFilter(ab[1..], p);
      assert SeqFilter(a, p) == SeqFilter(a[1..], p);
    }
  }
}

// Behavioral theorem 1: Idempotent booking — retrying an already-confirmed user
// never mutates state and always emits `.alreadyBooked`.
lemma BookIsIdempotent(state: BookingState, slotId: SwiftText, userId: SwiftText)
  requires BookingState_isValid(state)
  requires slotId in state.slots
  requires BookingState_hasBooking(state, slotId, userId)
  ensures BookingState_reduce(state, book(slotId, userId)) == (state, [alreadyBooked(slotId, userId)])
{
}

// Behavioral theorem 2: Cancellation frees the seat and removes the booking.
lemma CancelRemovesUser(state: BookingState, slotId: SwiftText, userId: SwiftText)
  requires BookingState_isValid(state)
  requires BookingState_hasBooking(state, slotId, userId)
  ensures !BookingState_hasBooking(BookingState_reduce(state, cancel(slotId, userId)).0, slotId, userId)
{
  var after := BookingState_reduce(state, cancel(slotId, userId)).0;
  var p := (x: Booking) => (x.slotId != slotId || x.userId != userId);
  assert after.bookings == SeqFilter(state.bookings, p);
  forall i | 0 <= i < |after.bookings|
    ensures !(after.bookings[i].slotId == slotId && after.bookings[i].userId == userId)
  {
    assert after.bookings[i] in after.bookings;
  }
}

// Behavioral theorem 3: Order invariance — confirmedCount depends only on the
// multiset of bookings (`Perm`), never on arrival order.
lemma ConfirmedCountOrderIndependent(s1: BookingState, s2: BookingState, slotId: SwiftText)
  requires Perm(s1.bookings, s2.bookings)
  ensures BookingState_confirmedCount(s1, slotId) == BookingState_confirmedCount(s2, slotId)
{
  var p := (x: Booking) => x.slotId == slotId;
  FilterCountPerm(s1.bookings, s2.bookings, p);
}

// Behavioral theorem 4: History undo-after-commit round-trip recovers the exact prior state.
lemma HistoryCommitUndoRoundTrip<State>(h: History<State>, next: State)
  ensures History_undo(History_commit(h, next)).present == h.present
  ensures History_undo(History_commit(h, next)).past == h.past
{
  var committed := History_commit(h, next);
  assert committed.past == h.past + [h.present];
  assert |committed.past| == |h.past| + 1;
  assert committed.past[|committed.past| - 1] == h.present;
  assert PrefixSeq(committed.past, |committed.past| - 1) == h.past;
}

// Behavioral theorem 5: History redo-after-undo recovers the committed state.
lemma HistoryUndoRedoRoundTrip<State>(h: History<State>, next: State)
  ensures History_redo(History_undo(History_commit(h, next))).present == next
{
  HistoryCommitUndoRoundTrip(h, next);
  var undone := History_undo(History_commit(h, next));
  assert undone.future == [next];
  assert DropFirst(undone.future, 1) == [];
}

// Behavioral theorem 6: Tag addition is idempotent and membership-preserving.
lemma SlotTagAddIdempotent(s: Slot, tag: SwiftText)
  ensures Slot_withTag(Slot_withTag(s, tag), tag) == Slot_withTag(s, tag)
  ensures tag in Slot_withTag(s, tag).tags
{
}
