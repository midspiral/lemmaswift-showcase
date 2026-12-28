// Standalone authored flagship theorems for TalkTimerCore (0 dafny audit findings).
// Every theorem proves an algebraic, conservation, monotonicity, or state-machine
// property directly over the LemmaSwift-translated Swift 6 declarations with zero axioms.

// ============================================================================
// 1. Part-List Duration Sum & Multiset Permutation Conservation
// ============================================================================

ghost function SumPlanned(parts: seq<TalkPart>): int
  decreases |parts|
{
  if |parts| == 0 then 0
  else SumPlanned(parts[..|parts| - 1]) + (parts[|parts| - 1].plannedSeconds as int)
}

lemma SumPlannedConcat(a: seq<TalkPart>, b: seq<TalkPart>)
  ensures SumPlanned(a + b) == SumPlanned(a) + SumPlanned(b)
  decreases |b|
{
  if |b| == 0 {
    assert a + b == a;
  } else {
    var bPrefix := b[..|b| - 1];
    assert (a + b)[..|a + b| - 1] == a + bPrefix;
    SumPlannedConcat(a, bPrefix);
  }
}

lemma MultisetRemoveIndex(s: seq<TalkPart>, idx: int)
  requires 0 <= idx < |s|
  ensures multiset(s) == multiset(s[..idx] + s[idx + 1..]) + multiset{s[idx]}
{
  assert s == s[..idx] + [s[idx]] + s[idx + 1..];
}

lemma SumPlannedRemoveIndex(s: seq<TalkPart>, idx: int)
  requires 0 <= idx < |s|
  ensures SumPlanned(s) == SumPlanned(s[..idx] + s[idx + 1..]) + (s[idx].plannedSeconds as int)
{
  var left := s[..idx];
  var right := s[idx + 1..];
  var upTo := s[..idx + 1];
  assert upTo[..idx] == left;
  assert upTo[idx] == s[idx];
  assert SumPlanned(upTo) == SumPlanned(left) + (s[idx].plannedSeconds as int);
  assert upTo + right == s;
  SumPlannedConcat(upTo, right);
  SumPlannedConcat(left, right);
}

lemma PermutationConservesSumPlanned(a: seq<TalkPart>, b: seq<TalkPart>)
  requires Perm(a, b)
  ensures SumPlanned(a) == SumPlanned(b)
  decreases |a|
{
  if |a| == 0 {
    assert |multiset(b)| == |multiset(a)| == 0;
    assert |b| == 0;
  } else {
    var last := a[|a| - 1];
    var aPrefix := a[..|a| - 1];
    assert last in multiset(a);
    assert last in multiset(b);
    var idx :| 0 <= idx < |b| && b[idx] == last;
    var bWithout := b[..idx] + b[idx + 1..];
    MultisetRemoveIndex(b, idx);
    assert a == aPrefix + [last];
    assert multiset(a) == multiset(aPrefix) + multiset{last};
    assert multiset(aPrefix) == multiset(a) - multiset{last};
    assert multiset(bWithout) == multiset(b) - multiset{last};
    assert multiset(aPrefix) == multiset(bWithout);
    PermutationConservesSumPlanned(aPrefix, bWithout);
    SumPlannedRemoveIndex(b, idx);
  }
}

method MovePartConservesTotalDuration(
  plan: TalkPlan,
  sourceIndex: SwiftInt,
  destinationIndex: SwiftInt
)
  requires |plan.parts| <= 9223372036854775807
  requires TalkPlan_isValid(plan)
  requires forall i, j :: 0 <= i < j < |plan.parts| ==> plan.parts[i].id != plan.parts[j].id
{
  var res := TalkEditor_movePart(sourceIndex, destinationIndex, plan);
  match res {
    case Ok(next) =>
      PermutationConservesSumPlanned(next.parts, plan.parts);
      assert SumPlanned(next.parts) == SumPlanned(plan.parts);
    case Err(_) =>
  }
}

method AppendPartIncreasesTotalDuration(part: TalkPart, plan: TalkPlan)
  requires |plan.parts| <= 9223372036854775807
  requires TalkPlan_isValid(plan)
  requires forall i, j :: 0 <= i < j < |plan.parts| ==> plan.parts[i].id != plan.parts[j].id
{
  var res := TalkEditor_appendPart(part, plan);
  match res {
    case Ok(next) =>
      assert next.parts[..|next.parts| - 1] == plan.parts;
      assert SumPlanned(next.parts) == SumPlanned(plan.parts) + (part.plannedSeconds as int);
    case Err(_) =>
  }
}

