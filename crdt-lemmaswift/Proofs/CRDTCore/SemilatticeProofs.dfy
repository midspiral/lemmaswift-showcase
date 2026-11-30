// Machine-checked join-semilattice and Strong Eventual Consistency (SEC) proofs
// for CRDTCore. Verified against the LemmaSwift-generated Dafny models of
// Clock.swift, RegistersAndCounters.swift, ORSet.swift, and SyncedLibrary.swift
// with zero axioms and zero `dafny audit` findings.

// ============================================================================
// 1. Timestamp: Strict Total Order & Join-Semilattice
// ============================================================================

lemma TimestampIrreflexive(a: Timestamp)
  ensures !Timestamp_isBefore(a, a)
{}

lemma TimestampAsymmetric(a: Timestamp, b: Timestamp)
  requires Timestamp_isBefore(a, b)
  ensures !Timestamp_isBefore(b, a)
{}

lemma TimestampTransitive(a: Timestamp, b: Timestamp, c: Timestamp)
  requires Timestamp_isBefore(a, b) && Timestamp_isBefore(b, c)
  ensures Timestamp_isBefore(a, c)
{}

lemma TimestampTrichotomy(a: Timestamp, b: Timestamp)
  ensures Timestamp_isBefore(a, b) || a == b || Timestamp_isBefore(b, a)
{}

lemma TimestampJoinIdempotent(a: Timestamp)
  ensures Timestamp_join(a, a) == a
{}

lemma TimestampJoinCommutative(a: Timestamp, b: Timestamp)
  ensures Timestamp_join(a, b) == Timestamp_join(b, a)
{}

lemma TimestampJoinAssociative(a: Timestamp, b: Timestamp, c: Timestamp)
  ensures Timestamp_join(Timestamp_join(a, b), c) == Timestamp_join(a, Timestamp_join(b, c))
{}

lemma TimestampJoinUpperBound(a: Timestamp, b: Timestamp)
  ensures a == Timestamp_join(a, b) || Timestamp_isBefore(a, Timestamp_join(a, b))
  ensures b == Timestamp_join(a, b) || Timestamp_isBefore(b, Timestamp_join(a, b))
{}

// ============================================================================
// 2. LWWBool: Unconditional Join-Semilattice
// ============================================================================

lemma LWWBoolMergeIdempotent(a: LWWBool)
  ensures LWWBool_merge(a, a) == a
{}

lemma LWWBoolMergeCommutative(a: LWWBool, b: LWWBool)
  ensures LWWBool_merge(a, b) == LWWBool_merge(b, a)
{}

lemma LWWBoolMergeAssociative(a: LWWBool, b: LWWBool, c: LWWBool)
  ensures LWWBool_merge(LWWBool_merge(a, b), c) == LWWBool_merge(a, LWWBool_merge(b, c))
{}

// ============================================================================
// 3. LWWRegister<V>: Generic Join-Semilattice under Equivocation-Freedom
// ============================================================================

// Two LWWRegister states are compatible (equivocation-free) when equal
// Lamport timestamps carry the same value — guaranteed when each replica
// mints timestamps with its own distinct replicaId via Timestamp.next.
ghost predicate RegisterCompatible<V>(a: LWWRegister<V>, b: LWWRegister<V>)
{
  a.timestamp == b.timestamp ==> a.value == b.value
}

lemma LWWRegisterMergeIdempotent<V>(a: LWWRegister<V>)
  ensures LWWRegister_merge(a, a) == a
{}

lemma LWWRegisterMergeCommutative<V>(a: LWWRegister<V>, b: LWWRegister<V>)
  requires RegisterCompatible(a, b)
  ensures LWWRegister_merge(a, b) == LWWRegister_merge(b, a)
{}

lemma LWWRegisterMergeAssociative<V>(a: LWWRegister<V>, b: LWWRegister<V>, c: LWWRegister<V>)
  ensures LWWRegister_merge(LWWRegister_merge(a, b), c) == LWWRegister_merge(a, LWWRegister_merge(b, c))
{}

lemma RegisterCompatiblePreservedByMerge<V>(
  a: LWWRegister<V>,
  b: LWWRegister<V>,
  c: LWWRegister<V>
)
  requires RegisterCompatible(a, c) && RegisterCompatible(b, c)
  ensures RegisterCompatible(LWWRegister_merge(a, b), c)
{}

