// Standalone behavioral proofs for SayingsCore, included via `proofFiles` in lemmaswift.toml
// and verified automatically by `lemmaswift check`.

lemma FilterPreservesMembership<T>(s: seq<T>, p: T -> bool, x: T)
  requires x in s && p(x)
  ensures x in SeqFilter(s, p)
  decreases |s|
{
  if |s| == 0 {
  } else if s[0] == x {
  } else {
    FilterPreservesMembership(s[1..], p, x);
  }
}

lemma AllIdsDistinctAppend(s: seq<int>, x: int)
  requires allIdsDistinct(s)
  requires x !in s
  ensures allIdsDistinct(s + [x])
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
    AllIdsDistinctAppend(s[1..], x);
  }
}

lemma AllIdsDistinctFilter(s: seq<int>, p: int -> bool)
  requires allIdsDistinct(s)
  ensures allIdsDistinct(SeqFilter(s, p))
  decreases |s|
{
  if |s| == 0 {
  } else {
    assert DropFirst(s, 1) == s[1..];
    AllIdsDistinctFilter(s[1..], p);
    if p(s[0]) {
      var tail := SeqFilter(s[1..], p);
      assert SeqFilter(s, p) == [s[0]] + tail;
      assert DropFirst(SeqFilter(s, p), 1) == tail;
      assert s[0] !in tail;
    }
  }
}

lemma AllIdsDistinctIndexing(s: seq<int>, i: int, j: int)
  requires allIdsDistinct(s)
  requires 0 <= i < j < |s|
  ensures s[i] != s[j]
  decreases |s|
{
  assert DropFirst(s, 1) == s[1..];
  if i == 0 {
    assert s[j] in s[1..];
  } else {
    AllIdsDistinctIndexing(s[1..], i - 1, j - 1);
  }
}

lemma AllIdsDistinctRemoveAt(s: seq<int>, k: int)
  requires allIdsDistinct(s)
  requires 0 <= k < |s|
  ensures allIdsDistinct(PrefixSeq(s, k) + DropFirst(s, k + 1))
  ensures s[k] !in (PrefixSeq(s, k) + DropFirst(s, k + 1))
  ensures forall x :: x in (PrefixSeq(s, k) + DropFirst(s, k + 1)) ==> x in s
  ensures |PrefixSeq(s, k) + DropFirst(s, k + 1)| == |s| - 1
  decreases |s|
{
  var rest := PrefixSeq(s, k) + DropFirst(s, k + 1);
  assert PrefixSeq(s, k) == s[..k];
  assert DropFirst(s, k + 1) == s[k + 1..];
  assert rest == s[..k] + s[k + 1..];
  if k == 0 {
    assert rest == s[1..];
    assert DropFirst(s, 1) == s[1..];
  } else {
    assert DropFirst(s, 1) == s[1..];
    AllIdsDistinctRemoveAt(s[1..], k - 1);
    var sub := PrefixSeq(s[1..], k - 1) + DropFirst(s[1..], k);
    assert rest == [s[0]] + sub;
    assert rest[0] == s[0];
    assert DropFirst(rest, 1) == sub;
    assert s[0] !in sub;
    assert s[k] != s[0] by { AllIdsDistinctIndexing(s, 0, k); }
  }
}

lemma {:isolate_assertions} DrawNextSayingProperties(
  deck: seq<int>,
  order: seq<int>,
  sayings: map<int, Saying>,
  activeTags: set<SwiftText>,
  lastShownId: Option<int>,
  seed: int
)
  requires allIdsDistinct(deck)
  requires allIdsDistinct(order)
  requires forall i :: 0 <= i < |deck| ==> deck[i] in order && deck[i] in sayings
  requires forall i :: 0 <= i < |order| ==> order[i] in sayings
  ensures var r := drawNextSaying(deck, order, sayings, activeTags, lastShownId, seed);
    allIdsDistinct(r.1)
    && (forall i :: 0 <= i < |r.1| ==> r.1[i] in order && r.1[i] in sayings)
    && (r.0.Some? ==>
         r.0.value in order
         && r.0.value in sayings
         && Saying_isEligible(sayings[r.0.value], activeTags)
         && r.0.value !in r.1)
{
  var p := (x1: int) => (var tmp2 := (if x1 in sayings then Some(sayings[x1]) else None); if tmp2.Some? then Saying_isEligible(tmp2.value, activeTags) else false);
  var pruned := pruneDeck(deck, sayings, activeTags);
  assert pruned == SeqFilter(deck, p);
  AllIdsDistinctFilter(deck, p);
  var eligible := eligibleSayingIds(order, sayings, activeTags);
  assert eligible == SeqFilter(order, p);
  AllIdsDistinctFilter(order, p);
  var activeDeck := if |pruned| == 0 then eligible else pruned;
  assert allIdsDistinct(activeDeck);
  forall i | 0 <= i < |activeDeck|
    ensures activeDeck[i] in order && activeDeck[i] in sayings && Saying_isEligible(sayings[activeDeck[i]], activeTags)
  {
    assert activeDeck[i] in activeDeck;
    if |pruned| == 0 {
      assert activeDeck[i] in order;
    } else {
      assert activeDeck[i] in deck;
    }
  }
  if |activeDeck| > 0 {
    var nextSeed := nextPrngSeed(seed);
    nextPrngSeed_ensures(seed);
    var rawIdx := JSRem(nextSeed, |activeDeck|);
    assert 0 <= rawIdx < |activeDeck|;
    if lastShownId.Some? && |activeDeck| > 1 && activeDeck[rawIdx] == lastShownId.value {
      RemStepDistinct(rawIdx, |activeDeck|);
    }
    var chosenIdx :=
      if lastShownId.Some? && |activeDeck| > 1 && activeDeck[rawIdx] == lastShownId.value
      then JSRem(rawIdx + 1, |activeDeck|)
      else rawIdx;
    assert 0 <= chosenIdx < |activeDeck|;
    AllIdsDistinctRemoveAt(activeDeck, chosenIdx);
  }
}

