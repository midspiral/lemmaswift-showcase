# Quota — Verified Swift Case Study for LemmaSwift

A greenfield, idiomatic Swift 6 slot-booking engine verified with LemmaSwift's **Value-Semantics Core** and Dafny 4.11.0 (zero `assume`, zero axioms).

## What this case study showcases

Unlike earlier workarounds that forced flat global free functions, `_` parameters, manual `withX` builders, and hand-written `while`-loop array helpers, `QuotaCore` is written in ordinary value-type Swift:

- **Raw-value & associated-value enums with synthesized `Equatable`/`Hashable`**: `SlotStatus: String`, `BookingAction`, `BookingEffect`.
- **Methods, `static` members, pure computed properties, and `mutating func`**: `Slot.isBookable`, `Slot.statusRank` (Swift `switch` expression), `Slot.withTag`, `Slot.setStatus`, `BookingState.reduce(action:)`, `BookingState.isValid`, `BookingState.empty`.
- **Local struct field & collection mutation**: `var next = self; next.slots = ...; next.bookings = ...` (lowered directly to Dafny datatype updates `.(field := ...)` with automatic logical-body derivation).
- **Value collections**: `Dictionary<String, Slot>` and `Set<String>` (native Dafny `map` and `set`).
- **General total closures & sequence ops**: `filter`, `map`, `allSatisfy`, `contains(where:)`, `Array.prefix`, `Array.dropFirst`, `a + b`, `.isEmpty`, `.first`, `.last`, and `contains` on `[Booking]` and `[String]`.
- **Tuples**: `(BookingState, [BookingEffect])` Elm/TCA-style reducer output.
- **`for` loops, `+=`, and `//@ ghost` state**: `countConfirmedImperative` and `replay`.
- **Generic value types & constrained generics**: `struct History<State: Equatable>: Equatable` and `func hasEntry<T: Equatable>(in:matching:)`.
- **Integrated standalone behavioral proofs**: `Proofs/QuotaCore/BookingProofs.dfy` is declared directly via `proofFiles = ["BookingProofs.dfy"]` in `lemmaswift.toml` and verified by one `lemmaswift check`.

## Proven properties

1. **Invariant preservation (`BookingState_reduce_ensures` & `replay`)**: every action and every action sequence preserves `BookingState.isValid` — all bookings reference valid slots, no duplicate `(slotId, userId)` bookings exist, and no slot ever exceeds its capacity.
2. **Idempotent booking (`BookIsIdempotent`)**: retrying a confirmed user leaves state unchanged and emits `.alreadyBooked`.
3. **Cancellation completeness (`CancelRemovesUser`)**: cancelling removes the user's booking cleanly.
4. **Order independence (`ConfirmedCountOrderIndependent`)**: `confirmedCount` depends only on the multiset (`Perm`) of bookings, never arrival order.
5. **Undo/redo round-trips (`HistoryCommitUndoRoundTrip`, `HistoryUndoRedoRoundTrip`)**: generic `History<State>` recovers exact prior/committed states.
6. **Tag idempotence (`SlotTagAddIdempotent`)**: `withTag` is idempotent and membership-preserving.

## Running verification and tests

```sh
./verify.sh
```
