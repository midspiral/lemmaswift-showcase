// Standalone formal proofs for KitchenScaleCore Cooking Timeline (Module 3):
// - Event-point theorem for universal minute-by-minute oven rack capacity
// - Strict termination measures for backward & forward oven-conflict jumping
// - Permutation invariance of active oven count across chronological sorting
// - Unbounded-integer rack capacity theorem (all t in Z, not just 64-bit SwiftInt)
// - Completeness of dependency-cycle detection (a cycle precludes any topological order)
//
// Zero axioms (`dafny audit` = 0 findings).

lemma ActiveOvenCountStep(entries: seq<ScheduledStep>, minute: SwiftInt, count: SwiftInt)
  requires 0 < count <= |entries| && |entries| <= 9223372036854775807
  ensures TimelineScheduler_activeOvenCountPrefix(entries, minute, count) ==
    TimelineScheduler_activeOvenCountPrefix(entries, minute, count - 1) +
    (if TimelineScheduler_usesOven(entries[count - 1].step.resource) &&
        entries[count - 1].startMinute <= minute && minute < entries[count - 1].endMinute
     then 1 else 0)
{
  reveal TimelineScheduler_activeOvenCountPrefix();
}

lemma ActiveOvenCountZero(entries: seq<ScheduledStep>, minute: SwiftInt)
  requires |entries| <= 9223372036854775807
  ensures TimelineScheduler_activeOvenCountPrefix(entries, minute, 0) == 0
{
  reveal TimelineScheduler_activeOvenCountPrefix();
}

lemma ActiveOvenCountPrefixSame(a: seq<ScheduledStep>, b: seq<ScheduledStep>, minute: SwiftInt, count: SwiftInt)
  requires 0 <= count <= |a| && count <= |b|
  requires |a| <= 9223372036854775807 && |b| <= 9223372036854775807
  requires forall k :: 0 <= k < count ==> a[k] == b[k]
  ensures TimelineScheduler_activeOvenCountPrefix(a, minute, count) == TimelineScheduler_activeOvenCountPrefix(b, minute, count)
  decreases count
{
  reveal TimelineScheduler_activeOvenCountPrefix();
  if count > 0 {
    ActiveOvenCountPrefixSame(a, b, minute, count - 1);
  }
}

lemma ActiveOvenCountAppend(entries: seq<ScheduledStep>, next: ScheduledStep, minute: SwiftInt)
  requires |entries| < 9223372036854775807
  ensures TimelineScheduler_activeOvenCountPrefix(entries + [next], minute, |entries| + 1) ==
    TimelineScheduler_activeOvenCountPrefix(entries, minute, |entries|) +
    (if TimelineScheduler_usesOven(next.step.resource) &&
        next.startMinute <= minute && minute < next.endMinute
     then 1 else 0)
{
  var combined := entries + [next];
  ActiveOvenCountStep(combined, minute, |entries| + 1);
  ActiveOvenCountPrefixSame(combined, entries, minute, |entries|);
}

lemma ActiveOvenCountInsert(entries: seq<ScheduledStep>, pos: int, next: ScheduledStep, minute: SwiftInt)
  requires 0 <= pos <= |entries| && |entries| < 9223372036854775807
  ensures TimelineScheduler_activeOvenCountPrefix(entries[..pos] + [next] + entries[pos..], minute, |entries| + 1) ==
    TimelineScheduler_activeOvenCountPrefix(entries, minute, |entries|) +
    (if TimelineScheduler_usesOven(next.step.resource) &&
        next.startMinute <= minute && minute < next.endMinute
     then 1 else 0)
  decreases |entries| - pos
{
  var inserted := entries[..pos] + [next] + entries[pos..];
  if pos == |entries| {
    assert inserted == entries + [next];
    ActiveOvenCountAppend(entries, next, minute);
  } else {
    var last := entries[|entries| - 1];
    var init := entries[..|entries| - 1];
    assert inserted == (init[..pos] + [next] + init[pos..]) + [last];
    ActiveOvenCountAppend(init[..pos] + [next] + init[pos..], last, minute);
    ActiveOvenCountInsert(init, pos, next, minute);
    assert entries == init + [last];
    ActiveOvenCountAppend(init, last, minute);
  }
}

lemma ActiveOvenCountRemove(entries: seq<ScheduledStep>, idx: int, minute: SwiftInt)
  requires 0 <= idx < |entries| && |entries| <= 9223372036854775807
  ensures TimelineScheduler_activeOvenCountPrefix(entries, minute, |entries|) ==
    TimelineScheduler_activeOvenCountPrefix(entries[..idx] + entries[idx+1..], minute, |entries| - 1) +
    (if TimelineScheduler_usesOven(entries[idx].step.resource) &&
        entries[idx].startMinute <= minute && minute < entries[idx].endMinute
     then 1 else 0)
{
  var rest := entries[..idx] + entries[idx+1..];
  assert rest[..idx] + [entries[idx]] + rest[idx..] == entries;
  ActiveOvenCountInsert(rest, idx, entries[idx], minute);
}

lemma ActiveOvenCountPermInvariant(a: seq<ScheduledStep>, b: seq<ScheduledStep>, minute: SwiftInt)
  requires |a| <= 9223372036854775807 && |b| <= 9223372036854775807
  requires Perm(a, b)
  ensures TimelineScheduler_activeOvenCountPrefix(a, minute, |a|) == TimelineScheduler_activeOvenCountPrefix(b, minute, |b|)
  decreases |a|
{
  if |a| == 0 {
    assert |multiset(b)| == |multiset(a)| == 0;
    assert |b| == 0;
    ActiveOvenCountZero(a, minute);
    ActiveOvenCountZero(b, minute);
  } else {
    var x := a[|a| - 1];
    var aInit := a[..|a| - 1];
    assert a == aInit + [x];
    assert x in multiset(a) && multiset(a) == multiset(b);
    assert x in b;
    var idx :| 0 <= idx < |b| && b[idx] == x;
    var bRest := b[..idx] + b[idx+1..];
    assert b == b[..idx] + [x] + b[idx+1..];
    assert multiset(b) == multiset(b[..idx]) + multiset([x]) + multiset(b[idx+1..]);
    assert multiset(bRest) == multiset(b[..idx]) + multiset(b[idx+1..]);
    assert multiset(b) == multiset(bRest) + multiset([x]);
    assert multiset(a) == multiset(aInit) + multiset([x]);
    assert multiset(aInit) == multiset(a) - multiset([x]);
    assert multiset(bRest) == multiset(b) - multiset([x]);
    assert multiset(aInit) == multiset(bRest);
    ActiveOvenCountPermInvariant(aInit, bRest, minute);
    ActiveOvenCountAppend(aInit, x, minute);
    ActiveOvenCountRemove(b, idx, minute);
  }
}

lemma ActiveCountZeroMeansNoneActive(entries: seq<ScheduledStep>, t: SwiftInt, count: SwiftInt)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  requires TimelineScheduler_activeOvenCountPrefix(entries, t, count) == 0
  ensures forall k :: (0 <= k < count ==> !(TimelineScheduler_usesOven(entries[k].step.resource) && entries[k].startMinute <= t && t < entries[k].endMinute))
  decreases count
{
  reveal TimelineScheduler_activeOvenCountPrefix();
  if count > 0 {
    ActiveCountZeroMeansNoneActive(entries, t, count - 1);
  }
}