// ============================================================================
// 4. GCounter & PNCounter: Unconditional Join-Semilattice + Monotonicity
// ============================================================================

ghost predicate NonNegativeGCounter(g: GCounter)
{
  forall r :: r in g.counts ==> g.counts[r] >= 0
}

lemma GCounterMergeIdempotent(a: GCounter)
  ensures GCounter_merge(a, a) == a
{
  var m := GCounter_merge(a, a);
  assert m.counts.Keys == a.counts.Keys;
  assert forall k :: k in m.counts ==> m.counts[k] == a.counts[k];
  assert m.counts == a.counts;
}

lemma GCounterMergeCommutative(a: GCounter, b: GCounter)
  ensures GCounter_merge(a, b) == GCounter_merge(b, a)
{
  var ab := GCounter_merge(a, b);
  var ba := GCounter_merge(b, a);
  assert ab.counts.Keys == ba.counts.Keys;
  assert forall k :: k in ab.counts ==> ab.counts[k] == ba.counts[k];
  assert ab.counts == ba.counts;
}

lemma GCounterMergeAssociative(a: GCounter, b: GCounter, c: GCounter)
  ensures GCounter_merge(GCounter_merge(a, b), c) == GCounter_merge(a, GCounter_merge(b, c))
{
  var lhs := GCounter_merge(GCounter_merge(a, b), c);
  var rhs := GCounter_merge(a, GCounter_merge(b, c));
  assert lhs.counts.Keys == a.counts.Keys + b.counts.Keys + c.counts.Keys;
  assert rhs.counts.Keys == a.counts.Keys + b.counts.Keys + c.counts.Keys;
  assert forall k :: k in lhs.counts ==> lhs.counts[k] == rhs.counts[k];
  assert lhs.counts == rhs.counts;
}

lemma GCounterIncrementPreservesNonNegative(g: GCounter, r: int, delta: int)
  requires NonNegativeGCounter(g) && delta >= 0
  ensures NonNegativeGCounter(GCounter_increment(g, r, delta))
{}

lemma GCounterMergePreservesNonNegative(a: GCounter, b: GCounter)
  requires NonNegativeGCounter(a) && NonNegativeGCounter(b)
  ensures NonNegativeGCounter(GCounter_merge(a, b))
{}

lemma GCounterMergeMonotonic(a: GCounter, b: GCounter, r: int)
  requires NonNegativeGCounter(a) && NonNegativeGCounter(b)
  ensures GCounter_count(a, r) <= GCounter_count(GCounter_merge(a, b), r)
  ensures GCounter_count(b, r) <= GCounter_count(GCounter_merge(a, b), r)
{}

lemma PNCounterMergeIdempotent(a: PNCounter)
  ensures PNCounter_merge(a, a) == a
{
  GCounterMergeIdempotent(a.positive);
  GCounterMergeIdempotent(a.negative);
}

lemma PNCounterMergeCommutative(a: PNCounter, b: PNCounter)
  ensures PNCounter_merge(a, b) == PNCounter_merge(b, a)
{
  GCounterMergeCommutative(a.positive, b.positive);
  GCounterMergeCommutative(a.negative, b.negative);
}

lemma PNCounterMergeAssociative(a: PNCounter, b: PNCounter, c: PNCounter)
  ensures PNCounter_merge(PNCounter_merge(a, b), c) == PNCounter_merge(a, PNCounter_merge(b, c))
{
  GCounterMergeAssociative(a.positive, b.positive, c.positive);
  GCounterMergeAssociative(a.negative, b.negative, c.negative);
}

// ============================================================================
// 5. ORSet<Element>: Generic Add-Wins Observed-Remove Set
// ============================================================================

lemma ORSetMergeIdempotent<E>(a: ORSet<E>)
  ensures ORSet_merge(a, a) == a
{
  var m := ORSet_merge(a, a);
  assert m.entries.Keys == a.entries.Keys;
  assert forall k :: k in m.entries ==> m.entries[k] == a.entries[k];
  assert m.entries == a.entries;
  assert m.tombstones == a.tombstones;
}