method RemovePartReducesTotalDuration(index: SwiftInt, plan: TalkPlan)
  requires |plan.parts| <= 9223372036854775807
  requires TalkPlan_isValid(plan)
  requires forall i, j :: 0 <= i < j < |plan.parts| ==> plan.parts[i].id != plan.parts[j].id
{
  var res := TalkEditor_removePart(index, plan);
  match res {
    case Ok(next) =>
      assert next.parts == plan.parts[..index] + plan.parts[index + 1..];
      SumPlannedRemoveIndex(plan.parts, index);
      assert SumPlanned(next.parts) == SumPlanned(plan.parts) - (plan.parts[index].plannedSeconds as int);
    case Err(_) =>
  }
}

// ============================================================================
// 2. Pacing Status Monotonicity & Partition Laws
// ============================================================================

ghost function PartPaceStatusRank(status: PartPaceStatus): int
{
  match status {
    case onTrack => 0
    case wrapUp => 1
    case overtime => 2
  }
}

lemma PartPaceStatusMonotone(
  e1: SwiftInt,
  e2: SwiftInt,
  budget: SwiftInt,
  warnBefore: SwiftInt
)
  requires 0 <= e1 <= e2 <= 86400
  requires 1 <= budget <= 1443600
  requires 0 <= warnBefore <= 14400
  ensures PartPaceStatusRank(PacingEngine_partPaceStatus(e1, budget, warnBefore))
       <= PartPaceStatusRank(PacingEngine_partPaceStatus(e2, budget, warnBefore))
{
}

lemma CompletionVerdictTrichotomy(
  actual: SwiftInt,
  minExpected: SwiftInt,
  budget: SwiftInt
)
  requires 0 <= actual <= 86400
  requires 0 <= minExpected <= 14400
  requires 1 <= budget <= 1443600
  requires minExpected <= budget
  ensures (PacingEngine_completionVerdict(actual, minExpected, budget) == underTime()) <==> (actual < minExpected)
  ensures (PacingEngine_completionVerdict(actual, minExpected, budget) == onTarget()) <==> (minExpected <= actual <= budget)
  ensures (PacingEngine_completionVerdict(actual, minExpected, budget) == overTime()) <==> (actual > budget)
{
}

// ============================================================================
// 3. Adaptive Rollover Exact Talk-Budget Conservation
// ============================================================================

lemma RolloverAdjustmentsSumToNegativeDrift(completedDrift: SwiftInt, m: SwiftInt)
  requires 1 <= m <= 100
  requires -1440000 <= completedDrift <= 86400
  ensures PacingEngine_rolloverAdjustment(completedDrift, m, true)
        + (m - 1) * PacingEngine_rolloverAdjustment(completedDrift, m, false)
        == -(completedDrift as int)
{
  reveal PacingEngine_rolloverAdjustment();
  var delta: int := -(completedDrift as int);
  var q: int := JSTruncDiv(delta, m);
  var r: int := delta - q * m;
  assert PacingEngine_rolloverAdjustment(completedDrift, m, false) == q;
  assert PacingEngine_rolloverAdjustment(completedDrift, m, true) == q + r;
  assert (q + r) + (m - 1) * q == q * m + r == delta;
}

ghost function SumRolloverBudgets(
  parts: seq<TalkPart>,
  start: int,
  idx: int,
  completedDrift: SwiftInt
): int
  requires 0 <= start <= idx <= |parts|
  requires |parts| <= 100
  requires start < |parts|
  requires forall i :: 0 <= i < |parts| ==> 1 <= parts[i].plannedSeconds <= 14400
  requires -1440000 <= completedDrift <= 86400
  decreases |parts| - idx
{
  if idx == |parts| then 0
  else
    var m: SwiftInt := (|parts| - start) as SwiftInt;
    var isCurrent := idx == start;
    var budget := PacingEngine_effectivePartBudget(
      parts[idx].plannedSeconds,
      completedDrift,
      m,
      isCurrent,
      0,
      rollover()
    );
    (budget as int) + SumRolloverBudgets(parts, start, idx + 1, completedDrift)
}

ghost function SumPlannedFrom(parts: seq<TalkPart>, idx: int): int
  requires 0 <= idx <= |parts|
  decreases |parts| - idx
{
  if idx == |parts| then 0
  else (parts[idx].plannedSeconds as int) + SumPlannedFrom(parts, idx + 1)
}

lemma SumPlannedSplit(parts: seq<TalkPart>, k: int)
  requires 0 <= k <= |parts|
  ensures SumPlanned(parts) == SumPlanned(parts[..k]) + SumPlannedFrom(parts, k)
  decreases |parts| - k
{
  if k == |parts| {
    assert parts[..k] == parts;
  } else {
    SumPlannedSplit(parts, k + 1);
    assert parts[..k + 1][..k] == parts[..k];
    assert SumPlanned(parts[..k + 1]) == SumPlanned(parts[..k]) + (parts[k].plannedSeconds as int);
  }
}