/// Monotonicity helper: if every oven step in `entries[..count]` active at `t`
/// is ALSO active at `m`, then `activeOvenCount(t) <= activeOvenCount(m)`.
lemma ActiveOvenCountDominated(
  entries: seq<ScheduledStep>,
  t: SwiftInt,
  m: SwiftInt,
  count: SwiftInt
)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  requires forall k :: (0 <= k < count && TimelineScheduler_usesOven(entries[k].step.resource) && entries[k].startMinute <= t && t < entries[k].endMinute ==> entries[k].startMinute <= m && m < entries[k].endMinute)
  ensures TimelineScheduler_activeOvenCountPrefix(entries, t, count) <=
    TimelineScheduler_activeOvenCountPrefix(entries, m, count)
  decreases count
{
  reveal TimelineScheduler_activeOvenCountPrefix();
  if count > 0 {
    ActiveOvenCountDominated(entries, t, m, count - 1);
  }
}

/// Finds the maximum startMinute among oven steps in `entries[..count]` active at `t`.
lemma MaxActiveStartAt(entries: seq<ScheduledStep>, t: SwiftInt, count: SwiftInt)
  returns (hasActive: bool, maxStart: SwiftInt)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  ensures !hasActive ==> TimelineScheduler_activeOvenCountPrefix(entries, t, count) == 0
  ensures hasActive ==>
    maxStart <= t &&
    (exists k :: (0 <= k < count && TimelineScheduler_usesOven(entries[k].step.resource) && entries[k].startMinute <= t && t < entries[k].endMinute && entries[k].startMinute == maxStart)) &&
    (forall k :: (0 <= k < count && TimelineScheduler_usesOven(entries[k].step.resource) && entries[k].startMinute <= t && t < entries[k].endMinute ==> entries[k].startMinute <= maxStart))
  decreases count
{
  reveal TimelineScheduler_activeOvenCountPrefix();
  if count == 0 {
    hasActive := false;
    maxStart := 0;
  } else {
    var prevHas, prevMax := MaxActiveStartAt(entries, t, count - 1);
    var e := entries[count - 1];
    if TimelineScheduler_usesOven(e.step.resource) && e.startMinute <= t && t < e.endMinute {
      hasActive := true;
      if !prevHas {
        ActiveCountZeroMeansNoneActive(entries, t, count - 1);
        maxStart := e.startMinute;
      } else if e.startMinute > prevMax {
        maxStart := e.startMinute;
      } else {
        maxStart := prevMax;
      }
    } else {
      hasActive := prevHas;
      maxStart := prevMax;
    }
  }
}

/// Critical Event-Point Theorem:
/// Checking rack capacity at `{ start } U { e.startMinute | start <= e.startMinute < end }`
/// implies rack capacity `< capacity` at EVERY integer minute `t in [start, end)`!
lemma CriticalPointRackCapacityLemma(
  existing: seq<ScheduledStep>,
  start: SwiftInt,
  end: SwiftInt,
  capacity: SwiftInt
)
  requires |existing| <= 9223372036854775807
  requires capacity >= 1 && start < end
  requires TimelineScheduler_activeOvenCountPrefix(existing, start, |existing|) < capacity
  requires forall k :: (0 <= k < |existing| && TimelineScheduler_usesOven(existing[k].step.resource) && start <= existing[k].startMinute && existing[k].startMinute < end ==> TimelineScheduler_activeOvenCountPrefix(existing, existing[k].startMinute, |existing|) < capacity)
  ensures forall t: SwiftInt :: (start <= t && t < end ==> TimelineScheduler_activeOvenCountPrefix(existing, t, |existing|) < capacity)
{
  forall t: SwiftInt | start <= t && t < end
    ensures TimelineScheduler_activeOvenCountPrefix(existing, t, |existing|) < capacity
  {
    var hasActive, maxStart := MaxActiveStartAt(existing, t, |existing|);
    if !hasActive {
      assert TimelineScheduler_activeOvenCountPrefix(existing, t, |existing|) == 0 < capacity;
    } else {
      var m: SwiftInt := if maxStart < start then start else maxStart;
      assert start <= m && m <= t && m < end;
      ActiveOvenCountDominated(existing, t, m, |existing|);
      if m == start {
        assert TimelineScheduler_activeOvenCountPrefix(existing, m, |existing|) < capacity;
      } else {
        assert m == maxStart;
        assert exists k :: (0 <= k < |existing| && TimelineScheduler_usesOven(existing[k].step.resource) && existing[k].startMinute == m);
        assert TimelineScheduler_activeOvenCountPrefix(existing, m, |existing|) < capacity;
      }
    }
  }
}

/// Termination Lemma (Backward): jumping `bound` strictly down to an existing oven step's
/// `startMinute` strictly decreases `ovenStartBeforeCount`.
lemma OvenStartBeforeStrictlyDecreases(
  entries: seq<ScheduledStep>,
  oldBound: SwiftInt,
  newBound: SwiftInt,
  witnessIdx: int,
  count: SwiftInt
)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  requires newBound < oldBound
  requires 0 <= witnessIdx < count
  requires TimelineScheduler_usesOven(entries[witnessIdx].step.resource)
  requires entries[witnessIdx].startMinute == newBound
  ensures TimelineScheduler_ovenStartBeforeCount(entries, newBound, count) <
    TimelineScheduler_ovenStartBeforeCount(entries, oldBound, count)
  decreases count
{
  reveal TimelineScheduler_ovenStartBeforeCount();
  if count - 1 == witnessIdx {
    OvenStartBeforeMonotone(entries, newBound, oldBound, count - 1);
  } else {
    OvenStartBeforeStrictlyDecreases(entries, oldBound, newBound, witnessIdx, count - 1);
  }
}

lemma OvenStartBeforeMonotone(
  entries: seq<ScheduledStep>,
  b1: SwiftInt,
  b2: SwiftInt,
  count: SwiftInt
)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  requires b1 <= b2
  ensures TimelineScheduler_ovenStartBeforeCount(entries, b1, count) <=
    TimelineScheduler_ovenStartBeforeCount(entries, b2, count)
  decreases count
{
  reveal TimelineScheduler_ovenStartBeforeCount();
  if count > 0 {
    OvenStartBeforeMonotone(entries, b1, b2, count - 1);
  }
}

/// Termination Lemma (Forward): jumping `bound` strictly up to an existing oven step's
/// `endMinute` strictly decreases `ovenEndAfterCount`.
lemma OvenEndAfterStrictlyDecreases(
  entries: seq<ScheduledStep>,
  oldBound: SwiftInt,
  newBound: SwiftInt,
  witnessIdx: int,
  count: SwiftInt
)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  requires oldBound < newBound
  requires 0 <= witnessIdx < count
  requires TimelineScheduler_usesOven(entries[witnessIdx].step.resource)
  requires entries[witnessIdx].endMinute == newBound
  ensures TimelineScheduler_ovenEndAfterCount(entries, newBound, count) <
    TimelineScheduler_ovenEndAfterCount(entries, oldBound, count)
  decreases count
{
  reveal TimelineScheduler_ovenEndAfterCount();
  if count - 1 == witnessIdx {
    OvenEndAfterMonotone(entries, oldBound, newBound, count - 1);
  } else {
    OvenEndAfterStrictlyDecreases(entries, oldBound, newBound, witnessIdx, count - 1);
  }
}

lemma OvenEndAfterMonotone(
  entries: seq<ScheduledStep>,
  b1: SwiftInt,
  b2: SwiftInt,
  count: SwiftInt
)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  requires b1 <= b2
  ensures TimelineScheduler_ovenEndAfterCount(entries, b2, count) <=
    TimelineScheduler_ovenEndAfterCount(entries, b1, count)
  decreases count
{
  reveal TimelineScheduler_ovenEndAfterCount();
  if count > 0 {
    OvenEndAfterMonotone(entries, b1, b2, count - 1);
  }
}

