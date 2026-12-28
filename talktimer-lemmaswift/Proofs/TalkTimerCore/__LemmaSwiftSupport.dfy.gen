function JSTruncDiv(a: int, b: int): int
  requires b != 0
{
  var q := (if a < 0 then -a else a) / (if b < 0 then -b else b);
  if (a < 0) != (b < 0) then -q else q
}

function JSRem(a: int, b: int): int
  requires b != 0
{
  var r := (if a < 0 then -a else a) % (if b < 0 then -b else b);
  if a < 0 then -r else r
}

function DropFirst<T>(s: seq<T>, n: int): seq<T>
  requires n >= 0
{
  if n >= |s| then [] else s[n..]
}

function PrefixSeq<T>(s: seq<T>, n: int): seq<T>
  requires n >= 0
{
  if n >= |s| then s else s[..n]
}

function SuffixSeq<T>(s: seq<T>, n: int): seq<T>
  requires n >= 0
{
  if n >= |s| then s else s[|s| - n..]
}

predicate Perm<T(==)>(a: seq<T>, b: seq<T>)
{
  multiset(a) == multiset(b)
}

function SeqFilter<T>(s: seq<T>, p: T -> bool): seq<T>
  ensures |SeqFilter(s, p)| <= |s|
  ensures forall x {:nowarn} :: x in SeqFilter(s, p) ==> x in s && p(x)
  ensures forall x {:nowarn} :: x in s && p(x) ==> x in SeqFilter(s, p)
  decreases |s|
{
  if |s| == 0 then []
  else if p(s[0]) then [s[0]] + SeqFilter(s[1..], p)
  else SeqFilter(s[1..], p)
}

function SeqFirst<T>(s: seq<T>, p: T -> bool): Option<T>
  ensures SeqFirst(s, p).Some? ==> SeqFirst(s, p).value in s && p(SeqFirst(s, p).value)
  ensures SeqFirst(s, p).None? ==> forall i {:nowarn} :: 0 <= i < |s| ==> !p(s[i])
  decreases |s|
{
  if |s| == 0 then None
  else if p(s[0]) then Some(s[0])
  else SeqFirst(s[1..], p)
}

function SeqFirstIndexFrom<T>(s: seq<T>, p: T -> bool, start: int): Option<int>
  requires 0 <= start <= |s|
  ensures SeqFirstIndexFrom(s, p, start).Some? ==>
    start <= SeqFirstIndexFrom(s, p, start).value < |s|
    && p(s[SeqFirstIndexFrom(s, p, start).value])
    && (forall j {:nowarn} :: start <= j < SeqFirstIndexFrom(s, p, start).value ==> !p(s[j]))
  ensures SeqFirstIndexFrom(s, p, start).None? ==>
    forall i {:nowarn} :: start <= i < |s| ==> !p(s[i])
  decreases |s| - start
{
  if start == |s| then None
  else if p(s[start]) then Some(start)
  else SeqFirstIndexFrom(s, p, start + 1)
}

function SeqFirstIndex<T>(s: seq<T>, p: T -> bool): Option<int>
  ensures SeqFirstIndex(s, p).Some? ==>
    0 <= SeqFirstIndex(s, p).value < |s|
    && p(s[SeqFirstIndex(s, p).value])
    && (forall j {:nowarn} :: 0 <= j < SeqFirstIndex(s, p).value ==> !p(s[j]))
  ensures SeqFirstIndex(s, p).None? ==>
    forall i {:nowarn} :: 0 <= i < |s| ==> !p(s[i])
{
  SeqFirstIndexFrom(s, p, 0)
}
datatype Option<+T> = None | Some(value: T)
datatype SwiftResult<+T, +E> = Ok(value: T) | Err(error: E)

function MapAddUnique<K, V>(values: map<K, V>, key: K, value: V): map<K, V>
  requires key !in values
{ values[key := value] }

// Text profile: opaque-canonical-unicode-1.
// No caller premise: every valid Swift String is modeled by its canonical NFC scalar sequence.
// Admits ==, !=, .isEmpty, Set<String>, Dictionary<String, V>, and [String].contains;
// character/length operations (.count, +, .hasPrefix, .hasSuffix) are rejected fail-closed.
datatype SwiftText = OpaqueText(canonical: string)

