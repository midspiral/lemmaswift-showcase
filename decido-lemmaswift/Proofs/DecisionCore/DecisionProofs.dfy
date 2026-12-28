// Standalone authored flagship theorems for DecisionCore (0 dafny audit findings).
// Every theorem proves an algebraic, symmetry, dominance, conservation, or state-machine
// law directly over the LemmaSwift-translated Swift 6 declarations with zero axioms.

// ============================================================================
// 1. Exact Option-Swap Symmetry Theorem
// ============================================================================

lemma CompareTalliesSwapSymmetry(a: OptionTally, b: OptionTally)
  requires OptionTally_isValidTally(a)
  requires OptionTally_isValidTally(b)
  ensures var ab := ScoringEngine_compareTallies(a, b);
          var ba := ScoringEngine_compareTallies(b, a);
          ba.winner == VerdictWinner_swapped(ab.winner)
            && ba.reason == ab.reason
            && ba.scoreMargin == ab.scoreMargin
            && ba.bothHaveDealBreakers == ab.bothHaveDealBreakers
            && (ab.balancePercentA as int) + (ba.balancePercentA as int) == 100
{
  ScoringEngine_compareTallies_ensures(a, b);
  ScoringEngine_compareTallies_ensures(b, a);
}

// ============================================================================
// 2. Lexicographic Dominance Theorems (Deal Breakers & Must-Haves)
// ============================================================================

lemma DealBreakerVetoDominance(a: OptionTally, b: OptionTally)
  requires OptionTally_isValidTally(a)
  requires OptionTally_isValidTally(b)
  requires (a.dealBreakerCount as int) < (b.dealBreakerCount as int)
  ensures var cmp := ScoringEngine_compareTallies(a, b);
          cmp.winner == optionA0()
            && cmp.reason == dealBreakerVeto()
            && (cmp.balancePercentA as int) == 95
{
  ScoringEngine_compareTallies_ensures(a, b);
}

lemma MustHaveAdvantageDominance(a: OptionTally, b: OptionTally)
  requires OptionTally_isValidTally(a)
  requires OptionTally_isValidTally(b)
  requires (a.dealBreakerCount as int) == (b.dealBreakerCount as int)
  requires (a.mustCount as int) > (b.mustCount as int)
  ensures var cmp := ScoringEngine_compareTallies(a, b);
          cmp.winner == optionA0()
            && cmp.reason == mustHaveAdvantage()
            && (cmp.balancePercentA as int) >= 65
            && (cmp.balancePercentA as int) <= 90
{
  ScoringEngine_compareTallies_ensures(a, b);
}

// ============================================================================
// 3. Canonical Polarity Toggle Involution & Option Swap Involution
// ============================================================================

lemma ToggleKindInvolution(f: DecisionFactor)
  requires DecisionFactor_isCanonical(f)
  ensures DecisionFactor_toggledKind(DecisionFactor_toggledKind(f)) == f
{
}

lemma SwapOptionsInvolution(d: Decision)
  requires Decision_isValid(d)
  ensures DecisionEditor_swapOptions(DecisionEditor_swapOptions(d)) == d
{
}

// ============================================================================
// 4. Permutation Conservation Under Factor Reordering (Drag & Drop)
// ============================================================================

ghost function SignedScoreSum(factors: seq<DecisionFactor>): int
  decreases |factors|
{
  if |factors| == 0 then 0
  else SignedScoreSum(factors[..|factors| - 1]) + (DecisionFactor_signedWeight(factors[|factors| - 1]) as int)
}

ghost function DealBreakerSum(factors: seq<DecisionFactor>): int
  decreases |factors|
{
  if |factors| == 0 then 0
  else DealBreakerSum(factors[..|factors| - 1]) + (if DecisionFactor_isDealBreakerVeto(factors[|factors| - 1]) then 1 else 0)
}

ghost function MustHaveSum(factors: seq<DecisionFactor>): int
  decreases |factors|
{
  if |factors| == 0 then 0
  else MustHaveSum(factors[..|factors| - 1]) + (if DecisionFactor_isMustHave(factors[|factors| - 1]) then 1 else 0)
}