/// Pure unbounded mathematical oven occupancy over ALL integers `t in Z`
/// (proving rack capacity holds for every integer minute, not just 64-bit `SwiftInt`).
ghost function ActiveOvenCountUnbounded(entries: seq<ScheduledStep>, minute: int): int
  decreases |entries|
{
  if |entries| == 0 then 0
  else
    var last := entries[|entries| - 1];
    ActiveOvenCountUnbounded(entries[..|entries| - 1], minute) +
    (if TimelineScheduler_usesOven(last.step.resource) &&
        (last.startMinute as int) <= minute && minute < (last.endMinute as int)
     then 1 else 0)
}

lemma ActiveOvenCountMatchesUnbounded(entries: seq<ScheduledStep>, minute: SwiftInt)
  requires |entries| <= 9223372036854775807
  ensures ActiveOvenCountUnbounded(entries, minute) ==
    TimelineScheduler_activeOvenCountPrefix(entries, minute, |entries|)
  decreases |entries|
{
  reveal TimelineScheduler_activeOvenCountPrefix();
  if |entries| > 0 {
    var init := entries[..|entries| - 1];
    ActiveOvenCountMatchesUnbounded(init, minute);
    ActiveOvenCountPrefixSame(entries, init, minute, |init|);
  }
}

lemma ActiveOvenCountZeroOutsideBounds(entries: seq<ScheduledStep>, minute: int)
  requires minute < -9223372036854775808 || minute > 9223372036854775807
  ensures ActiveOvenCountUnbounded(entries, minute) == 0
  decreases |entries|
{
  if |entries| > 0 {
    ActiveOvenCountZeroOutsideBounds(entries[..|entries| - 1], minute);
  }
}

/// Unbounded Rack Capacity Theorem:
/// Lifts the verified 64-bit `SwiftInt` postcondition of `buildSchedule` / `delayStep`
/// to EVERY mathematical integer minute `t in Z`!
lemma UnboundedRackCapacityTheorem(entries: seq<ScheduledStep>, capacity: SwiftInt)
  requires |entries| <= 9223372036854775807 && capacity >= 1
  requires forall t: SwiftInt :: TimelineScheduler_activeOvenCountPrefix(entries, t, |entries|) <= capacity
  ensures forall t: int :: ActiveOvenCountUnbounded(entries, t) <= capacity
{
  forall t: int
    ensures ActiveOvenCountUnbounded(entries, t) <= capacity
  {
    if -9223372036854775808 <= t <= 9223372036854775807 {
      ActiveOvenCountMatchesUnbounded(entries, t);
    } else {
      ActiveOvenCountZeroOutsideBounds(entries, t);
    }
  }
}

/// Cycle Detection Completeness Theorem:
/// If a meal plan contains ANY dependency cycle (of any length >= 1),
/// NO valid schedule satisfying exact positive durations and DAG precedence can exist!
/// Therefore `buildSchedule` MUST reject every cyclic meal plan.
lemma DependencyCycleImpossibleInValidSchedule(
  entries: seq<ScheduledStep>,
  cycle: seq<int>
)
  requires |cycle| >= 1
  requires forall k :: 0 <= k < |cycle| ==> 0 <= cycle[k] < |entries|
  requires forall i :: 0 <= i < |entries| ==> entries[i].startMinute < entries[i].endMinute
  requires forall k :: 0 <= k && k + 1 < |cycle| ==> entries[cycle[k]].endMinute <= entries[cycle[k + 1]].startMinute
  requires entries[cycle[|cycle| - 1]].endMinute <= entries[cycle[0]].startMinute
  ensures false
{
  var last := |cycle| - 1;
  CycleChainStrictIncrease(entries, cycle, last);
  assert entries[cycle[0]].startMinute < entries[cycle[last]].endMinute;
  assert entries[cycle[last]].endMinute <= entries[cycle[0]].startMinute;
}

lemma CycleChainStrictIncrease(entries: seq<ScheduledStep>, cycle: seq<int>, k: int)
  requires 0 <= k < |cycle|
  requires forall j :: 0 <= j < |cycle| ==> 0 <= cycle[j] < |entries|
  requires forall i :: 0 <= i < |entries| ==> entries[i].startMinute < entries[i].endMinute
  requires forall j :: 0 <= j && j + 1 < |cycle| ==> entries[cycle[j]].endMinute <= entries[cycle[j + 1]].startMinute
  ensures entries[cycle[0]].startMinute < entries[cycle[k]].endMinute
  decreases k
{
  if k == 0 {
  } else {
    CycleChainStrictIncrease(entries, cycle, k - 1);
    assert entries[cycle[k - 1]].endMinute <= entries[cycle[k]].startMinute;
  }
}

/// Zero-warning universal rack-capacity lift lemmas used inside `buildSchedule` & `delayStep`.
lemma ActiveOvenCountZeroAll(entries: seq<ScheduledStep>, capacity: SwiftInt)
  requires |entries| == 0 && capacity >= 1
  ensures forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(entries, t, 0) <= capacity)
{
  forall t: int {:nowarn} | -9223372036854775808 <= t <= 9223372036854775807
    ensures TimelineScheduler_activeOvenCountPrefix(entries, t, 0) <= capacity
  {
    ActiveOvenCountZero(entries, t);
  }
}

lemma ActiveOvenCountAppendAll(entries: seq<ScheduledStep>, next: ScheduledStep, capacity: SwiftInt)
  requires |entries| < 9223372036854775807 && capacity >= 1
  requires forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(entries, t, |entries|) <= capacity)
  requires TimelineScheduler_usesOven(next.step.resource) ==>
    (forall t: int {:nowarn} :: (next.startMinute <= t && t < next.endMinute ==> TimelineScheduler_activeOvenCountPrefix(entries, t, |entries|) < capacity))
  ensures forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(entries + [next], t, |entries + [next]|) <= capacity)
{
  forall t: int {:nowarn} | -9223372036854775808 <= t <= 9223372036854775807
    ensures TimelineScheduler_activeOvenCountPrefix(entries + [next], t, |entries + [next]|) <= capacity
  {
    ActiveOvenCountAppend(entries, next, t);
  }
}

lemma ActiveOvenCountPermAll(a: seq<ScheduledStep>, b: seq<ScheduledStep>, capacity: SwiftInt)
  requires |a| <= 9223372036854775807 && |b| <= 9223372036854775807
  requires Perm(a, b)
  requires forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(a, t, |a|) <= capacity)
  ensures forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(b, t, |b|) <= capacity)
{
  forall t: int {:nowarn} | -9223372036854775808 <= t <= 9223372036854775807
    ensures TimelineScheduler_activeOvenCountPrefix(b, t, |b|) <= capacity
  {
    ActiveOvenCountPermInvariant(a, b, t);
  }
}

lemma PermImpliesElementsMatch(a: seq<ScheduledStep>, b: seq<ScheduledStep>)
  requires Perm(a, b)
  ensures forall i :: 0 <= i < |a| ==> a[i] in b
  ensures forall j :: 0 <= j < |b| ==> b[j] in a
{
  forall i | 0 <= i < |a|
    ensures a[i] in b
  {
    assert a[i] in multiset(a) && multiset(a) == multiset(b);
  }
  forall j | 0 <= j < |b|
    ensures b[j] in a
  {
    assert b[j] in multiset(b) && multiset(b) == multiset(a);
  }
}

lemma PermElementInOther(a: seq<ScheduledStep>, b: seq<ScheduledStep>, i: int)
  requires Perm(a, b) && 0 <= i < |a|
  ensures exists j :: 0 <= j < |b| && a[i] == b[j]
{
  assert a[i] in multiset(a) && multiset(a) == multiset(b);
  assert a[i] in b;
  var j :| 0 <= j < |b| && b[j] == a[i];
  assert a[i] == b[j];
}