// -----------------------------------------------------------------------------
// High-Level Behavioral Theorems for Sayings
// -----------------------------------------------------------------------------

// Theorem 1: Quiet Hours Guarantee — no scheduled reminder ever fires during quiet hours.
lemma ScheduledReminderNeverInQuietHours(state: AppState, nowMinute: int)
  requires AppState_isValid(state)
  ensures var res := AppState_scheduleOne(state, nowMinute);
    res.1.Some? ==> !QuietWindow_contains(state.policy.quietWindow, minuteOfDay(res.1.value.fireAtMinute))
{
  var draw := drawNextSaying(state.deck, state.order, state.sayings, state.policy.activeTags, state.lastShownId, state.rngSeed);
  if draw.0.Some? {
    var effectiveLast :=
      if state.lastScheduledAt.Some? then Some(if state.lastScheduledAt.value > nowMinute then state.lastScheduledAt.value else nowMinute)
      else if nowMinute > 0 then Some(nowMinute)
      else None;
    computeWindowFireMinute_ensures(state.anchorMinute, state.windowIndex, state.policy, effectiveLast, draw.2);
  }
}

// Theorem 2: Anti-Clumping Minimum Gap — consecutive reminders are always separated by
// at least `policy.minGapMinutes` (even across stratified window boundaries).
lemma ScheduledReminderRespectsMinGap(state: AppState, nowMinute: int)
  requires AppState_isValid(state)
  requires state.lastScheduledAt.Some?
  ensures var res := AppState_scheduleOne(state, nowMinute);
    res.1.Some? ==>
      res.1.value.fireAtMinute >= state.lastScheduledAt.value + state.policy.minGapMinutes
      && res.1.value.fireAtMinute >= nowMinute + state.policy.minGapMinutes
{
  var draw := drawNextSaying(state.deck, state.order, state.sayings, state.policy.activeTags, state.lastShownId, state.rngSeed);
  if draw.0.Some? {
    var effectiveLast := Some(if state.lastScheduledAt.value > nowMinute then state.lastScheduledAt.value else nowMinute);
    computeWindowFireMinute_ensures(state.anchorMinute, state.windowIndex, state.policy, effectiveLast, draw.2);
  }
}

// Theorem 3: Stratified Interval Anchor — window k never fires before anchor + k * interval.
lemma ScheduledReminderRespectsIntervalAnchor(state: AppState, nowMinute: int)
  requires AppState_isValid(state)
  ensures var res := AppState_scheduleOne(state, nowMinute);
    res.1.Some? ==>
      res.1.value.fireAtMinute >= state.anchorMinute + state.windowIndex * state.policy.intervalMinutes
{
  var draw := drawNextSaying(state.deck, state.order, state.sayings, state.policy.activeTags, state.lastShownId, state.rngSeed);
  if draw.0.Some? {
    var effectiveLast :=
      if state.lastScheduledAt.Some? then Some(if state.lastScheduledAt.value > nowMinute then state.lastScheduledAt.value else nowMinute)
      else if nowMinute > 0 then Some(nowMinute)
      else None;
    computeWindowFireMinute_ensures(state.anchorMinute, state.windowIndex, state.policy, effectiveLast, draw.2);
  }
}

lemma RemStepDistinct(a: int, n: int)
  requires 0 <= a < n && n >= 2
  ensures 0 <= JSRem(a + 1, n) < n
  ensures JSRem(a + 1, n) != a
{
  if a + 1 < n {
    assert (a + 1) / n == 0;
  } else {
    assert a + 1 == n;
    assert (a + 1) / n == 1;
  }
}

