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
datatype SwiftAnyError = AnyError
datatype SwiftRange<+T> = MakeRange(lowerBound: T, upperBound: T)
datatype SwiftClosedRange<+T> = MakeClosedRange(lowerBound: T, upperBound: T)
function SeqToSet<T>(s: seq<T>): set<T>
  ensures |SeqToSet(s)| <= |s|
  ensures SeqToSet(s) == (set x | x in s)
{
  if |s| == 0 then {} else {s[0]} + SeqToSet(s[1..])
}
function SeqCompact<U>(s: seq<Option<U>>): seq<U>
  ensures |SeqCompact(s)| <= |s|
  ensures |SeqCompact(s)| == |s| <==> (forall i :: 0 <= i < |s| ==> s[i].Some?)
  ensures |SeqCompact(s)| == |s| ==>
    forall i :: 0 <= i < |s| ==> s[i].Some? && SeqCompact(s)[i] == s[i].value
  ensures forall v :: v in SeqCompact(s) ==> Some(v) in s
  decreases |s|
{
  if |s| == 0 then []
  else if |s| == 1 then
    if s[0].Some? then [s[0].value] else []
  else
    var rest := SeqCompact(s[1..]);
    if s[0].Some? then [s[0].value] + rest else rest
}
function AsciiDigitValue(c: char, radix: int): Option<nat>
  requires 2 <= radix <= 36
  ensures AsciiDigitValue(c, radix).Some? ==> AsciiDigitValue(c, radix).value < radix
{
  var v: int :=
    if '0' <= c <= '9' then (c as int) - 48
    else if 'a' <= c <= 'z' then (c as int) - 87
    else if 'A' <= c <= 'Z' then (c as int) - 55
    else -1;
  if 0 <= v < radix then Some(v) else None
}
function ParseAsciiRadixDigits(s: string, radix: int): Option<nat>
  requires 2 <= radix <= 36
  decreases |s|
{
  if |s| == 0 then None
  else if |s| == 1 then AsciiDigitValue(s[0], radix)
  else if |s| == 2 then
    var d0 := AsciiDigitValue(s[0], radix);
    var d1 := AsciiDigitValue(s[1], radix);
    if d0.Some? && d1.Some? then Some(d0.value * radix + d1.value) else None
  else
    var d := AsciiDigitValue(s[|s| - 1], radix);
    if d.Some? then
      var prefix := ParseAsciiRadixDigits(s[..|s| - 1], radix);
      if prefix.Some? then Some(prefix.value * radix + d.value) else None
    else None
}
function ParseAsciiRadixSigned(s: string, radix: int): Option<int>
  requires 2 <= radix <= 36
{
  if |s| == 0 then None
  else if s[0] == '-' then
    var mag := ParseAsciiRadixDigits(s[1..], radix);
    if mag.Some? then Some(-(mag.value as int)) else None
  else if s[0] == '+' then
    var mag := ParseAsciiRadixDigits(s[1..], radix);
    if mag.Some? then Some(mag.value as int) else None
  else
    var mag := ParseAsciiRadixDigits(s, radix);
    if mag.Some? then Some(mag.value as int) else None
}
function ParseAsciiRadixUnsigned(s: string, radix: int): Option<nat>
  requires 2 <= radix <= 36
{
  if |s| == 0 then None
  else if s[0] == '-' then
    var mag := ParseAsciiRadixDigits(s[1..], radix);
    if mag.Some? && mag.value == 0 then Some(0) else None
  else if s[0] == '+' then ParseAsciiRadixDigits(s[1..], radix)
  else ParseAsciiRadixDigits(s, radix)
}

function MapAddUnique<K, V>(values: map<K, V>, key: K, value: V): map<K, V>
  requires key !in values
{ values[key := value] }

// Text profile: ascii-no-cr-1.
// Caller premise: every reachable String is ASCII without CR; the verifier does not insert a runtime check.
predicate IsASCIIWithoutCR(s: string)
{ forall i :: 0 <= i < |s| ==> s[i] as int < 128 && s[i] as int != 13 }

type SwiftText = s: string | IsASCIIWithoutCR(s) && |s| <= 9223372036854775807 witness ""
type SwiftCharacter = c: char | c as int < 128 && c as int != 13 witness 'a'