lemma MultisetCountAtLeastTwo(xs: seq<ScheduledStep>, p: int, q: int)
  requires 0 <= p < q < |xs| && xs[p] == xs[q]
  ensures multiset(xs)[xs[p]] >= 2
{
  var x := xs[p];
  assert xs == xs[..p] + [x] + xs[p + 1..q] + [x] + xs[q + 1..];
  assert multiset(xs) == multiset(xs[..p]) + multiset([x]) + multiset(xs[p + 1..q]) + multiset([x]) + multiset(xs[q + 1..]);
}

lemma DistinctIdsMultisetAtMostOne(xs: seq<ScheduledStep>, x: ScheduledStep)
  requires forall i, j :: 0 <= i < |xs| && 0 <= j < |xs| && i != j ==> xs[i].id != xs[j].id
  ensures multiset(xs)[x] <= 1
  decreases |xs|
{
  if |xs| == 0 {
  } else {
    var pref := xs[..|xs| - 1];
    var last := xs[|xs| - 1];
    assert xs == pref + [last];
    assert multiset(xs) == multiset(pref) + multiset([last]);
    DistinctIdsMultisetAtMostOne(pref, x);
    if last == x {
      if x in multiset(pref) {
        var idx :| 0 <= idx < |pref| && pref[idx] == x;
        assert xs[idx].id == xs[|xs| - 1].id && idx != |xs| - 1;
        assert false;
      }
      assert multiset(pref)[x] == 0;
    }
  }
}

lemma PermPreservesDistinctIds(a: seq<ScheduledStep>, b: seq<ScheduledStep>)
  requires Perm(a, b)
  requires forall i, j :: 0 <= i < |a| && 0 <= j < |a| && i != j ==> a[i].id != a[j].id
  ensures forall i, j :: 0 <= i < |b| && 0 <= j < |b| && i != j ==> b[i].id != b[j].id
{
  forall p, q | 0 <= p < |b| && 0 <= q < |b| && p != q
    ensures b[p].id != b[q].id
  {
    if b[p].id == b[q].id {
      if b[p] == b[q] {
        if p < q {
          MultisetCountAtLeastTwo(b, p, q);
        } else {
          MultisetCountAtLeastTwo(b, q, p);
        }
        DistinctIdsMultisetAtMostOne(a, b[p]);
        assert multiset(a)[b[p]] == multiset(b)[b[p]];
        assert false;
      } else {
        PermElementInOther(b, a, p);
        PermElementInOther(b, a, q);
        var i :| 0 <= i < |a| && a[i] == b[p];
        var j :| 0 <= j < |a| && a[j] == b[q];
        assert i != j && a[i].id == a[j].id;
        assert false;
      }
    }
  }
}

lemma InsertPreservesPermAndSorted(xs: seq<ScheduledStep>, entries: seq<ScheduledStep>, i: int, pos: int, next: ScheduledStep)
  requires 0 <= i < |entries| && next == entries[i]
  requires Perm(xs, entries[..i])
  requires 0 <= pos <= |xs|
  requires forall a :: 0 <= a && a + 1 < |xs| ==> xs[a].startMinute <= xs[a + 1].startMinute
  requires forall k :: 0 <= k < pos ==> xs[k].startMinute <= next.startMinute
  requires pos < |xs| ==> next.startMinute < xs[pos].startMinute
  ensures var ys := xs[..pos] + [next] + xs[pos..];
    Perm(ys, entries[..i + 1]) &&
    (forall a :: 0 <= a && a + 1 < |ys| ==> ys[a].startMinute <= ys[a + 1].startMinute) &&
    (forall a :: 0 <= a < |ys| ==> (ys[a] == next || exists b :: 0 <= b < |xs| && ys[a] == xs[b]))
{
  var ys := xs[..pos] + [next] + xs[pos..];
  assert xs == xs[..pos] + xs[pos..];
  assert multiset(xs) == multiset(xs[..pos]) + multiset(xs[pos..]);
  assert multiset(ys) == multiset(xs[..pos]) + multiset([next]) + multiset(xs[pos..]);
  assert entries[..i + 1] == entries[..i] + [next];
  assert multiset(entries[..i + 1]) == multiset(entries[..i]) + multiset([next]);
  assert multiset(ys) == multiset(entries[..i + 1]);
  forall a | 0 <= a && a + 1 < |ys|
    ensures ys[a].startMinute <= ys[a + 1].startMinute
  {
    if a + 1 < pos {
      assert ys[a] == xs[a] && ys[a + 1] == xs[a + 1];
    } else if a + 1 == pos {
      assert ys[a] == xs[a] && ys[a + 1] == next;
    } else if a == pos {
      assert ys[a] == next && ys[a + 1] == xs[pos];
    } else {
      assert ys[a] == xs[a - 1] && ys[a + 1] == xs[a];
    }
  }
  forall a | 0 <= a < |ys|
    ensures ys[a] == next || exists b :: 0 <= b < |xs| && ys[a] == xs[b]
  {
    if a < pos {
      assert ys[a] == xs[a];
    } else if a == pos {
      assert ys[a] == next;
    } else {
      assert ys[a] == xs[a - 1];
    }
  }
}

/// Helper for `RecipeEngine.moveIngredient`: removing at `from` and inserting at `to` is a permutation!
lemma RemoveInsertPreservesPerm<T>(xs: seq<T>, fromIdx: int, toIdx: int)
  requires 0 <= fromIdx < |xs|
  requires 0 <= toIdx < |xs|
  ensures var removed := xs[..fromIdx] + xs[fromIdx + 1..];
    var inserted := removed[..toIdx] + [xs[fromIdx]] + removed[toIdx..];
    Perm(inserted, xs)
{
  var item := xs[fromIdx];
  var removed := xs[..fromIdx] + xs[fromIdx + 1..];
  assert xs == xs[..fromIdx] + [item] + xs[fromIdx + 1..];
  assert multiset(xs) == multiset(xs[..fromIdx]) + multiset([item]) + multiset(xs[fromIdx + 1..]);
  assert multiset(removed) == multiset(xs[..fromIdx]) + multiset(xs[fromIdx + 1..]);
  var inserted := removed[..toIdx] + [item] + removed[toIdx..];
  assert removed == removed[..toIdx] + removed[toIdx..];
  assert multiset(inserted) == multiset(removed[..toIdx]) + multiset([item]) + multiset(removed[toIdx..]);
  assert multiset(inserted) == multiset(removed) + multiset([item]) == multiset(xs);
}

/// Pigeonhole Surjectivity Lemma:
/// Any sequence of `n` pairwise-distinct integers in `0 ..< n` hits every `k in 0 ..< n`.
ghost function RangeSet(n: int): set<int>
  requires n >= 0
  ensures |RangeSet(n)| == n
  ensures forall k :: k in RangeSet(n) <==> 0 <= k < n
  decreases n
{
  if n == 0 then {} else RangeSet(n - 1) + {n - 1}
}

lemma DistinctSeqInRangeHits(xs: seq<SwiftInt>, n: int, k: int)
  requires n >= 0 && |xs| == n && 0 <= k < n
  requires forall i :: 0 <= i < n ==> 0 <= xs[i] < n
  requires forall i, j :: 0 <= i < n && 0 <= j < n && i != j ==> xs[i] != xs[j]
  ensures exists p :: 0 <= p < n && xs[p] == k
{
  var s: set<int> := set i | 0 <= i < n :: xs[i] as int;
  var full: set<int> := RangeSet(n);
  DistinctSeqImageCard(xs, n);
  assert s <= full;
  assert |s| == n && |full| == n;
  if s != full {
    var diff := full - s;
    assert |diff| == |full| - |s| == 0;
    assert diff == {};
    assert false;
  }
  assert k in full && full == s;
  var p :| 0 <= p < n && (xs[p] as int) == k;
  assert xs[p] == k;
}

