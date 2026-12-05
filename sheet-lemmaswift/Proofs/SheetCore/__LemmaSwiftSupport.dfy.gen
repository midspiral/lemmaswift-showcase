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
datatype SwiftTextIndex = SwiftTextIndex(source: SwiftText, offset: int)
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
type SwiftUInt16 = value: int | 0 <= value <= 65535 witness 0
function AsSwiftUInt16(value: int): SwiftUInt16 requires 0 <= value <= 65535 { value }

datatype SheetError = divByZero | cycle | overflow | parseError | invalidRef | typeMismatch

datatype CellValue = blank | number(value0: SwiftInt) | text(value00: SwiftText) | error(value01: SheetError)

datatype CmpOp = eq | ne | lt | le | gt | ge

datatype CellRef = MakeCellRef(col: SwiftUInt8, row: SwiftUInt16)

datatype BinaryOp = add | sub | mul | div

datatype AggOp = sum | avg | min | max | count

datatype CellRange = MakeCellRange(start: CellRef, end: CellRef)

datatype FormulaExpr = lit(value0: SwiftInt) | ref(value00: CellRef) | neg(value01: FormulaExpr) | binary(value02: BinaryOp, value1: FormulaExpr, value2: FormulaExpr) | aggregate(value03: AggOp, value14: CellRange) | ifExpr(value05: CmpOp, value1: FormulaExpr, value2: FormulaExpr, value3: FormulaExpr, value4: FormulaExpr)

datatype CellContent = blank0 | number1(value0: SwiftInt) | text2(value00: SwiftText) | formula(value01: SwiftText, value1: FormulaExpr) | invalidFormula(value02: SwiftText, value13: SheetError)

datatype EvaluationPlan = MakeEvaluationPlan(order: SwiftArray<CellRef>, resolved: SwiftSet<CellRef>, ranks: SwiftMap<CellRef, SwiftInt>, deps: SwiftMap<CellRef, SwiftSet<CellRef>>, cycleCells: SwiftSet<CellRef>)

datatype SheetModel = MakeSheetModel(cells: SwiftMap<CellRef, CellContent>, undoStack: SwiftArray<SwiftMap<CellRef, CellContent>>, redoStack: SwiftArray<SwiftMap<CellRef, CellContent>>)

datatype SheetEvaluation = MakeSheetEvaluation(values: SwiftMap<CellRef, CellValue>, order: SwiftArray<CellRef>, ranks: SwiftMap<CellRef, SwiftInt>, deps: SwiftMap<CellRef, SwiftSet<CellRef>>, cycleCells: SwiftSet<CellRef>)

datatype Token = number3(value0: SwiftInt) | ident(value00: SwiftText) | plus | minus | star | slash | lparen | rparen | comma | colon | eq4 | ne5 | lt6 | le7 | gt8 | ge9

datatype ParsedNode = MakeParsedNode(expr: FormulaExpr, nextPos: SwiftInt)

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
function NegateInt64(value: int): SwiftInt requires InInt64(value) requires InInt64(-value) { -value }
function AddInt64(a: int, b: int): SwiftInt
  requires InInt64(a) && InInt64(b)
  requires InInt64(a + b)
{ a + b }

function SubtractInt64(a: int, b: int): SwiftInt
  requires InInt64(a) && InInt64(b)
  requires InInt64(a - b)
{ a - b }

function MultiplyInt64(a: int, b: int): SwiftInt
  requires InInt64(a) && InInt64(b)
  requires InInt64(a * b)
{ a * b }

function DivideInt64(a: int, b: int): SwiftInt
  requires InInt64(a) && InInt64(b)
  requires b != 0
  requires !(a == -9223372036854775808 && b == -1)
{ JSTruncDiv(a, b) }

function RemainderInt64(a: int, b: int): SwiftInt
  requires InInt64(a) && InInt64(b)
  requires b != 0
  requires !(a == -9223372036854775808 && b == -1)
{ JSRem(a, b) }