lemma SumRolloverTailUnclamped(
  parts: seq<TalkPart>,
  start: int,
  idx: int,
  completedDrift: SwiftInt
)
  requires 0 <= start < idx <= |parts| <= 100
  requires forall i :: 0 <= i < |parts| ==> 1 <= parts[i].plannedSeconds <= 14400
  requires -1440000 <= completedDrift <= 86400
  requires var m: SwiftInt := (|parts| - start) as SwiftInt;
           var adj := PacingEngine_rolloverAdjustment(completedDrift, m, false);
           forall j :: idx <= j < |parts| ==> 1 <= (parts[j].plannedSeconds as int) + (adj as int) <= 1440000
  ensures var m: SwiftInt := (|parts| - start) as SwiftInt;
          var adj := PacingEngine_rolloverAdjustment(completedDrift, m, false);
          SumRolloverBudgets(parts, start, idx, completedDrift)
          == SumPlannedFrom(parts, idx) + (|parts| - idx) * (adj as int)
  decreases |parts| - idx
{
  reveal PacingEngine_effectivePartBudget();
  if idx < |parts| {
    SumRolloverTailUnclamped(parts, start, idx + 1, completedDrift);
  }
}

lemma UnclampedRolloverConservesTalkBudget(
  parts: seq<TalkPart>,
  k: int,
  completedActual: SwiftInt
)
  requires 1 <= |parts| <= 100
  requires 0 <= k < |parts|
  requires forall i :: 0 <= i < |parts| ==> 1 <= parts[i].plannedSeconds <= 14400
  requires 0 <= completedActual <= 86400
  requires var completedPlanned := SumPlanned(parts[..k]);
           0 <= completedPlanned <= 1440000
  requires var completedDrift := (completedActual as int) - SumPlanned(parts[..k]);
           -1440000 <= completedDrift <= 86400
  requires var completedDrift: SwiftInt := ((completedActual as int) - SumPlanned(parts[..k])) as SwiftInt;
           var m: SwiftInt := (|parts| - k) as SwiftInt;
           1 <= (parts[k].plannedSeconds as int) + (PacingEngine_rolloverAdjustment(completedDrift, m, true) as int) <= 1440000
           && (forall j :: k < j < |parts| ==> 1 <= (parts[j].plannedSeconds as int) + (PacingEngine_rolloverAdjustment(completedDrift, m, false) as int) <= 1440000)
  ensures var completedDrift: SwiftInt := ((completedActual as int) - SumPlanned(parts[..k])) as SwiftInt;
          (completedActual as int) + SumRolloverBudgets(parts, k, k, completedDrift) == SumPlanned(parts)
{
  reveal PacingEngine_effectivePartBudget();
  var completedPlanned := SumPlanned(parts[..k]);
  var completedDrift: SwiftInt := ((completedActual as int) - completedPlanned) as SwiftInt;
  var m: SwiftInt := (|parts| - k) as SwiftInt;
  SumRolloverTailUnclamped(parts, k, k + 1, completedDrift);
  RolloverAdjustmentsSumToNegativeDrift(completedDrift, m);
  SumPlannedSplit(parts, k);
}

// ============================================================================
// 4. Playback Session Multi-Step Theorems (Pause Invariance, Rewind, Alerts)
// ============================================================================

method PauseResumePreservesExactTime(
  s0: PlaybackSession,
  tPause: SwiftInt,
  tResume: SwiftInt
)
  requires PlaybackSession_isValid(s0)
  requires s0.phase == running()
  requires 0 <= tPause <= tResume
{
  var sPaused, _ := PlaybackSession_pause(s0, tPause);
  assert sPaused.phase == paused();
  var sResumed := PlaybackSession_resume(sPaused, tResume);
  assert PlaybackSession_isValid(sResumed);
  assert sResumed.phase == running();
  assert sResumed.totalElapsedSeconds == sPaused.totalElapsedSeconds;
  assert sResumed.currentPartElapsedSeconds == sPaused.currentPartElapsedSeconds;
  assert sResumed.completedActualSeconds + sResumed.currentPartElapsedSeconds == sResumed.totalElapsedSeconds;
}