lemma DistinctSeqImageCard(xs: seq<SwiftInt>, m: int)
  requires 0 <= m <= |xs|
  requires forall i, j :: 0 <= i < m && 0 <= j < m && i != j ==> xs[i] != xs[j]
  ensures |set i | 0 <= i < m :: xs[i] as int| == m
  decreases m
{
  if m == 0 {
    assert (set i | 0 <= i < 0 :: xs[i] as int) == {};
  } else {
    DistinctSeqImageCard(xs, m - 1);
    var prev := set i | 0 <= i < m - 1 :: xs[i] as int;
    var cur := set i | 0 <= i < m :: xs[i] as int;
    assert cur == prev + {xs[m - 1] as int};
    assert (xs[m - 1] as int) !in prev;
  }
}

lemma DistinctIdSetCard(xs: seq<ScheduledStep>, m: int)
  requires 0 <= m <= |xs|
  requires forall i, j :: 0 <= i < m && 0 <= j < m && i != j ==> xs[i].id != xs[j].id
  ensures |set i | 0 <= i < m :: xs[i].id| == m
  decreases m
{
  if m == 0 {
    assert (set i | 0 <= i < 0 :: xs[i].id) == {};
  } else {
    DistinctIdSetCard(xs, m - 1);
    var prev := set i | 0 <= i < m - 1 :: xs[i].id;
    var cur := set i | 0 <= i < m :: xs[i].id;
    assert cur == prev + {xs[m - 1].id};
    assert xs[m - 1].id !in prev;
  }
}

lemma IdSetCardUpperBound(xs: seq<ScheduledStep>, m: int)
  requires 0 <= m <= |xs|
  ensures |set i | 0 <= i < m :: xs[i].id| <= m
  decreases m
{
  if m == 0 {
    assert (set i | 0 <= i < 0 :: xs[i].id) == {};
  } else {
    IdSetCardUpperBound(xs, m - 1);
    var prev := set i | 0 <= i < m - 1 :: xs[i].id;
    var cur := set i | 0 <= i < m :: xs[i].id;
    assert cur == prev + {xs[m - 1].id};
  }
}

lemma DistinctIdsBoundByPool(placed: seq<ScheduledStep>, pool: seq<ScheduledStep>, extraIdx: int)
  requires 0 <= extraIdx < |pool|
  requires forall a, b :: 0 <= a < |placed| && 0 <= b < |placed| && a != b ==> placed[a].id != placed[b].id
  requires forall p :: 0 <= p < |placed| ==> exists k :: 0 <= k < |pool| && placed[p].id == pool[k].id
  requires forall p :: 0 <= p < |placed| ==> placed[p].id != pool[extraIdx].id
  ensures |placed| < |pool|
{
  var sPlaced := set p | 0 <= p < |placed| :: placed[p].id;
  var sPool := set k | 0 <= k < |pool| :: pool[k].id;
  DistinctIdSetCard(placed, |placed|);
  IdSetCardUpperBound(pool, |pool|);
  assert sPlaced <= sPool;
  assert pool[extraIdx].id in sPool;
  assert pool[extraIdx].id !in sPlaced;
  var sPlus := sPlaced + {pool[extraIdx].id};
  assert sPlus <= sPool;
  assert sPool == sPlus + (sPool - sPlus) && sPlus !! (sPool - sPlus);
  assert |sPlus| == |sPlaced| + 1;
  assert |sPlus| <= |sPool|;
}

lemma MapInsertCardBound<K, V>(m: map<K, V>, k: K, v: V)
  ensures |m[k := v]| <= |m| + 1
{
  var m2 := m[k := v];
  assert m2.Keys == m.Keys + {k};
  assert |m2| == |m2.Keys| <= |m.Keys| + 1 == |m| + 1;
}

lemma {:isolate_assertions} BuildSchedulePermTransfer(
  scheduled: seq<ScheduledStep>,
  sorted: seq<ScheduledStep>,
  plan: MealPlan,
  revTopo: seq<SwiftInt>
)
  requires |scheduled| <= 9223372036854775807 && |sorted| <= 9223372036854775807
  requires Perm(sorted, scheduled)
  requires |scheduled| == |plan.steps| && |revTopo| == |plan.steps|
  requires forall a :: 0 <= a < |revTopo| ==> 0 <= revTopo[a] < |plan.steps|
  requires forall a, b :: 0 <= a < |revTopo| && 0 <= b < |revTopo| && a != b ==> revTopo[a] != revTopo[b]
  requires forall a :: 0 <= a < |scheduled| ==> scheduled[a].step == plan.steps[revTopo[a]]
  requires forall q :: 0 <= q < |scheduled| ==>
    scheduled[q].id == scheduled[q].step.id &&
    (scheduled[q].endMinute as int) - (scheduled[q].startMinute as int) == scheduled[q].step.durationMinutes &&
    scheduled[q].step.durationMinutes > 0 &&
    scheduled[q].endMinute <= plan.targetServeMinute &&
    scheduled[q].status == pending()
  requires forall a, b :: 0 <= a < |scheduled| && 0 <= b < |scheduled| && a != b ==> scheduled[a].id != scheduled[b].id
  requires forall a, b :: 0 <= a < |scheduled| && 0 <= b < |scheduled| && scheduled[b].id in scheduled[a].step.dependencies ==> scheduled[b].endMinute <= scheduled[a].startMinute
  requires forall a, b :: 0 <= a < |scheduled| && 0 <= b < |scheduled| && a != b ==> !TimelineScheduler_hasTemperatureConflict(scheduled[a], scheduled[b])
  requires forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(scheduled, t, |scheduled|) <= plan.ovenRackCapacity)
  ensures |sorted| == |plan.steps|
  ensures forall i: int {:nowarn} :: 0 <= i < |sorted| ==> TimelineScheduler_containsPlanStepPrefix(plan.steps, sorted[i].step, |plan.steps|)
  ensures forall j: int {:nowarn} :: 0 <= j < |plan.steps| ==> TimelineScheduler_containsStepPrefix(sorted, plan.steps[j], |sorted|)
  ensures forall q :: 0 <= q < |sorted| ==>
    sorted[q].id == sorted[q].step.id &&
    (sorted[q].endMinute as int) - (sorted[q].startMinute as int) == sorted[q].step.durationMinutes &&
    sorted[q].step.durationMinutes > 0 &&
    sorted[q].endMinute <= plan.targetServeMinute &&
    sorted[q].status == pending()
  ensures forall a, b :: 0 <= a < |sorted| && 0 <= b < |sorted| && a != b ==> sorted[a].id != sorted[b].id
  ensures forall a, b :: 0 <= a < |sorted| && 0 <= b < |sorted| && sorted[b].id in sorted[a].step.dependencies ==> sorted[b].endMinute <= sorted[a].startMinute
  ensures forall a, b :: 0 <= a < |sorted| && 0 <= b < |sorted| && a != b ==> !TimelineScheduler_hasTemperatureConflict(sorted[a], sorted[b])
  ensures forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(sorted, t, |sorted|) <= plan.ovenRackCapacity)
{
  assert |sorted| == |multiset(sorted)| == |multiset(scheduled)| == |scheduled|;
  PermPreservesDistinctIds(scheduled, sorted);
  ActiveOvenCountPermAll(scheduled, sorted, plan.ovenRackCapacity);
  forall q | 0 <= q < |sorted|
    ensures sorted[q].id == sorted[q].step.id &&
      (sorted[q].endMinute as int) - (sorted[q].startMinute as int) == sorted[q].step.durationMinutes &&
      sorted[q].step.durationMinutes > 0 &&
      sorted[q].endMinute <= plan.targetServeMinute &&
      sorted[q].status == pending()
  {
    PermElementInOther(sorted, scheduled, q);
  }
  forall a, b | 0 <= a < |sorted| && 0 <= b < |sorted| && sorted[b].id in sorted[a].step.dependencies
    ensures sorted[b].endMinute <= sorted[a].startMinute
  {
    PermElementInOther(sorted, scheduled, a);
    PermElementInOther(sorted, scheduled, b);
    var i :| 0 <= i < |scheduled| && scheduled[i] == sorted[a];
    var j :| 0 <= j < |scheduled| && scheduled[j] == sorted[b];
    assert scheduled[j].endMinute <= scheduled[i].startMinute;
  }
  forall a, b | 0 <= a < |sorted| && 0 <= b < |sorted| && a != b
    ensures !TimelineScheduler_hasTemperatureConflict(sorted[a], sorted[b])
  {
    PermElementInOther(sorted, scheduled, a);
    PermElementInOther(sorted, scheduled, b);
    var i :| 0 <= i < |scheduled| && scheduled[i] == sorted[a];
    var j :| 0 <= j < |scheduled| && scheduled[j] == sorted[b];
    assert sorted[a].id != sorted[b].id;
    assert i != j;
  }
  forall i | 0 <= i < |sorted|
    ensures TimelineScheduler_containsPlanStepPrefix(plan.steps, sorted[i].step, |plan.steps|)
  {
    PermElementInOther(sorted, scheduled, i);
    var k :| 0 <= k < |scheduled| && scheduled[k] == sorted[i];
    assert 0 <= revTopo[k] < |plan.steps| && sorted[i].step == plan.steps[revTopo[k]];
    ContainsPlanStepPrefixFromIndex(plan.steps, sorted[i].step, |plan.steps|, revTopo[k] as int);
  }
  forall j | 0 <= j < |plan.steps|
    ensures TimelineScheduler_containsStepPrefix(sorted, plan.steps[j], |sorted|)
  {
    DistinctSeqInRangeHits(revTopo, |plan.steps|, j);
    var k :| 0 <= k < |revTopo| && (revTopo[k] as int) == j;
    assert scheduled[k].step == plan.steps[j];
    PermElementInOther(scheduled, sorted, k);
    var m :| 0 <= m < |sorted| && sorted[m] == scheduled[k];
    ContainsStepPrefixFromIndex(sorted, plan.steps[j], |sorted|, m);
  }
}