lemma ORSetMergeCommutative<E>(a: ORSet<E>, b: ORSet<E>)
  ensures ORSet_merge(a, b) == ORSet_merge(b, a)
{
  var ab := ORSet_merge(a, b);
  var ba := ORSet_merge(b, a);
  assert ab.entries.Keys == ba.entries.Keys;
  assert forall k :: k in ab.entries ==> ab.entries[k] == ba.entries[k];
  assert ab.entries == ba.entries;
  assert ab.tombstones == ba.tombstones;
}

lemma ORSetMergeAssociative<E>(a: ORSet<E>, b: ORSet<E>, c: ORSet<E>)
  ensures ORSet_merge(ORSet_merge(a, b), c) == ORSet_merge(a, ORSet_merge(b, c))
{
  var lhs := ORSet_merge(ORSet_merge(a, b), c);
  var rhs := ORSet_merge(a, ORSet_merge(b, c));
  assert lhs.entries.Keys == a.entries.Keys + b.entries.Keys + c.entries.Keys;
  assert rhs.entries.Keys == a.entries.Keys + b.entries.Keys + c.entries.Keys;
  assert forall k :: k in lhs.entries ==> lhs.entries[k] == rhs.entries[k];
  assert lhs.entries == rhs.entries;
  assert lhs.tombstones == rhs.tombstones;
}

lemma ORSetEmptyContainsNothing<E>(e: E)
  ensures !ORSet_contains(ORSet_empty<E>(), e)
{}

lemma ORSetAddInsertsElement<E>(s: ORSet<E>, e: E, tag: Timestamp)
  requires tag !in s.tombstones
  ensures ORSet_contains(ORSet_add(s, e, tag), e)
{
  var next := ORSet_add(s, e, tag);
  assert e in next.entries;
  assert tag in next.entries[e] - next.tombstones;
}

lemma ORSetRemoveClearsElement<E>(s: ORSet<E>, e: E)
  ensures !ORSet_contains(ORSet_remove(s, e), e)
{
  var next := ORSet_remove(s, e);
  if e in s.entries {
    assert next.entries[e] - next.tombstones == {};
  }
}

// Add-Wins Concurrency Theorem:
// If replica 1 adds `e` with a fresh tag `tag` (neither already tombstoned
// nor yet observed in replica 2's entry set for `e`), while replica 2
// concurrently removes `e`, then merging in EITHER order preserves `e`.
lemma ORSetAddWinsConcurrent<E>(s1: ORSet<E>, s2: ORSet<E>, e: E, tag: Timestamp)
  requires tag !in s1.tombstones && tag !in s2.tombstones
  requires !(e in s2.entries && tag in s2.entries[e])
  ensures ORSet_contains(ORSet_merge(ORSet_add(s1, e, tag), ORSet_remove(s2, e)), e)
  ensures ORSet_contains(ORSet_merge(ORSet_remove(s2, e), ORSet_add(s1, e, tag)), e)
{
  var added := ORSet_add(s1, e, tag);
  var removed := ORSet_remove(s2, e);
  var merged := ORSet_merge(added, removed);
  assert e in merged.entries;
  assert tag in merged.entries[e];
  assert tag !in merged.tombstones;
  assert tag in merged.entries[e] - merged.tombstones;
  ORSetMergeCommutative(added, removed);
}

// ============================================================================
// 6. SyncedNote & SyncedLibrary: Strong Eventual Consistency (SEC)
// ============================================================================

ghost predicate NoteCompatible(a: SyncedNote, b: SyncedNote)
{
  a.id == b.id
  && RegisterCompatible(a.text, b.text)
  && RegisterCompatible(a.author, b.author)
}

ghost predicate WellFormedLibrary(lib: SyncedLibrary)
{
  Timestamp_isValid(lib.clock)
  && (forall id :: id in lib.notes ==> lib.notes[id].id == id)
}

ghost predicate LibraryCompatible(a: SyncedLibrary, b: SyncedLibrary)
{
  forall id :: id in a.notes && id in b.notes ==> NoteCompatible(a.notes[id], b.notes[id])
}

lemma SyncedNoteMergeIdempotent(a: SyncedNote)
  ensures SyncedNote_merge(a, a) == a
{
  LWWRegisterMergeIdempotent(a.text);
  LWWRegisterMergeIdempotent(a.author);
  ORSetMergeIdempotent(a.tags);
  LWWBoolMergeIdempotent(a.deleted);
  GCounterMergeIdempotent(a.views);
}

