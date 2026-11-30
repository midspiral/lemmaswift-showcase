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

// Text profile: ascii-no-cr-1.
// Caller premise: every reachable String is ASCII without CR; the verifier does not insert a runtime check.
predicate IsASCIIWithoutCR(s: string)
{ forall i :: 0 <= i < |s| ==> s[i] as int < 128 && s[i] as int != 13 }

type SwiftText = s: string | IsASCIIWithoutCR(s) && |s| <= 9223372036854775807 witness ""

function ConcatString(left: SwiftText, right: SwiftText): SwiftText
  requires |left| + |right| <= 9223372036854775807
  ensures |ConcatString(left, right)| == |left| + |right|
{
  left + right
}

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

datatype SlotStatus = open | paused | closed

datatype Slot = MakeSlot(id: SwiftText, title: SwiftText, capacity: int, status: SlotStatus, tags: set<SwiftText>)

datatype Booking = MakeBooking(slotId: SwiftText, userId: SwiftText)

datatype BookingState = MakeBookingState(slots: map<SwiftText, Slot>, bookings: seq<Booking>)

datatype BookingAction = createSlot(id: SwiftText, title: SwiftText, capacity: int) | book(slotId: SwiftText, userId: SwiftText) | cancel(slotId: SwiftText, userId: SwiftText) | setStatus(slotId: SwiftText, status: SlotStatus) | addTag(slotId: SwiftText, tag: SwiftText) | removeTag(slotId: SwiftText, tag: SwiftText)

datatype BookingEffect = confirmed(slotId: SwiftText, userId: SwiftText) | alreadyBooked(slotId: SwiftText, userId: SwiftText) | rejectedFull(slotId: SwiftText, userId: SwiftText) | rejectedClosed(slotId: SwiftText, userId: SwiftText) | cancelled(slotId: SwiftText, userId: SwiftText)

datatype History<State(==)> = MakeHistory(past: seq<State>, present: State, future: seq<State>)