lemma ContainsStepPrefixFromIndex(entries: seq<ScheduledStep>, step: CookingStep, count: SwiftInt, idx: int)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  requires forall i0: int :: 0 <= i0 < |entries| ==> |entries[i0].step.dependencies| <= 9223372036854775807
  requires |step.dependencies| <= 9223372036854775807
  requires 0 <= idx < count && entries[idx].step == step
  ensures TimelineScheduler_containsStepPrefix(entries, step, count)
  decreases count
{
  reveal TimelineScheduler_containsStepPrefix();
  if entries[count - 1].step != step {
    ContainsStepPrefixFromIndex(entries, step, count - 1, idx);
  }
}

lemma ContainsPlanStepPrefixFromIndex(steps: seq<CookingStep>, step: CookingStep, count: SwiftInt, idx: int)
  requires 0 <= count <= |steps| && |steps| <= 9223372036854775807
  requires forall i0: int :: 0 <= i0 < |steps| ==> |steps[i0].dependencies| <= 9223372036854775807
  requires |step.dependencies| <= 9223372036854775807
  requires 0 <= idx < count && steps[idx] == step
  ensures TimelineScheduler_containsPlanStepPrefix(steps, step, count)
  decreases count
{
  reveal TimelineScheduler_containsPlanStepPrefix();
  if steps[count - 1] != step {
    ContainsPlanStepPrefixFromIndex(steps, step, count - 1, idx);
  }
}

lemma ContainsStepIDPrefixFromIndex(entries: seq<ScheduledStep>, id: SwiftUUID, count: SwiftInt, idx: int)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  requires 0 <= idx < count && entries[idx].id == id
  ensures TimelineScheduler_containsStepIDPrefix(entries, id, count)
  decreases count
{
  reveal TimelineScheduler_containsStepIDPrefix();
  if entries[count - 1].id != id {
    ContainsStepIDPrefixFromIndex(entries, id, count - 1, idx);
  }
}

lemma ContainsStepIDPrefixToIndex(entries: seq<ScheduledStep>, id: SwiftUUID, count: SwiftInt)
  requires 0 <= count <= |entries| && |entries| <= 9223372036854775807
  requires TimelineScheduler_containsStepIDPrefix(entries, id, count)
  ensures exists idx :: 0 <= idx < count && entries[idx].id == id
  decreases count
{
  reveal TimelineScheduler_containsStepIDPrefix();
  if entries[count - 1].id == id {
    assert 0 <= count - 1 < count && entries[count - 1].id == id;
  } else {
    ContainsStepIDPrefixToIndex(entries, id, count - 1);
  }
}

lemma DistinctIndicesBoundByPool(indices: seq<SwiftInt>, n: int, extraIdx: int)
  requires n >= 0 && 0 <= extraIdx < n
  requires forall p :: 0 <= p < |indices| ==> 0 <= indices[p] < n && indices[p] != extraIdx
  requires forall a, b :: 0 <= a < |indices| && 0 <= b < |indices| && a != b ==> indices[a] != indices[b]
  ensures |indices| < n
{
  var s := set p | 0 <= p < |indices| :: indices[p] as int;
  var full := RangeSet(n);
  DistinctSeqImageCard(indices, |indices|);
  assert s <= full;
  assert extraIdx in full && extraIdx !in s;
  var sPlus := s + {extraIdx};
  assert sPlus <= full;
  assert full == sPlus + (full - sPlus) && sPlus !! (full - sPlus);
  assert |sPlus| == |s| + 1;
  assert |sPlus| <= |full| == n;
}