lemma SyncedNoteMergeCommutative(a: SyncedNote, b: SyncedNote)
  requires NoteCompatible(a, b)
  ensures SyncedNote_merge(a, b) == SyncedNote_merge(b, a)
{
  LWWRegisterMergeCommutative(a.text, b.text);
  LWWRegisterMergeCommutative(a.author, b.author);
  ORSetMergeCommutative(a.tags, b.tags);
  LWWBoolMergeCommutative(a.deleted, b.deleted);
  GCounterMergeCommutative(a.views, b.views);
}

lemma SyncedNoteMergeAssociative(a: SyncedNote, b: SyncedNote, c: SyncedNote)
  ensures SyncedNote_merge(SyncedNote_merge(a, b), c) == SyncedNote_merge(a, SyncedNote_merge(b, c))
{
  LWWRegisterMergeAssociative(a.text, b.text, c.text);
  LWWRegisterMergeAssociative(a.author, b.author, c.author);
  ORSetMergeAssociative(a.tags, b.tags, c.tags);
  LWWBoolMergeAssociative(a.deleted, b.deleted, c.deleted);
  GCounterMergeAssociative(a.views, b.views, c.views);
}

lemma NoteCompatiblePreserved(a: SyncedNote, b: SyncedNote, c: SyncedNote)
  requires NoteCompatible(a, b) && NoteCompatible(a, c) && NoteCompatible(b, c)
  ensures NoteCompatible(SyncedNote_merge(a, b), c)
{
  RegisterCompatiblePreservedByMerge(a.text, b.text, c.text);
  RegisterCompatiblePreservedByMerge(a.author, b.author, c.author);
}

lemma WellFormedLibraryPreserved(lib: SyncedLibrary, other: SyncedLibrary, id: int, text: SwiftText, author: SwiftText, tag: SwiftText, replicaId: int)
  requires WellFormedLibrary(lib) && WellFormedLibrary(other) && replicaId >= 0
  ensures WellFormedLibrary(SyncedLibrary_empty(replicaId))
  ensures WellFormedLibrary(SyncedLibrary_createNote(lib, id, text, author, replicaId))
  ensures WellFormedLibrary(SyncedLibrary_editText(lib, id, text, replicaId))
  ensures WellFormedLibrary(SyncedLibrary_addTag(lib, id, tag, replicaId))
  ensures WellFormedLibrary(SyncedLibrary_removeTag(lib, id, tag))
  ensures WellFormedLibrary(SyncedLibrary_recordView(lib, id, replicaId))
  ensures WellFormedLibrary(SyncedLibrary_merge(lib, other))
{}

lemma SyncedLibraryMergeIdempotent(a: SyncedLibrary)
  ensures SyncedLibrary_merge(a, a) == a
{
  var m := SyncedLibrary_merge(a, a);
  assert m.notes.Keys == a.notes.Keys;
  forall k | k in m.notes
    ensures m.notes[k] == a.notes[k]
  {
    SyncedNoteMergeIdempotent(a.notes[k]);
  }
  assert m.notes == a.notes;
  TimestampJoinIdempotent(a.clock);
}

lemma SyncedLibraryMergeCommutative(a: SyncedLibrary, b: SyncedLibrary)
  requires LibraryCompatible(a, b)
  ensures SyncedLibrary_merge(a, b) == SyncedLibrary_merge(b, a)
{
  var ab := SyncedLibrary_merge(a, b);
  var ba := SyncedLibrary_merge(b, a);
  assert ab.notes.Keys == ba.notes.Keys;
  forall k | k in ab.notes
    ensures ab.notes[k] == ba.notes[k]
  {
    if k in a.notes && k in b.notes {
      SyncedNoteMergeCommutative(a.notes[k], b.notes[k]);
    }
  }
  assert ab.notes == ba.notes;
  TimestampJoinCommutative(a.clock, b.clock);
}

lemma SyncedLibraryMergeAssociative(a: SyncedLibrary, b: SyncedLibrary, c: SyncedLibrary)
  ensures SyncedLibrary_merge(SyncedLibrary_merge(a, b), c) == SyncedLibrary_merge(a, SyncedLibrary_merge(b, c))
{
  var lhs := SyncedLibrary_merge(SyncedLibrary_merge(a, b), c);
  var rhs := SyncedLibrary_merge(a, SyncedLibrary_merge(b, c));
  assert lhs.notes.Keys == a.notes.Keys + b.notes.Keys + c.notes.Keys;
  assert rhs.notes.Keys == a.notes.Keys + b.notes.Keys + c.notes.Keys;
  forall k | k in lhs.notes
    ensures lhs.notes[k] == rhs.notes[k]
  {
    if k in a.notes && k in b.notes && k in c.notes {
      SyncedNoteMergeAssociative(a.notes[k], b.notes[k], c.notes[k]);
    }
  }
  assert lhs.notes == rhs.notes;
  TimestampJoinAssociative(a.clock, b.clock, c.clock);
}