method RewindAfterAdvanceConservesTotalTime(
  s0: PlaybackSession,
  tAdvance: SwiftInt,
  tRewind: SwiftInt
)
  requires PlaybackSession_isValid(s0)
  requires s0.phase == running() || s0.phase == paused()
  requires s0.activePartIndex + 1 < |s0.plan.parts|
  requires 0 <= tAdvance <= tRewind
{
  var sAdv, _ := PlaybackSession_advancePart(s0, tAdvance);
  assert PlaybackSession_isValid(sAdv);
  assert sAdv.activePartIndex == s0.activePartIndex + 1;
  assert sAdv.phase == running() || sAdv.phase == paused();
  var sRew := PlaybackSession_rewindPart(sAdv, tRewind);
  assert PlaybackSession_isValid(sRew);
  assert sRew.activePartIndex == s0.activePartIndex;
  assert sRew.totalElapsedSeconds >= sAdv.totalElapsedSeconds;
  assert sRew.completedActualSeconds + sRew.currentPartElapsedSeconds == sRew.totalElapsedSeconds;
}

method AlertLatchesPreventDuplicatePartAlerts(
  s0: PlaybackSession,
  t1: SwiftInt,
  t2: SwiftInt
)
  requires PlaybackSession_isValid(s0)
  requires s0.phase == running()
  requires 0 <= t1 <= t2
{
  var s1, _ := PlaybackSession_tick(s0, t1);
  if s1.firedPartOvertime {
    var s2, alerts2 := PlaybackSession_tick(s1, t2);
    assert s2.firedPartOvertime;
    assert forall i :: 0 <= i < |alerts2| ==> !PlaybackSession_isPartOvertimeAlert(alerts2[i]);
  }
  if s1.firedPartWrapUp {
    var s3, alerts3 := PlaybackSession_tick(s1, t2);
    assert s3.firedPartWrapUp;
    assert forall i :: 0 <= i < |alerts3| ==> !PlaybackSession_isPartWrapUpAlert(alerts3[i]);
  }
}

// ============================================================================
// 5. Projected Finish Time Monotonicity & Lower Bound
// ============================================================================

lemma ProjectedTotalMonotone(
  totalPlanned: SwiftInt,
  completedPlanned: SwiftInt,
  completedActual: SwiftInt,
  e1: SwiftInt,
  e2: SwiftInt,
  currentPlanned: SwiftInt
)
  requires 1 <= totalPlanned <= 1440000
  requires 0 <= completedPlanned <= totalPlanned
  requires 0 <= completedActual <= 86400
  requires 0 <= e1 <= e2 <= 86400
  requires 1 <= currentPlanned <= 14400
  requires completedPlanned + currentPlanned <= totalPlanned
  ensures PacingEngine_projectedTotalSeconds(totalPlanned, completedPlanned, completedActual, e1, currentPlanned)
       <= PacingEngine_projectedTotalSeconds(totalPlanned, completedPlanned, completedActual, e2, currentPlanned)
  ensures PacingEngine_projectedTotalSeconds(totalPlanned, completedPlanned, completedActual, e2, currentPlanned)
       >= completedActual + e2
{
}

// ============================================================================
// 6. Generic EditHistory<T>: Exact Undo / Redo Inverse Laws
// ============================================================================

method RecordThenUndoRestoresPreviousState<T(==)>(initial: T, next: T, maxDepth: SwiftInt)
  requires initial != next
{
  var h0 := EditHistory_make(initial, maxDepth);
  var h1 := EditHistory_record(h0, next);
  assert h1.current == next;
  assert EditHistory_canUndo(h1);
  assert !EditHistory_canRedo(h1);
  var h2, didUndo := EditHistory_undo(h1);
  assert didUndo;
  assert h2.current == initial;
  assert EditHistory_canRedo(h2);
}

method UndoThenRedoIsExactInverse<T(==)>(h0: EditHistory<T>)
  requires EditHistory_isValid(h0)
  requires EditHistory_canUndo(h0)
  requires |h0.future| < h0.maxDepth
{
  var h1, didUndo := EditHistory_undo(h0);
  assert didUndo;
  assert EditHistory_canRedo(h1);
  assert |h1.past| < h1.maxDepth;
  var h2, didRedo := EditHistory_redo(h1);
  assert didRedo;
  assert h2.current == h0.current;
  assert h2.past == h0.past;
  assert h2.future == h0.future;
  assert h2 == h0;
}

method RedoThenUndoIsExactInverse<T(==)>(h0: EditHistory<T>)
  requires EditHistory_isValid(h0)
  requires EditHistory_canRedo(h0)
  requires |h0.past| < h0.maxDepth
{
  var h1, didRedo := EditHistory_redo(h0);
  assert didRedo;
  assert EditHistory_canUndo(h1);
  assert |h1.future| < h1.maxDepth;
  var h2, didUndo := EditHistory_undo(h1);
  assert didUndo;
  assert h2.current == h0.current;
  assert h2.past == h0.past;
  assert h2.future == h0.future;
  assert h2 == h0;
}