lemma {:isolate_assertions} DelayStepPermTransfer(
  orig: seq<ScheduledStep>,
  baseEntries: seq<ScheduledStep>,
  placed: seq<ScheduledStep>,
  placedIndices: seq<SwiftInt>,
  sorted: seq<ScheduledStep>,
  stepID: SwiftUUID,
  extraMinutes: SwiftInt,
  capacity: SwiftInt,
  maxEndSoFar: SwiftInt
)
  requires |orig| == |baseEntries| && |placed| == |orig| && |placedIndices| == |orig|
  requires |placed| <= 9223372036854775807 && |sorted| <= 9223372036854775807
  requires Perm(sorted, placed)
  requires forall a, b :: 0 <= a < |orig| && 0 <= b < |orig| && a != b ==> orig[a].id != orig[b].id && baseEntries[a].id != baseEntries[b].id
  requires forall k :: 0 <= k < |orig| ==>
    baseEntries[k].id == orig[k].id &&
    baseEntries[k].status == orig[k].status &&
    baseEntries[k].step.dependencies == orig[k].step.dependencies &&
    baseEntries[k].step.resource == orig[k].step.resource &&
    baseEntries[k].step.dishName == orig[k].step.dishName &&
    baseEntries[k].step.title == orig[k].step.title &&
    baseEntries[k].startMinute == orig[k].startMinute &&
    baseEntries[k].endMinute >= orig[k].endMinute &&
    (orig[k].id == stepID ==> orig[k].status != completed() && baseEntries[k].endMinute == (orig[k].endMinute as int) + (extraMinutes as int) && baseEntries[k].step.durationMinutes == (orig[k].step.durationMinutes as int) + (extraMinutes as int)) &&
    (orig[k].id != stepID ==> baseEntries[k] == orig[k])
  requires forall a :: 0 <= a < |placed| ==>
    placed[a].id == placed[a].step.id &&
    placed[a].step.durationMinutes > 0 &&
    (placed[a].endMinute as int) - (placed[a].startMinute as int) == placed[a].step.durationMinutes &&
    placed[a].endMinute <= maxEndSoFar
  requires forall a, b :: 0 <= a < |placed| && 0 <= b < |placed| && a != b ==>
    placed[a].id != placed[b].id && !TimelineScheduler_hasTemperatureConflict(placed[a], placed[b])
  requires forall a, b :: 0 <= a < |placed| && 0 <= b < |placed| && placed[b].id in placed[a].step.dependencies ==>
    placed[b].endMinute <= placed[a].startMinute
  requires forall p :: 0 <= p < |placed| ==>
    0 <= placedIndices[p] < |orig| &&
    placed[p].id == baseEntries[placedIndices[p]].id &&
    placed[p].step == baseEntries[placedIndices[p]].step &&
    placed[p].status == baseEntries[placedIndices[p]].status &&
    placed[p].startMinute >= baseEntries[placedIndices[p]].startMinute &&
    placed[p].endMinute >= baseEntries[placedIndices[p]].endMinute &&
    (baseEntries[placedIndices[p]].status != pending() ==> placed[p] == baseEntries[placedIndices[p]])
  requires forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(placed, t, |placed|) <= capacity)
  ensures |sorted| == |orig|
  ensures forall q :: 0 <= q < |sorted| ==>
    sorted[q].id == sorted[q].step.id &&
    (sorted[q].endMinute as int) - (sorted[q].startMinute as int) == sorted[q].step.durationMinutes &&
    sorted[q].step.durationMinutes > 0 &&
    sorted[q].endMinute <= maxEndSoFar
  ensures forall a, b :: 0 <= a < |sorted| && 0 <= b < |sorted| && a != b ==> sorted[a].id != sorted[b].id
  ensures forall a, b :: 0 <= a < |sorted| && 0 <= b < |sorted| && sorted[b].id in sorted[a].step.dependencies ==> sorted[b].endMinute <= sorted[a].startMinute
  ensures forall a, b :: 0 <= a < |sorted| && 0 <= b < |sorted| && a != b ==> !TimelineScheduler_hasTemperatureConflict(sorted[a], sorted[b])
  ensures forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(sorted, t, |sorted|) <= capacity)
  ensures forall a: int {:nowarn} :: 0 <= a < |orig| ==> TimelineScheduler_containsStepIDPrefix(sorted, orig[a].id, |sorted|)
  ensures forall a: int {:nowarn} :: forall b: int {:nowarn} ::
    0 <= a < |orig| && 0 <= b < |sorted| && sorted[b].id == orig[a].id ==>
      sorted[b].status == orig[a].status &&
      sorted[b].startMinute >= orig[a].startMinute &&
      sorted[b].endMinute >= orig[a].endMinute &&
      (orig[a].status == completed() ==> sorted[b].startMinute == orig[a].startMinute && sorted[b].endMinute == orig[a].endMinute) &&
      (orig[a].status == inProgress() && orig[a].id != stepID ==> sorted[b].startMinute == orig[a].startMinute && sorted[b].endMinute == orig[a].endMinute) &&
      (orig[a].status == inProgress() && orig[a].id == stepID ==> sorted[b].startMinute == orig[a].startMinute && sorted[b].endMinute == (orig[a].endMinute as int) + (extraMinutes as int))
  ensures forall a: int {:nowarn} :: forall b: int {:nowarn} ::
    0 <= a < |orig| && 0 <= b < |sorted| && sorted[b].id == orig[a].id ==>
      sorted[b].step.dependencies == orig[a].step.dependencies &&
      sorted[b].step.resource == orig[a].step.resource &&
      sorted[b].step.dishName == orig[a].step.dishName &&
      sorted[b].step.title == orig[a].step.title &&
      (orig[a].id == stepID ==> sorted[b].step.durationMinutes == (orig[a].step.durationMinutes as int) + (extraMinutes as int)) &&
      (orig[a].id != stepID ==> sorted[b].step.durationMinutes == orig[a].step.durationMinutes)
{
  assert |sorted| == |multiset(sorted)| == |multiset(placed)| == |placed|;
  PermPreservesDistinctIds(placed, sorted);
  ActiveOvenCountPermAll(placed, sorted, capacity);
  forall q | 0 <= q < |sorted|
    ensures sorted[q].id == sorted[q].step.id &&
      (sorted[q].endMinute as int) - (sorted[q].startMinute as int) == sorted[q].step.durationMinutes &&
      sorted[q].step.durationMinutes > 0 &&
      sorted[q].endMinute <= maxEndSoFar
  {
    PermElementInOther(sorted, placed, q);
  }
  forall a, b | 0 <= a < |sorted| && 0 <= b < |sorted| && sorted[b].id in sorted[a].step.dependencies
    ensures sorted[b].endMinute <= sorted[a].startMinute
  {
    PermElementInOther(sorted, placed, a);
    PermElementInOther(sorted, placed, b);
    var i :| 0 <= i < |placed| && placed[i] == sorted[a];
    var j :| 0 <= j < |placed| && placed[j] == sorted[b];
    assert placed[j].endMinute <= placed[i].startMinute;
  }
  forall a, b | 0 <= a < |sorted| && 0 <= b < |sorted| && a != b
    ensures !TimelineScheduler_hasTemperatureConflict(sorted[a], sorted[b])
  {
    PermElementInOther(sorted, placed, a);
    PermElementInOther(sorted, placed, b);
    var i :| 0 <= i < |placed| && placed[i] == sorted[a];
    var j :| 0 <= j < |placed| && placed[j] == sorted[b];
    assert sorted[a].id != sorted[b].id;
    assert i != j;
  }
  forall p1, p2 | 0 <= p1 < |placedIndices| && 0 <= p2 < |placedIndices| && p1 != p2
    ensures placedIndices[p1] != placedIndices[p2]
  {
    if placedIndices[p1] == placedIndices[p2] {
      assert placed[p1].id == baseEntries[placedIndices[p1]].id == placed[p2].id;
      assert false;
    }
  }
  forall a: int {:nowarn} | 0 <= a < |orig|
    ensures TimelineScheduler_containsStepIDPrefix(sorted, orig[a].id, |sorted|)
  {
    DistinctSeqInRangeHits(placedIndices, |orig|, a);
    var p :| 0 <= p < |placed| && placedIndices[p] == a;
    assert placed[p].id == baseEntries[a].id == orig[a].id;
    PermElementInOther(placed, sorted, p);
    var b :| 0 <= b < |sorted| && sorted[b] == placed[p];
    ContainsStepIDPrefixFromIndex(sorted, orig[a].id, |sorted|, b);
  }
  forall a: int {:nowarn}, b: int {:nowarn} | 0 <= a < |orig| && 0 <= b < |sorted| && sorted[b].id == orig[a].id
    ensures sorted[b].status == orig[a].status &&
      sorted[b].step.dependencies == orig[a].step.dependencies &&
      sorted[b].step.resource == orig[a].step.resource &&
      sorted[b].step.dishName == orig[a].step.dishName &&
      sorted[b].step.title == orig[a].step.title &&
      (orig[a].id == stepID ==> sorted[b].step.durationMinutes == (orig[a].step.durationMinutes as int) + (extraMinutes as int)) &&
      (orig[a].id != stepID ==> sorted[b].step.durationMinutes == orig[a].step.durationMinutes) &&
      sorted[b].startMinute >= orig[a].startMinute &&
      sorted[b].endMinute >= orig[a].endMinute &&
      (orig[a].status == completed() ==> sorted[b].startMinute == orig[a].startMinute && sorted[b].endMinute == orig[a].endMinute) &&
      (orig[a].status == inProgress() && orig[a].id != stepID ==> sorted[b].startMinute == orig[a].startMinute && sorted[b].endMinute == orig[a].endMinute) &&
      (orig[a].status == inProgress() && orig[a].id == stepID ==> sorted[b].startMinute == orig[a].startMinute && sorted[b].endMinute == (orig[a].endMinute as int) + (extraMinutes as int))
  {
    PermElementInOther(sorted, placed, b);
    var p :| 0 <= p < |placed| && placed[p] == sorted[b];
    var k := placedIndices[p];
    assert orig[k].id == baseEntries[k].id == placed[p].id == orig[a].id;
    assert k == a;
  }
}