function StringChars(s: SwiftText): seq<SwiftCharacter>
  ensures |StringChars(s)| == |s|
  ensures forall i :: 0 <= i < |s| ==> StringChars(s)[i] == s[i]
{
  seq(|s|, i requires 0 <= i < |s| => s[i] as SwiftCharacter)
}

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
type SwiftTextOrigin = n: int | n >= 1 witness 1
datatype SwiftTextIndex = SwiftTextIndex(source: SwiftText, origin: int, offset: int)
function SwiftTextIndexEq(a: SwiftTextIndex, b: SwiftTextIndex): bool
  requires a.origin > 0 && a.source == b.source && a.origin == b.origin
{
  a == b
}
function AsciiUpperChar(c: char): char
  requires c as int < 128 && c as int != 13
  ensures AsciiUpperChar(c) as int < 128 && AsciiUpperChar(c) as int != 13
{
  if 'a' <= c <= 'z' then ((c as int) - 32) as char else c
}
function AsciiUppercased(s: SwiftText): SwiftText
  ensures |AsciiUppercased(s)| == |s|
  ensures forall i :: 0 <= i < |s| ==> AsciiUppercased(s)[i] == AsciiUpperChar(s[i])
{
  seq(|s|, i requires 0 <= i < |s| => AsciiUpperChar(s[i]))
}
function AsciiLexLess(a: SwiftText, b: SwiftText): bool
  decreases |a| + |b|
{
  if |b| == 0 then false
  else if |a| == 0 then true
  else if a[0] != b[0] then (a[0] as int) < (b[0] as int)
  else AsciiLexLess(a[1..], b[1..])
}
lemma AsciiLexLessStrictTotalOrder(a: SwiftText, b: SwiftText)
  ensures !AsciiLexLess(a, a)
  ensures !(AsciiLexLess(a, b) && AsciiLexLess(b, a))
  ensures a != b ==> (AsciiLexLess(a, b) || AsciiLexLess(b, a))
  decreases |a| + |b|
{
  if |a| > 0 && |b| > 0 && a[0] == b[0] {
    AsciiLexLessStrictTotalOrder(a[1..], b[1..]);
  } else if |a| > 0 {
    AsciiLexLessStrictTotalOrder(a[1..], "");
  }
}
type SwiftUInt8 = value: int | 0 <= value <= 255 witness 0
datatype SwiftData = MakeSwiftData(bytes: seq<SwiftUInt8>, startIndex: int)
type SwiftUUID(==, !new)
function AsUInt8(value: int): SwiftUInt8 requires 0 <= value <= 255 { value }
type SwiftUInt16 = value: int | 0 <= value <= 65535 witness 0
function AsSwiftUInt16(value: int): SwiftUInt16 requires 0 <= value <= 65535 { value }
type SwiftUInt32 = value: int | 0 <= value <= 4294967295 witness 0
function AsSwiftUInt32(value: int): SwiftUInt32 requires 0 <= value <= 4294967295 { value }
type SwiftUInt64 = value: int | 0 <= value <= 18446744073709551615 witness 0
function AsSwiftUInt64(value: int): SwiftUInt64 requires 0 <= value <= 18446744073709551615 { value }
type SwiftInt32 = value: int | -2147483648 <= value <= 2147483647 witness 0
function AsSwiftInt32(value: int): SwiftInt32 requires -2147483648 <= value <= 2147483647 { value }
function Pow2(n: nat): nat
  ensures Pow2(n) >= 1
  ensures n > 0 ==> Pow2(n) >= 2
  ensures n == 4 ==> Pow2(n) == 16
  ensures n == 7 ==> Pow2(n) == 128
  ensures n == 8 ==> Pow2(n) == 256
{
  if n == 0 then 1
  else if n == 4 then 16
  else if n == 7 then 128
  else if n == 8 then 256
  else 2 * Pow2(n - 1)
}
function BitShrNat(a: nat, s: nat): nat
  ensures BitShrNat(a, s) <= a
  ensures s > 0 && a > 0 ==> BitShrNat(a, s) < a
  ensures s == 4 ==> BitShrNat(a, s) == a / 16
  ensures s == 7 ==> BitShrNat(a, s) == a / 128
  ensures s == 8 ==> BitShrNat(a, s) == a / 256
  decreases s
{
  if s == 0 then a
  else if s == 4 then a / 16
  else if s == 7 then a / 128
  else if s == 8 then a / 256
  else BitShrNat(a / 2, s - 1)
}
function BitAndNat(a: nat, b: nat): nat
  ensures BitAndNat(a, b) <= a && BitAndNat(a, b) <= b
  ensures b == 3 ==> BitAndNat(a, b) == a % 4
  ensures b == 15 ==> BitAndNat(a, b) == a % 16
  ensures b == 127 ==> BitAndNat(a, b) == a % 128
  ensures b == 128 ==> BitAndNat(a, b) == (if (a / 128) % 2 == 1 then 128 else 0)
  ensures b == 255 ==> BitAndNat(a, b) == a % 256
  decreases a
{
  if a == 0 || b == 0 then 0
  else if b == 3 then a % 4
  else if b == 15 then a % 16
  else if b == 127 then a % 128
  else if b == 128 then (if (a / 128) % 2 == 1 then 128 else 0)
  else if b == 255 then a % 256
  else (if a % 2 == 1 && b % 2 == 1 then 1 else 0) + 2 * BitAndNat(a / 2, b / 2)
}
function BitOrBounded(a: nat, b: nat, bound: nat): nat
  requires bound > 0 && a < bound && b < bound
  ensures BitOrBounded(a, b, bound) < bound
  ensures BitOrBounded(a, b, bound) >= a && BitOrBounded(a, b, bound) >= b
  ensures BitOrBounded(a, b, bound) <= a + b
  ensures (BitOrBounded(a, b, bound) == 0) <==> (a == 0 && b == 0)
  ensures bound % 256 == 0 && a % 256 == 0 && b < 256 ==> BitOrBounded(a, b, bound) == a + b
  ensures bound % 256 == 0 && a == 128 && b < 128 ==> BitOrBounded(a, b, bound) == 128 + b
  decreases bound
{
  if a == 0 then b
  else if b == 0 then a
  else if bound == 1 then 0
  else if bound % 256 == 0 && a % 256 == 0 && b < 256 then a + b
  else if bound % 256 == 0 && a == 128 && b < 128 then 128 + b
  else if bound % 2 == 0 then
    (if a % 2 == 1 || b % 2 == 1 then 1 else 0) + 2 * BitOrBounded(a / 2, b / 2, bound / 2)
  else if a >= b then a else b
}
function BitXorBounded(a: nat, b: nat, bound: nat): nat
  requires bound > 0 && a < bound && b < bound
  ensures BitXorBounded(a, b, bound) < bound
  ensures BitXorBounded(a, b, bound) <= a + b
  ensures (BitXorBounded(a, b, bound) == 0) <==> (a == b)
  decreases bound
{
  if a == 0 then b
  else if b == 0 then a
  else if bound == 1 then 0
  else if bound % 2 == 0 then
    (if (a % 2) != (b % 2) then 1 else 0) + 2 * BitXorBounded(a / 2, b / 2, bound / 2)
  else if a == b then 0
  else if a > b then a else b
}
function BitAnd8(a: SwiftUInt8, b: SwiftUInt8): SwiftUInt8
  ensures BitAnd8(a, b) <= a && BitAnd8(a, b) <= b
  ensures b == 15 ==> BitAnd8(a, b) == a % 16
  ensures b == 127 ==> BitAnd8(a, b) == a % 128
  ensures b == 128 ==> BitAnd8(a, b) == (if (a / 128) % 2 == 1 then 128 else 0)
  ensures b == 255 ==> BitAnd8(a, b) == a % 256
{ BitAndNat(a, b) }
function BitOr8(a: SwiftUInt8, b: SwiftUInt8): SwiftUInt8
  ensures BitOr8(a, b) >= a && BitOr8(a, b) >= b
  ensures BitOr8(a, b) <= a + b
  ensures (BitOr8(a, b) == 0) <==> (a == 0 && b == 0)
  ensures a % 256 == 0 && b < 256 ==> BitOr8(a, b) == a + b
  ensures a == 128 && b < 128 ==> BitOr8(a, b) == 128 + b
{ BitOrBounded(a, b, 256) }
function BitXor8(a: SwiftUInt8, b: SwiftUInt8): SwiftUInt8
  ensures BitXor8(a, b) <= a + b
  ensures (BitXor8(a, b) == 0) <==> (a == b)
{ BitXorBounded(a, b, 256) }
function BitShl8(a: SwiftUInt8, s: int): SwiftUInt8
  requires 0 <= s < 8
  ensures s == 8 && a * 256 < 256 ==> BitShl8(a, s) == a * 256 && BitShl8(a, s) % 256 == 0
{ (a * Pow2(s)) % 256 }
function BitShr8(a: SwiftUInt8, s: int): SwiftUInt8
  requires 0 <= s < 8
  ensures BitShr8(a, s) <= a
  ensures s > 0 && a > 0 ==> BitShr8(a, s) < a
  ensures s == 4 ==> BitShr8(a, s) == a / 16
  ensures s == 7 ==> BitShr8(a, s) == a / 128
  ensures s == 8 ==> BitShr8(a, s) == a / 256
{ BitShrNat(a, s) }
function BitAnd32(a: SwiftUInt32, b: SwiftUInt32): SwiftUInt32
  ensures BitAnd32(a, b) <= a && BitAnd32(a, b) <= b
  ensures b == 15 ==> BitAnd32(a, b) == a % 16
  ensures b == 127 ==> BitAnd32(a, b) == a % 128
  ensures b == 128 ==> BitAnd32(a, b) == (if (a / 128) % 2 == 1 then 128 else 0)
  ensures b == 255 ==> BitAnd32(a, b) == a % 256
{ BitAndNat(a, b) }
function BitOr32(a: SwiftUInt32, b: SwiftUInt32): SwiftUInt32
  ensures BitOr32(a, b) >= a && BitOr32(a, b) >= b
  ensures BitOr32(a, b) <= a + b
  ensures (BitOr32(a, b) == 0) <==> (a == 0 && b == 0)
  ensures a % 256 == 0 && b < 256 ==> BitOr32(a, b) == a + b
  ensures a == 128 && b < 128 ==> BitOr32(a, b) == 128 + b
{ BitOrBounded(a, b, 4294967296) }
function BitXor32(a: SwiftUInt32, b: SwiftUInt32): SwiftUInt32
  ensures BitXor32(a, b) <= a + b
  ensures (BitXor32(a, b) == 0) <==> (a == b)
{ BitXorBounded(a, b, 4294967296) }
function BitShl32(a: SwiftUInt32, s: int): SwiftUInt32
  requires 0 <= s < 32
  ensures s == 8 && a * 256 < 4294967296 ==> BitShl32(a, s) == a * 256 && BitShl32(a, s) % 256 == 0
{ (a * Pow2(s)) % 4294967296 }
function BitShr32(a: SwiftUInt32, s: int): SwiftUInt32
  requires 0 <= s < 32
  ensures BitShr32(a, s) <= a
  ensures s > 0 && a > 0 ==> BitShr32(a, s) < a
  ensures s == 4 ==> BitShr32(a, s) == a / 16
  ensures s == 7 ==> BitShr32(a, s) == a / 128
  ensures s == 8 ==> BitShr32(a, s) == a / 256
{ BitShrNat(a, s) }