lemma SumsConcat(a: seq<DecisionFactor>, b: seq<DecisionFactor>)
  ensures SignedScoreSum(a + b) == SignedScoreSum(a) + SignedScoreSum(b)
  ensures DealBreakerSum(a + b) == DealBreakerSum(a) + DealBreakerSum(b)
  ensures MustHaveSum(a + b) == MustHaveSum(a) + MustHaveSum(b)
  decreases |b|
{
  if |b| == 0 {
    assert a + b == a;
  } else {
    var bPrefix := b[..|b| - 1];
    assert (a + b)[..|a + b| - 1] == a + bPrefix;
    SumsConcat(a, bPrefix);
  }
}

lemma MultisetRemoveFactor(s: seq<DecisionFactor>, idx: int)
  requires 0 <= idx < |s|
  ensures multiset(s) == multiset(s[..idx] + s[idx + 1..]) + multiset{s[idx]}
{
  assert s == s[..idx] + [s[idx]] + s[idx + 1..];
}

lemma SumsRemoveFactor(s: seq<DecisionFactor>, idx: int)
  requires 0 <= idx < |s|
  ensures SignedScoreSum(s) == SignedScoreSum(s[..idx] + s[idx + 1..]) + (DecisionFactor_signedWeight(s[idx]) as int)
  ensures DealBreakerSum(s) == DealBreakerSum(s[..idx] + s[idx + 1..]) + (if DecisionFactor_isDealBreakerVeto(s[idx]) then 1 else 0)
  ensures MustHaveSum(s) == MustHaveSum(s[..idx] + s[idx + 1..]) + (if DecisionFactor_isMustHave(s[idx]) then 1 else 0)
{
  var left := s[..idx];
  var right := s[idx + 1..];
  assert s == left + [s[idx]] + right;
  SumsConcat(left, [s[idx]]);
  SumsConcat(left + [s[idx]], right);
  SumsConcat(left, right);
}

lemma PermutationConservesAllScores(a: seq<DecisionFactor>, b: seq<DecisionFactor>)
  requires Perm(a, b)
  ensures SignedScoreSum(a) == SignedScoreSum(b)
  ensures DealBreakerSum(a) == DealBreakerSum(b)
  ensures MustHaveSum(a) == MustHaveSum(b)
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
    MultisetRemoveFactor(b, idx);
    assert a == aPrefix + [last];
    assert multiset(a) == multiset(aPrefix) + multiset{last};
    assert multiset(aPrefix) == multiset(a) - multiset{last};
    assert multiset(bWithout) == multiset(b) - multiset{last};
    assert multiset(aPrefix) == multiset(bWithout);
    PermutationConservesAllScores(aPrefix, bWithout);
    SumsRemoveFactor(b, idx);
  }
}

method MoveFactorConservesAllMetrics(
  decision: Decision,
  sourceIndex: SwiftInt,
  destinationIndex: SwiftInt,
  side: OptionSide
)
  requires Decision_isValid(decision)
  requires |Decision_option(decision, side).factors| <= 9223372036854775807
  requires forall i, j :: 0 <= i < j < |Decision_option(decision, side).factors| ==> Decision_option(decision, side).factors[i].id != Decision_option(decision, side).factors[j].id
{
  var res := DecisionEditor_moveFactor(sourceIndex, destinationIndex, side, decision);
  match res {
    case Ok(next) =>
      var before := Decision_option(decision, side).factors;
      var after := Decision_option(next, side).factors;
      PermutationConservesAllScores(after, before);
      assert SignedScoreSum(after) == SignedScoreSum(before);
      assert DealBreakerSum(after) == DealBreakerSum(before);
      assert MustHaveSum(after) == MustHaveSum(before);
    case Err(_) =>
  }
}

// ============================================================================
// 5. Undo / Redo Exact Inverse Law
// ============================================================================

method RecordUndoRedoRoundTrip<T(==)>(
  initial: DecisionHistory<T>,
  nextState: T
)
  requires DecisionHistory_isValid(initial)
  requires |initial.past| < (initial.maxDepth as int)
  requires nextState != initial.current
{
  var afterRecord := DecisionHistory_record(initial, nextState);
  var afterUndo, undone := DecisionHistory_undo(afterRecord);
  assert undone;
  assert afterUndo.current == initial.current;
  assert afterUndo.past == initial.past;
  var afterRedo, redone := DecisionHistory_redo(afterUndo);
  assert redone;
  assert afterRedo.current == nextState;
  assert afterRedo.past == afterRecord.past;
  assert afterRedo.future == [];
}