/// Bijection Preservation Corollary for `delayStep`:
/// Combines `delayStep`'s triggered universal postconditions into the full existential
/// bijection statement: every step in the original schedule survives in the delayed
/// schedule with preserved status, monotonic shift, frozen completed steps, and
/// exact active-step handling.
lemma DelayStepBijectionPreservationTheorem(
  orig: seq<ScheduledStep>,
  delayed: seq<ScheduledStep>,
  stepID: SwiftUUID,
  extraMinutes: SwiftInt,
  a: int
)
  requires |delayed| == |orig| && |delayed| <= 9223372036854775807
  requires 0 <= a < |orig|
  requires TimelineScheduler_containsStepIDPrefix(delayed, orig[a].id, |delayed|)
  requires forall i, j :: 0 <= i < |orig| && 0 <= j < |delayed| && delayed[j].id == orig[i].id ==>
    delayed[j].status == orig[i].status &&
    delayed[j].startMinute >= orig[i].startMinute &&
    delayed[j].endMinute >= orig[i].endMinute &&
    (orig[i].status == completed() ==> delayed[j].startMinute == orig[i].startMinute && delayed[j].endMinute == orig[i].endMinute) &&
    (orig[i].status == inProgress() && orig[i].id != stepID ==> delayed[j].startMinute == orig[i].startMinute && delayed[j].endMinute == orig[i].endMinute) &&
    (orig[i].status == inProgress() && orig[i].id == stepID ==> delayed[j].startMinute == orig[i].startMinute && delayed[j].endMinute == (orig[i].endMinute as int) + (extraMinutes as int))
  ensures exists b :: (0 <= b < |delayed| &&
    delayed[b].id == orig[a].id &&
    delayed[b].status == orig[a].status &&
    delayed[b].startMinute >= orig[a].startMinute &&
    delayed[b].endMinute >= orig[a].endMinute &&
    (orig[a].status == completed() ==> delayed[b].startMinute == orig[a].startMinute && delayed[b].endMinute == orig[a].endMinute) &&
    (orig[a].status == inProgress() && orig[a].id != stepID ==> delayed[b].startMinute == orig[a].startMinute && delayed[b].endMinute == orig[a].endMinute) &&
    (orig[a].status == inProgress() && orig[a].id == stepID ==> delayed[b].startMinute == orig[a].startMinute && delayed[b].endMinute == (orig[a].endMinute as int) + (extraMinutes as int)))
{
  ContainsStepIDPrefixToIndex(delayed, orig[a].id, |delayed|);
  var b :| 0 <= b < |delayed| && delayed[b].id == orig[a].id;
  assert delayed[b].id == orig[a].id;
}

lemma {:isolate_assertions} DelayStepMiAppendHelper(
  orig: seq<ScheduledStep>,
  baseEntries: seq<ScheduledStep>,
  fwdTopo: seq<SwiftInt>,
  placed: seq<ScheduledStep>,
  placedIndices: seq<SwiftInt>,
  placedTopoPos: seq<SwiftInt>,
  mi: int,
  idx: int,
  newEntry: ScheduledStep,
  capacity: SwiftInt
)
  requires |orig| == |baseEntries| && |fwdTopo| == |orig| && |placed| == |placedIndices| && |placed| == |placedTopoPos|
  requires |placed| < 9223372036854775807 && capacity >= 1
  requires 0 <= mi < |orig| && idx == fwdTopo[mi] && 0 <= idx < |orig|
  requires baseEntries[idx].status == pending()
  requires newEntry.id == baseEntries[idx].id && newEntry.step == baseEntries[idx].step && newEntry.status == pending()
  requires newEntry.startMinute >= baseEntries[idx].startMinute && newEntry.endMinute >= baseEntries[idx].endMinute
  requires forall a, b :: 0 <= a < |orig| && 0 <= b < |orig| && a != b ==> orig[a].id != orig[b].id && baseEntries[a].id != baseEntries[b].id
  requires forall a, b :: 0 <= a < |fwdTopo| && 0 <= b < |fwdTopo| && a != b ==> fwdTopo[a] != fwdTopo[b]
  requires forall a, b :: 0 <= a < |placed| && 0 <= b < |placed| && a != b ==> placed[a].id != placed[b].id && !TimelineScheduler_hasTemperatureConflict(placed[a], placed[b])
  requires forall p :: 0 <= p < |placed| ==> !TimelineScheduler_hasTemperatureConflict(placed[p], newEntry)
  requires forall p :: 0 <= p < |placed| ==>
    0 <= placedIndices[p] < |orig| &&
    placed[p].id == baseEntries[placedIndices[p]].id &&
    (baseEntries[placedIndices[p]].status == pending() ==> 0 <= placedTopoPos[p] < mi && fwdTopo[placedTopoPos[p]] == placedIndices[p])
  requires forall t: int {:nowarn} :: (-9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(placed, t, |placed|) <= capacity)
  requires TimelineScheduler_usesOven(newEntry.step.resource) ==>
    (forall t: int {:nowarn} :: (newEntry.startMinute <= t && t < newEntry.endMinute ==> TimelineScheduler_activeOvenCountPrefix(placed, t, |placed|) < capacity))
  ensures |placed| < |orig|
  ensures var nextPlaced := placed + [newEntry];
    (forall a, b :: 0 <= a < |nextPlaced| && 0 <= b < |nextPlaced| && a != b ==> nextPlaced[a].id != nextPlaced[b].id && !TimelineScheduler_hasTemperatureConflict(nextPlaced[a], nextPlaced[b])) &&
    (forall t: int {:nowarn} :: -9223372036854775808 <= t && t <= 9223372036854775807 ==> TimelineScheduler_activeOvenCountPrefix(nextPlaced, t, |nextPlaced|) <= capacity)
{
  forall p | 0 <= p < |placed|
    ensures placedIndices[p] != idx && placed[p].id != baseEntries[idx].id && !TimelineScheduler_hasTemperatureConflict(newEntry, placed[p])
  {
    var k := placedIndices[p];
    if k == idx {
      assert baseEntries[idx].status == pending();
      var m := placedTopoPos[p];
      assert 0 <= m < mi && fwdTopo[m] == idx == fwdTopo[mi] && m != mi;
      assert false;
    }
    assert baseEntries[k].id != baseEntries[idx].id;
    assert !TimelineScheduler_hasTemperatureConflict(placed[p], newEntry);
  }
  forall a, b | 0 <= a < |placedIndices| && 0 <= b < |placedIndices| && a != b
    ensures placedIndices[a] != placedIndices[b]
  {
    if placedIndices[a] == placedIndices[b] {
      assert placed[a].id == baseEntries[placedIndices[a]].id == placed[b].id;
      assert false;
    }
  }
  DistinctIndicesBoundByPool(placedIndices, |orig|, idx);
  ActiveOvenCountAppendAll(placed, newEntry, capacity);
}