lemma LibraryCompatiblePreserved(a: SyncedLibrary, b: SyncedLibrary, c: SyncedLibrary)
  requires LibraryCompatible(a, b) && LibraryCompatible(a, c) && LibraryCompatible(b, c)
  ensures LibraryCompatible(SyncedLibrary_merge(a, b), c)
{
  var ab := SyncedLibrary_merge(a, b);
  forall id | id in ab.notes && id in c.notes
    ensures NoteCompatible(ab.notes[id], c.notes[id])
  {
    if id in a.notes && id in b.notes {
      NoteCompatiblePreserved(a.notes[id], b.notes[id], c.notes[id]);
    }
  }
}

// Anti-entropy absorption: re-delivering duplicate state from a peer already
// merged is a complete no-op.
lemma SyncedLibraryMergeAbsorbs(a: SyncedLibrary, b: SyncedLibrary)
  requires LibraryCompatible(a, b)
  ensures SyncedLibrary_merge(SyncedLibrary_merge(a, b), b) == SyncedLibrary_merge(a, b)
  ensures SyncedLibrary_merge(SyncedLibrary_merge(a, b), a) == SyncedLibrary_merge(a, b)
{
  SyncedLibraryMergeAssociative(a, b, b);
  SyncedLibraryMergeIdempotent(b);

  SyncedLibraryMergeCommutative(a, b);
  SyncedLibraryMergeAssociative(b, a, a);
  SyncedLibraryMergeIdempotent(a);
}

// ============================================================================
// 7. Three-Replica Strong Eventual Consistency (SEC) Theorem
// ============================================================================
// Any three offline replicas (e.g., iPhone, Mac, iPad) whose concurrent edits
// are equivocation-free converge to the exact same bit-for-bit SyncedLibrary
// regardless of network packet delivery order or grouping.
lemma ThreeReplicaStrongEventualConsistency(
  a: SyncedLibrary,
  b: SyncedLibrary,
  c: SyncedLibrary
)
  requires LibraryCompatible(a, b) && LibraryCompatible(a, c) && LibraryCompatible(b, c)
  ensures
    var target := SyncedLibrary_merge(SyncedLibrary_merge(a, b), c);
    SyncedLibrary_merge(a, SyncedLibrary_merge(b, c)) == target
    && SyncedLibrary_merge(SyncedLibrary_merge(a, c), b) == target
    && SyncedLibrary_merge(SyncedLibrary_merge(b, a), c) == target
    && SyncedLibrary_merge(SyncedLibrary_merge(b, c), a) == target
    && SyncedLibrary_merge(SyncedLibrary_merge(c, a), b) == target
    && SyncedLibrary_merge(SyncedLibrary_merge(c, b), a) == target
{
  // (a ⊔ b) ⊔ c == a ⊔ (b ⊔ c)
  SyncedLibraryMergeAssociative(a, b, c);

  // (b ⊔ a) ⊔ c == (a ⊔ b) ⊔ c
  SyncedLibraryMergeCommutative(a, b);

  // (a ⊔ c) ⊔ b == a ⊔ (c ⊔ b) == a ⊔ (b ⊔ c) == (a ⊔ b) ⊔ c
  SyncedLibraryMergeAssociative(a, c, b);
  SyncedLibraryMergeCommutative(b, c);

  // (b ⊔ c) ⊔ a == a ⊔ (b ⊔ c)
  LibraryCompatiblePreserved(b, c, a);
  SyncedLibraryMergeCommutative(SyncedLibrary_merge(b, c), a);

  // (c ⊔ a) ⊔ b == (a ⊔ c) ⊔ b
  SyncedLibraryMergeCommutative(c, a);

  // (c ⊔ b) ⊔ a == (b ⊔ c) ⊔ a
  SyncedLibraryMergeCommutative(c, b);
}