predicate TextSequenceContains(values: seq<SwiftText>, target: SwiftText)
{
  target in values
}
type SwiftUInt8 = value: int | 0 <= value <= 255 witness 0
type SwiftUUID(==, !new)
function AsUInt8(value: int): SwiftUInt8 requires 0 <= value <= 255 { value }

datatype CompletedPartRecord = MakeCompletedPartRecord(id: SwiftUUID, title: SwiftText, plannedSeconds: SwiftInt, effectiveTargetSeconds: SwiftInt, actualSeconds: SwiftInt, verdict: PartCompletionVerdict)

datatype EditHistory<State(==)> = MakeEditHistory(past: SwiftArray<State>, current: State, future: SwiftArray<State>, maxDepth: SwiftInt)

datatype PacingMode = fixed | rollover

datatype PartAccent = indigo | teal | amber | coral | mint | plum

datatype PartCompletionVerdict = underTime | onTarget | overTime

datatype PartPaceStatus = onTrack | wrapUp | overtime

datatype PlaybackAlert = partWrapUp(partId: SwiftUUID, remainingSeconds: SwiftInt) | partOvertime(partId: SwiftUUID, overtimeSeconds: SwiftInt) | partUnderTime(partId: SwiftUUID, shortBySeconds: SwiftInt) | talkWrapUp(remainingSeconds: SwiftInt) | talkOvertime(overtimeSeconds: SwiftInt)

datatype PlaybackPhase = idle | running | paused | finished

datatype PlaybackSession = MakePlaybackSession(plan: TalkPlan, totalPlannedSeconds: SwiftInt, talkWarnBeforeSeconds: SwiftInt, phase: PlaybackPhase, activePartIndex: SwiftInt, completedParts: SwiftArray<CompletedPartRecord>, completedPlannedSeconds: SwiftInt, completedActualSeconds: SwiftInt, currentPartElapsedSeconds: SwiftInt, currentPartBonusSeconds: SwiftInt, totalElapsedSeconds: SwiftInt, lastClockSeconds: SwiftInt, firedPartWrapUp: bool, firedPartOvertime: bool, firedTalkWrapUp: bool, firedTalkOvertime: bool)

datatype SchedulePaceStatus = ahead(seconds: SwiftInt) | onSchedule | behind(seconds: SwiftInt)

datatype TalkPart = MakeTalkPart(id: SwiftUUID, title: SwiftText, notes: SwiftText, plannedSeconds: SwiftInt, minExpectedSeconds: SwiftInt, warnBeforeSeconds: SwiftInt, accent: PartAccent)

datatype TalkPlan = MakeTalkPlan(id: SwiftUUID, title: SwiftText, parts: SwiftArray<TalkPart>, targetSlotSeconds: Option<SwiftInt>, pacingMode: PacingMode, scheduleToleranceSeconds: SwiftInt)

datatype TalkTimerError = invalidDuration | invalidThresholds | emptyPartList | tooManyParts | duplicatePartId | indexOutOfBounds | invalidTargetSlot | invalidTolerance | invalidActualsCount

type SwiftInt = value: int | -9223372036854775808 <= value <= 9223372036854775807 witness 0
type SwiftArray<T> = value: seq<T> | |value| <= 9223372036854775807 witness []
type SwiftSet<T> = value: set<T> | |value| <= 9223372036854775807 witness {}
type SwiftMap<K, V> = value: map<K, V> | |value| <= 9223372036854775807 witness map[]
lemma MapKeysUnionBound<K, V>(m: map<K, V>, a: map<K, V>, b: map<K, V>)
  requires m.Keys == a.Keys + b.Keys
  ensures |m| <= |a| + |b|
{
  assert |m| == |m.Keys|;
  assert |a.Keys + b.Keys| <= |a.Keys| + |b.Keys|;
  assert |a| == |a.Keys| && |b| == |b.Keys|;
}
ghost predicate InInt64(value: int) { -9223372036854775808 <= value <= 9223372036854775807 }
function AsInt64(value: int): SwiftInt requires InInt64(value) { value }
