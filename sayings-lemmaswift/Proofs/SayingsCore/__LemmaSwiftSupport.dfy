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
function AsUInt8(value: int): SwiftUInt8 requires 0 <= value <= 255 { value }
function AddUInt8(a: int, b: int): SwiftUInt8
  requires 0 <= a <= 255 && 0 <= b <= 255
  requires 0 <= a + b <= 255
{ a + b }
function SubtractUInt8(a: int, b: int): SwiftUInt8
  requires 0 <= a <= 255 && 0 <= b <= 255
  requires 0 <= a - b <= 255
{ a - b }
function MultiplyUInt8(a: int, b: int): SwiftUInt8
  requires 0 <= a <= 255 && 0 <= b <= 255
  requires 0 <= a * b <= 255
{ a * b }
function DivideUInt8(a: int, b: int): SwiftUInt8
  requires 0 <= a <= 255 && 0 <= b <= 255
  requires b != 0
  requires 0 <= JSTruncDiv(a, b) <= 255
{ JSTruncDiv(a, b) }
function RemainderUInt8(a: int, b: int): SwiftUInt8
  requires 0 <= a <= 255 && 0 <= b <= 255
  requires b != 0
  requires 0 <= JSRem(a, b) <= 255
{ JSRem(a, b) }

datatype ScheduledReminder = MakeScheduledReminder(id: int, sayingId: int, fireAtMinute: int, windowIndex: int)

datatype QuietWindow = MakeQuietWindow(startMinute: int, endMinute: int)

datatype Saying = MakeSaying(id: int, text: SwiftText, author: SwiftText, tags: set<SwiftText>, archived: bool, shownCount: int, lastShownAt: Option<int>)

datatype SchedulePolicy = MakeSchedulePolicy(intervalMinutes: int, jitterPercent: int, minGapMinutes: int, quietWindow: QuietWindow, activeTags: set<SwiftText>)

datatype AppState = MakeAppState(sayings: map<int, Saying>, order: seq<int>, nextSayingId: int, nextReminderId: int, policy: SchedulePolicy, deck: seq<int>, upcoming: seq<ScheduledReminder>, lastShownId: Option<int>, lastScheduledAt: Option<int>, anchorMinute: int, windowIndex: int, rngSeed: int)

datatype AppAction = addSaying(text: SwiftText, author: SwiftText, tags: set<SwiftText>) | editSaying(id: int, text: SwiftText, author: SwiftText, tags: set<SwiftText>) | toggleArchive(id: int) | deleteSaying(id: int) | updatePolicy(value0: SchedulePolicy) | scheduleNext(nowMinute: int) | planBatch(nowMinute: int, count: int) | markDelivered(reminderId: int, nowMinute: int) | snooze(reminderId: int, delayMinutes: int)

datatype AppEffect = syncNotifications(value0: seq<ScheduledReminder>) | toast(value00: SwiftText)

datatype CadencePreset = hourly | fewHours | daily | fewDays | weekly