datatype CipherSuite = xorStream | keyedMask | authenticated

datatype EnvelopeReceipt<Tag(==)> = MakeEnvelopeReceipt(vaultId: SwiftUUID, suite: CipherSuite, nonce: SwiftUInt32, payloadCount: SwiftInt, tag: Tag)

datatype EnvelopeRole = owner | editor | viewer | revoked

datatype KeyRecord = MakeKeyRecord(keyId: SwiftUUID, seed: SwiftUInt32, role: EnvelopeRole, swift_label: SwiftText, createdAt: VaultTimestamp, expiresAtSeconds: SwiftUInt64, maxPayloadBytes: SwiftInt)

datatype OpenedEnvelope = MakeOpenedEnvelope(suite: CipherSuite, nonce: SwiftUInt32, tag: SwiftUInt32, payload: SwiftData)

datatype VaultAction = read | seal | rotate | revoke

datatype VaultError = truncated | malformedVarint | badMagic | unsupportedSuite | lengthMismatch | tagMismatch | keyRevoked | keyAlreadyExists | keyNotFound | deadlineOverflow | payloadTooLarge | invalidTimestamp

datatype VaultKeyring = MakeVaultKeyring(records: SwiftMap<SwiftUUID, KeyRecord>, activeIds: SwiftSet<SwiftUUID>, revokedIds: SwiftSet<SwiftUUID>, nonceRange: SwiftClosedRange<SwiftUInt32>)

datatype VaultTimestamp = MakeVaultTimestamp(seconds: SwiftUInt64, nanos: SwiftUInt32)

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