// Theorem 4: Shuffle-Bag No-Immediate-Repeat — whenever >= 2 distinct eligible sayings
// are available in the active deck, drawNextSaying never repeats lastShownId back-to-back.
lemma DrawAvoidsImmediateRepeat(
  deck: seq<int>,
  order: seq<int>,
  sayings: map<int, Saying>,
  activeTags: set<SwiftText>,
  lastShownId: int,
  seed: int
)
  requires allIdsDistinct(deck)
  requires allIdsDistinct(order)
  requires var pruned := pruneDeck(deck, sayings, activeTags);
    var activeDeck := if |pruned| == 0 then eligibleSayingIds(order, sayings, activeTags) else pruned;
    |activeDeck| >= 2
  ensures var r := drawNextSaying(deck, order, sayings, activeTags, Some(lastShownId), seed);
    r.0.Some? && r.0.value != lastShownId
{
  var p := (x1: int) => (var tmp2 := (if x1 in sayings then Some(sayings[x1]) else None); if tmp2.Some? then Saying_isEligible(tmp2.value, activeTags) else false);
  var pruned := pruneDeck(deck, sayings, activeTags);
  assert pruned == SeqFilter(deck, p);
  AllIdsDistinctFilter(deck, p);
  var eligible := eligibleSayingIds(order, sayings, activeTags);
  assert eligible == SeqFilter(order, p);
  AllIdsDistinctFilter(order, p);
  var activeDeck := if |pruned| == 0 then eligible else pruned;
  var nextSeed := nextPrngSeed(seed);
  nextPrngSeed_ensures(seed);
  var n := |activeDeck|;
  var rawIdx := JSRem(nextSeed, n);
  assert 0 <= rawIdx < n;
  if activeDeck[rawIdx] == lastShownId {
    RemStepDistinct(rawIdx, n);
    var chosenIdx := JSRem(rawIdx + 1, n);
    if rawIdx < chosenIdx {
      AllIdsDistinctIndexing(activeDeck, rawIdx, chosenIdx);
    } else {
      AllIdsDistinctIndexing(activeDeck, chosenIdx, rawIdx);
    }
  }
}

// Theorem 5: Cycle Fairness — drawing from a non-empty pruned deck strictly shrinks the deck
// by 1 and excludes the chosen saying until the rest of the cycle finishes.
lemma DrawShrinksDeckAndExcludesChosen(
  deck: seq<int>,
  order: seq<int>,
  sayings: map<int, Saying>,
  activeTags: set<SwiftText>,
  lastShownId: Option<int>,
  seed: int
)
  requires allIdsDistinct(deck)
  requires allIdsDistinct(order)
  requires forall i :: 0 <= i < |deck| ==> deck[i] in order && deck[i] in sayings
  requires forall i :: 0 <= i < |order| ==> order[i] in sayings
  requires |pruneDeck(deck, sayings, activeTags)| > 0
  ensures var r := drawNextSaying(deck, order, sayings, activeTags, lastShownId, seed);
    r.0.Some? && |r.1| == |pruneDeck(deck, sayings, activeTags)| - 1 && r.0.value !in r.1
{
  var p := (x1: int) => (var tmp2 := (if x1 in sayings then Some(sayings[x1]) else None); if tmp2.Some? then Saying_isEligible(tmp2.value, activeTags) else false);
  var pruned := pruneDeck(deck, sayings, activeTags);
  assert pruned == SeqFilter(deck, p);
  AllIdsDistinctFilter(deck, p);
  var nextSeed := nextPrngSeed(seed);
  nextPrngSeed_ensures(seed);
  var rawIdx := JSRem(nextSeed, |pruned|);
  var chosenIdx :=
    if lastShownId.Some? && |pruned| > 1 && pruned[rawIdx] == lastShownId.value
    then JSRem(rawIdx + 1, |pruned|)
    else rawIdx;
  AllIdsDistinctRemoveAt(pruned, chosenIdx);
}

// Theorem 6: Deletion Completeness — deleting a saying purges it from sayings, order,
// deck, upcoming reminders, and lastShownId.
lemma DeleteRemovesSayingEverywhere(state: AppState, id: int)
  requires AppState_isValid(state)
  requires id in state.sayings
  ensures var after := AppState_reduce(state, deleteSaying(id)).0;
    id !in after.sayings
    && id !in after.order
    && id !in after.deck
    && (forall i :: 0 <= i < |after.upcoming| ==> after.upcoming[i].sayingId != id)
    && after.lastShownId != Some(id)
{
  var after := AppState_reduce(state, deleteSaying(id)).0;
  forall i | 0 <= i < |after.upcoming|
    ensures after.upcoming[i].sayingId != id
  {
    assert after.upcoming[i] in after.upcoming;
  }
}
