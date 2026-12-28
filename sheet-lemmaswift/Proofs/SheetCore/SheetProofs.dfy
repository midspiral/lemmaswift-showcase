// Standalone authored flagship theorems for SheetCore (0 dafny audit findings).
// Every theorem proves an algebraic, semantic, or graph-theoretic property directly
// over the LemmaSwift-translated Swift 6 declarations with zero axioms or assumes.

// ============================================================================
// 1. CellRef: Strict Total Order & Format / Parse Bijection (A1..Z999)
// ============================================================================

lemma CellRefStrictTotalOrder(a: CellRef, b: CellRef, c: CellRef)
  ensures !CellRef_op_lt(a, a)
  ensures CellRef_op_lt(a, b) ==> !CellRef_op_lt(b, a)
  ensures CellRef_op_lt(a, b) && CellRef_op_lt(b, c) ==> CellRef_op_lt(a, c)
  ensures a != b ==> (CellRef_op_lt(a, b) || CellRef_op_lt(b, a))
{
}

lemma ColumnLetterIndexBijection(col: SwiftUInt8)
  requires col < 26
  ensures CellRef_columnIndex(CellRef_columnLetter(col)) == Some(col)
{
}

lemma RowDigitsParseBijection(row: SwiftUInt16)
  requires 1 <= row <= 999
  ensures row < 10 ==>
    ParseAsciiRadixSigned([CellRef_digitChar(row)], 10) == Some(row as int)
  ensures 10 <= row < 100 ==>
    ParseAsciiRadixSigned([CellRef_digitChar(row / 10), CellRef_digitChar(row % 10)], 10) == Some(row as int)
  ensures 100 <= row <= 999 ==>
    ParseAsciiRadixSigned([CellRef_digitChar(row / 100), CellRef_digitChar((row / 10) % 10), CellRef_digitChar(row % 10)], 10) == Some(row as int)
{
  if row < 10 {
    var s: SwiftText := [CellRef_digitChar(row)];
    assert AsciiDigitValue(s[0], 10) == Some(row as nat);
    assert ParseAsciiRadixDigits(s, 10) == Some(row as nat);
  } else if row < 100 {
    var d1 := row / 10;
    var d0 := row % 10;
    var s: SwiftText := [CellRef_digitChar(d1), CellRef_digitChar(d0)];
    assert AsciiDigitValue(s[0], 10) == Some(d1 as nat);
    assert AsciiDigitValue(s[1], 10) == Some(d0 as nat);
    assert ParseAsciiRadixDigits(s, 10) == Some((d1 as nat) * 10 + (d0 as nat));
  } else {
    var d2 := row / 100;
    var d1 := (row / 10) % 10;
    var d0 := row % 10;
    var s: SwiftText := [CellRef_digitChar(d2), CellRef_digitChar(d1), CellRef_digitChar(d0)];
    assert s[..2] == [CellRef_digitChar(d2), CellRef_digitChar(d1)];
    assert AsciiDigitValue(s[0], 10) == Some(d2 as nat);
    assert AsciiDigitValue(s[1], 10) == Some(d1 as nat);
    assert AsciiDigitValue(s[2], 10) == Some(d0 as nat);
    assert ParseAsciiRadixDigits(s[..2], 10) == Some((d2 as nat) * 10 + (d1 as nat));
    assert ParseAsciiRadixDigits(s, 10) == Some(((d2 as nat) * 10 + (d1 as nat)) * 10 + (d0 as nat));
  }
}

// ============================================================================
// 2. CheckedArith.mul: Exact 64-Bit Multiplication & Overflow Completeness
// ============================================================================

lemma MulAddRight(a: int, x: int, y: int)
  ensures a * (x + y) == a * x + a * y
{
}

lemma MulAddLeft(x: int, y: int, z: int)
  ensures (x + y) * z == x * z + y * z
{
}

lemma MulNegSign(a: int, b: int)
  ensures (-a) * b == -(a * b)
  ensures a * (-b) == -(a * b)
  ensures (-a) * (-b) == a * b
{
}

lemma MulNonNegMono(x: int, y: int, z: int)
  requires 0 <= x <= y && 0 <= z
  ensures x * z <= y * z
{
}

lemma SetSubsetCardinality<T>(a: set<T>, b: set<T>)
  requires a <= b
  ensures |a| <= |b|
  decreases |a|
{
  if a != {} {
    var x :| x in a;
    SetSubsetCardinality(a - {x}, b - {x});
  }
}

lemma {:fuel CheckedArith_mulNonNeg, 1} CheckedMulNonNegExact(a: SwiftInt, b: SwiftInt)
  requires a >= 0 && b >= 0
  ensures (a as int) * (b as int) <= 9223372036854775807 ==>
    CheckedArith_mulNonNeg(a, b) == Some(((a as int) * (b as int)) as SwiftInt)
  ensures (a as int) * (b as int) > 9223372036854775807 ==>
    CheckedArith_mulNonNeg(a, b) == None
  decreases b
{
  if a == 0 || b == 0 {
  } else if b == 1 {
  } else {
    var hb: SwiftInt := b / 2;
    assert JSTruncDiv(b, 2) == hb && JSRem(b, 2) == b % 2;
    CheckedMulNonNegExact(a, hb);
    var r: int := b % 2;
    var p: int := (a as int) * (hb as int);
    var rem: int := if r == 0 then 0 else a as int;
    assert (b as int) == (hb as int) + ((hb as int) + r);
    MulAddRight(a as int, hb as int, (hb as int) + r);
    MulAddRight(a as int, hb as int, r);
    assert (a as int) * r == rem;
    assert (a as int) * (b as int) == p + p + rem;
    if p > 9223372036854775807 {
      assert (a as int) * (b as int) > 9223372036854775807;
    } else {
      assert CheckedArith_mulNonNeg(a, hb) == Some(p as SwiftInt);
    }
  }
}

lemma {:fuel CheckedArith_mulNonNeg, 0} CheckedMulExactAndOverflowComplete(a: SwiftInt, b: SwiftInt)
  ensures -9223372036854775807 <= (a as int) * (b as int) <= 9223372036854775807 ==>
    CheckedArith_mul(a, b) == number0(((a as int) * (b as int)) as SwiftInt)
  ensures ((a as int) * (b as int) < -9223372036854775807 || (a as int) * (b as int) > 9223372036854775807) ==>
    CheckedArith_mul(a, b) == error(overflow)
{
  if a == 0 || b == 0 {
  } else if a == -9223372036854775808 || b == -9223372036854775808 {
    if a == -9223372036854775808 {
      if b > 0 {
        MulNonNegMono(1, b as int, 9223372036854775808);
        MulNegSign(9223372036854775808, b as int);
        assert (a as int) * (b as int) <= -9223372036854775808;
      } else {
        MulNonNegMono(1, -(b as int), 9223372036854775808);
        MulNegSign(9223372036854775808, -(b as int));
        assert (a as int) * (b as int) >= 9223372036854775808;
      }
    } else {
      if a > 0 {
        MulNonNegMono(1, a as int, 9223372036854775808);
        MulNegSign(a as int, 9223372036854775808);
        assert (a as int) * (b as int) <= -9223372036854775808;
      } else {
        MulNonNegMono(1, -(a as int), 9223372036854775808);
        MulNegSign(-(a as int), 9223372036854775808);
        assert (a as int) * (b as int) >= 9223372036854775808;
      }
    }
  } else {
    var absA: SwiftInt := if a < 0 then -a else a;
    var absB: SwiftInt := if b < 0 then -b else b;
    CheckedMulNonNegExact(absA, absB);
    MulNegSign(absA as int, absB as int);
    var mag: int := (absA as int) * (absB as int);
    var neg := (a < 0) != (b < 0);
    if neg {
      assert (a as int) * (b as int) == -mag;
    } else {
      assert (a as int) * (b as int) == mag;
    }
  }
}

// ============================================================================
// 3. CellRange.expandCells: Exact Cardinality, Membership & Distinctness
// ============================================================================

lemma GridRemainingBound(r: int, c: int, r0: int, r1: int, c0: int, c1: int)
  requires r0 <= r <= r1 && c0 <= c <= c1 + 1
  ensures (c1 - c + 1) + (r1 - r) * (c1 - c0 + 1) <= (r1 - r0 + 1) * (c1 - c0 + 1)
  ensures c <= c1 ==> (c1 - (c + 1) + 1) + (r1 - r) * (c1 - c0 + 1) < (r1 - r0 + 1) * (c1 - c0 + 1)
{
  var w := c1 - c0 + 1;
  MulNonNegMono(0, r - r0, w);
  MulAddLeft(r1 - r, r - r0 + 1, w);
  MulAddLeft(r - r0, 1, w);
}

lemma {:fuel CellRange_expandFrom, 1} {:fuel CellRange_cellCount, 0} ExpandFromLen(
  range: CellRange,
  r: SwiftInt,
  c: SwiftInt,
  r0: SwiftInt,
  r1: SwiftInt,
  c0: SwiftInt,
  c1: SwiftInt
)
  requires CellRange_isValid(range)
  requires c0 == CellRange_minCol(range) as SwiftInt && c1 == CellRange_maxCol(range) as SwiftInt
  requires r0 == CellRange_minRow(range) as SwiftInt && r1 == CellRange_maxRow(range) as SwiftInt
  requires c0 <= c <= c1 + 1 && r0 <= r <= r1 + 1
  requires CellRange_cellCount(range) <= 256
  requires ((r1 as int) - (r0 as int) + 1) * ((c1 as int) - (c0 as int) + 1) == CellRange_cellCount(range) as int
  ensures |CellRange_expandFrom(range, r, c, r0, r1, c0, c1)| ==
    (if r > r1 then 0 else ((c1 as int) - (c as int) + 1) + ((r1 as int) - (r as int)) * ((c1 as int) - (c0 as int) + 1))
  decreases (r1 + 1 - r) * 28 + (c1 + 1 - c)
{
  var width: int := (c1 as int) - (c0 as int) + 1;
  if r > r1 {
  } else if c > c1 {
    ExpandFromLen(range, r + 1, c0, r0, r1, c0, c1);
    if r + 1 <= r1 {
      MulAddLeft(1, (r1 as int) - ((r as int) + 1), width);
    }
  } else {
    ExpandFromLen(range, r, c + 1, r0, r1, c0, c1);
    GridRemainingBound(r as int, c as int, r0 as int, r1 as int, c0 as int, c1 as int);
    var rest := CellRange_expandFrom(range, r, c + 1, r0, r1, c0, c1);
    assert |rest| < 256;
  }
}

lemma {:fuel CellRange_expandFrom, 1} {:fuel CellRange_cellCount, 0} ExpandFromMembershipAndDistinct(
  range: CellRange,
  r: SwiftInt,
  c: SwiftInt,
  r0: SwiftInt,
  r1: SwiftInt,
  c0: SwiftInt,
  c1: SwiftInt
)
  requires CellRange_isValid(range)
  requires c0 == CellRange_minCol(range) as SwiftInt && c1 == CellRange_maxCol(range) as SwiftInt
  requires r0 == CellRange_minRow(range) as SwiftInt && r1 == CellRange_maxRow(range) as SwiftInt
  requires c0 <= c <= c1 + 1 && r0 <= r <= r1 + 1
  requires CellRange_cellCount(range) <= 256
  requires ((r1 as int) - (r0 as int) + 1) * ((c1 as int) - (c0 as int) + 1) == CellRange_cellCount(range) as int
  ensures var res := CellRange_expandFrom(range, r, c, r0, r1, c0, c1);
    (forall i :: 0 <= i < |res| ==>
      CellRange_contains(range, res[i])
      && (res[i].row as int > r || (res[i].row as int == r && res[i].col as int >= c)))
    && (forall i, j :: 0 <= i < j < |res| ==> res[i] != res[j])
    && (forall target: CellRef ::
      (CellRange_contains(range, target) && (target.row as int > r || (target.row as int == r && target.col as int >= c)))
      <==> target in res)
  decreases (r1 + 1 - r) * 28 + (c1 + 1 - c)
{
  if r > r1 {
  } else if c > c1 {
    ExpandFromMembershipAndDistinct(range, r + 1, c0, r0, r1, c0, c1);
  } else {
    ExpandFromLen(range, r, c + 1, r0, r1, c0, c1);
    GridRemainingBound(r as int, c as int, r0 as int, r1 as int, c0 as int, c1 as int);
    ExpandFromMembershipAndDistinct(range, r, c + 1, r0, r1, c0, c1);
    var rest := CellRange_expandFrom(range, r, c + 1, r0, r1, c0, c1);
    var head := CellRef_init(c as SwiftUInt8, r as SwiftUInt16);
    assert |rest| < 256;
    assert CellRange_expandFrom(range, r, c, r0, r1, c0, c1) == [head] + rest;
    assert !(head in rest);
    forall i, j | 0 <= i < j < |([head] + rest)|
      ensures ([head] + rest)[i] != ([head] + rest)[j]
    {
      if i == 0 {
        assert ([head] + rest)[j] == rest[j - 1] && rest[j - 1] in rest;
      }
    }
  }
}

lemma {:fuel CellRange_expandFrom, 0} RangeExpansionExactProperties(range: CellRange)
  requires CellRange_isValid(range) && CellRange_cellCount(range) <= 256
  ensures var cells := CellRange_expandCells(range);
    |cells| == CellRange_cellCount(range)
    && (forall i, j :: 0 <= i < j < |cells| ==> cells[i] != cells[j])
    && (forall target: CellRef :: target in cells <==> CellRange_contains(range, target))
{
  var r0 := CellRange_minRow(range) as SwiftInt;
  var r1 := CellRange_maxRow(range) as SwiftInt;
  var c0 := CellRange_minCol(range) as SwiftInt;
  var c1 := CellRange_maxCol(range) as SwiftInt;
  ExpandFromLen(range, r0, c0, r0, r1, c0, c1);
  ExpandFromMembershipAndDistinct(range, r0, c0, r0, r1, c0, c1);
  MulAddLeft(1, (r1 as int) - (r0 as int), (c1 as int) - (c0 as int) + 1);
}

// ============================================================================
// 4. Frame Independence: evalExpr & evalContent Depend Only on Dependencies
// ============================================================================

function EnvGet(env: SwiftMap<CellRef, CellValue>, r: CellRef): CellValue
{
  if r in env then env[r] else blank0
}

function SheetGet(cells: SwiftMap<CellRef, CellContent>, r: CellRef): CellContent
{
  if r in cells then cells[r] else blank
}

lemma EvalAggregateStepFrame(
  op: AggOp,
  cells: SwiftArray<CellRef>,
  idx: SwiftInt,
  env1: SwiftMap<CellRef, CellValue>,
  env2: SwiftMap<CellRef, CellValue>,
  sum0: SwiftInt,
  count0: SwiftInt,
  minVal: SwiftInt,
  maxVal: SwiftInt,
  hasNum: bool
)
  requires 0 <= idx <= |cells| && 0 <= count0 <= idx && hasNum == (count0 > 0)
  requires forall k :: idx <= k < |cells| ==> EnvGet(env1, cells[k]) == EnvGet(env2, cells[k])
  ensures evalAggregateStep(op, cells, idx, env1, sum0, count0, minVal, maxVal, hasNum)
       == evalAggregateStep(op, cells, idx, env2, sum0, count0, minVal, maxVal, hasNum)
  decreases |cells| - idx
{
  if idx < |cells| {
    var val := EnvGet(env1, cells[idx]);
    assert EnvGet(env2, cells[idx]) == val;
    match val {
      case error(_) =>
      case number0(n) =>
        var nextSum := CheckedArith_add(sum0, n);
        match nextSum {
          case number0(s) =>
            var nextMin := if hasNum then (if n < minVal then n else minVal) else n;
            var nextMax := if hasNum then (if n > maxVal then n else maxVal) else n;
            EvalAggregateStepFrame(op, cells, idx + 1, env1, env2, s, count0 + 1, nextMin, nextMax, true);
          case error(_) =>
          case blank0 =>
          case text0(_) =>
        }
      case blank0 =>
        EvalAggregateStepFrame(op, cells, idx + 1, env1, env2, sum0, count0, minVal, maxVal, hasNum);
      case text0(_) =>
        EvalAggregateStepFrame(op, cells, idx + 1, env1, env2, sum0, count0, minVal, maxVal, hasNum);
    }
  }
}

lemma EvalExprFrameIndependence(expr: FormulaExpr, env1: SwiftMap<CellRef, CellValue>, env2: SwiftMap<CellRef, CellValue>)
  requires forall r: CellRef :: exprDependsOn(expr, r) ==> EnvGet(env1, r) == EnvGet(env2, r)
  ensures evalExpr(expr, env1) == evalExpr(expr, env2)
  decreases expr
{
  match expr {
    case lit(_) =>
    case ref(r) =>
      assert exprDependsOn(expr, r);
    case neg(inner) =>
      EvalExprFrameIndependence(inner, env1, env2);
    case binary(_, lhs, rhs) =>
      EvalExprFrameIndependence(lhs, env1, env2);
      EvalExprFrameIndependence(rhs, env1, env2);
    case aggregate(op, range) =>
      if CellRange_isValid(range) && CellRange_cellCount(range) <= 256 {
        RangeExpansionExactProperties(range);
        var expanded := CellRange_expandCells(range);
        forall k | 0 <= k < |expanded|
          ensures EnvGet(env1, expanded[k]) == EnvGet(env2, expanded[k])
        {
          assert expanded[k] in expanded;
          assert CellRange_contains(range, expanded[k]);
          assert exprDependsOn(expr, expanded[k]);
        }
        EvalAggregateStepFrame(op, expanded, 0, env1, env2, 0, 0, 0, 0, false);
      }
    case ifExpr(_, cl, cr, thenE, elseE) =>
      EvalExprFrameIndependence(cl, env1, env2);
      EvalExprFrameIndependence(cr, env1, env2);
      EvalExprFrameIndependence(thenE, env1, env2);
      EvalExprFrameIndependence(elseE, env1, env2);
  }
}

lemma EvalContentFrameIndependence(content: CellContent, env1: SwiftMap<CellRef, CellValue>, env2: SwiftMap<CellRef, CellValue>)
  requires forall r: CellRef :: contentDependsOn(content, r) ==> EnvGet(env1, r) == EnvGet(env2, r)
  ensures evalContent(content, env1) == evalContent(content, env2)
{
  match content {
    case formula(_, expr) =>
      EvalExprFrameIndependence(expr, env1, env2);
    case blank =>
    case number(_) =>
    case text(_) =>
    case invalidFormula(_, _) =>
  }
}

// ============================================================================
// 5. Topological Evaluation = Exact Spreadsheet Fixed Point & Uniqueness
// ============================================================================

predicate IsTopologicalOrder(
  keys: SwiftArray<CellRef>,
  cells: SwiftMap<CellRef, CellContent>,
  order: SwiftArray<CellRef>,
  ranks: SwiftMap<CellRef, SwiftInt>
)
{
  (forall i :: 0 <= i < |order| ==> order[i] in ranks && ranks[order[i]] == i)
  && (forall i, j :: 0 <= i < j < |order| ==> order[i] != order[j])
  && (forall i, m :: 0 <= i < |order| && 0 <= m < |keys| && contentDependsOn(SheetGet(cells, order[i]), keys[m]) ==>
       keys[m] in ranks && 0 <= ranks[keys[m]] < i && order[ranks[keys[m]]] == keys[m])
}

method TopologicalEvalIsExactFixedPoint(
  keys: SwiftArray<CellRef>,
  cells: SwiftMap<CellRef, CellContent>
) returns (order: SwiftArray<CellRef>, cycleCells: SwiftSet<CellRef>, values: SwiftMap<CellRef, CellValue>)
  requires |keys| <= 256
  requires forall i, j :: 0 <= i < j < |keys| ==> keys[i] != keys[j]
  requires forall k :: k in cells ==> exists m :: 0 <= m < |keys| && keys[m] == k
  ensures |order| <= |keys|
  ensures forall i :: 0 <= i < |order| ==>
    EnvGet(values, order[i]) == evalContent(SheetGet(cells, order[i]), values)
  ensures forall m :: 0 <= m < |keys| && keys[m] in cycleCells ==>
    EnvGet(values, keys[m]) == error(cycle)
{
  var depsMap := buildDependencyMap(keys, cells);
  var plan := computeTopologicalPlan(keys, depsMap);
  order := plan.order;
  cycleCells := plan.cycleCells;
  var ranks := plan.ranks;

  // Verify topological order property directly against contentDependsOn
  assert forall i, m :: 0 <= i < |order| && 0 <= m < |keys| && contentDependsOn(SheetGet(cells, order[i]), keys[m]) ==>
    keys[m] in ranks && 0 <= ranks[keys[m]] < i && order[ranks[keys[m]]] == keys[m] by {
    forall i, m | 0 <= i < |order| && 0 <= m < |keys| && contentDependsOn(SheetGet(cells, order[i]), keys[m])
      ensures keys[m] in ranks && 0 <= ranks[keys[m]] < i && order[ranks[keys[m]]] == keys[m]
    {
      var c := order[i];
      assert c in plan.resolved;
      // Find index of c in keys via resolved vs cycleCells partition? Wait: c in order => c in plan.deps!
      assert c in depsMap;
      // Show c is one of keys[p]
      assert exists p :: 0 <= p < |keys| && keys[p] == c by {
        // Since c in plan.resolved and resolved disjoint from cycleCells, check membership via depsMap
        assert c in plan.resolved;
      }
      var p :| 0 <= p < |keys| && keys[p] == c;
      assert keys[m] in depsMap[c];
    }
  }

  values := map[];
  var idx := 0;
  while idx < |keys|
    invariant 0 <= idx <= |keys|
    invariant |values| <= idx
    invariant forall r :: r in values ==> r in cycleCells && values[r] == error(cycle)
    invariant forall m :: 0 <= m < idx && keys[m] in cycleCells ==> EnvGet(values, keys[m]) == error(cycle)
  {
    if keys[idx] in cycleCells {
      values := values[keys[idx] := error(cycle)];
    }
    idx := idx + 1;
  }

  var step := 0;
  while step < |order|
    invariant 0 <= step <= |order|
    invariant |values| <= |keys| + step
    invariant forall m :: 0 <= m < |keys| && keys[m] in cycleCells ==> EnvGet(values, keys[m]) == error(cycle)
    invariant forall r :: r in values ==> (r in cycleCells || exists j :: 0 <= j < step && order[j] == r)
    invariant forall j :: 0 <= j < step ==> EnvGet(values, order[j]) == evalContent(SheetGet(cells, order[j]), values)
  {
    var ref := order[step];
    var v := evalContent(SheetGet(cells, ref), values);
    var nextValues := values[ref := v];

    // Prove nextValues preserves fixed-point equation for all earlier j < step AND for step itself!
    forall j | 0 <= j <= step
      ensures EnvGet(nextValues, order[j]) == evalContent(SheetGet(cells, order[j]), nextValues)
    {
      var cj := order[j];
      forall d: CellRef | contentDependsOn(SheetGet(cells, cj), d)
        ensures EnvGet(values, d) == EnvGet(nextValues, d)
      {
        if d == ref {
          // Contradiction: if ref is a dependency of cj, then rank(ref) < j <= step == rank(ref)!
          if exists m :: 0 <= m < |keys| && keys[m] == ref {
            var m :| 0 <= m < |keys| && keys[m] == ref;
            assert ranks[ref] < j;
            assert ranks[ref] == step;
            assert false;
          }
        }
      }
      EvalContentFrameIndependence(SheetGet(cells, cj), values, nextValues);
      if j < step {
        assert order[j] != ref;
        assert EnvGet(nextValues, cj) == EnvGet(values, cj);
      } else {
        assert EnvGet(nextValues, ref) == v;
      }
    }

    values := nextValues;
    step := step + 1;
  }
}

// Fixed-Point Uniqueness: any two fixed-point solutions agreeing outside `keys`
// must agree on EVERY acyclic cell in `order`!
lemma FixedPointUniqueness(
  keys: SwiftArray<CellRef>,
  cells: SwiftMap<CellRef, CellContent>,
  order: SwiftArray<CellRef>,
  ranks: SwiftMap<CellRef, SwiftInt>,
  env1: SwiftMap<CellRef, CellValue>,
  env2: SwiftMap<CellRef, CellValue>
)
  requires IsTopologicalOrder(keys, cells, order, ranks)
  requires forall r: CellRef :: !(exists m :: 0 <= m < |keys| && keys[m] == r) ==> EnvGet(env1, r) == EnvGet(env2, r)
  requires forall i :: 0 <= i < |order| ==> EnvGet(env1, order[i]) == evalContent(SheetGet(cells, order[i]), env1)
  requires forall i :: 0 <= i < |order| ==> EnvGet(env2, order[i]) == evalContent(SheetGet(cells, order[i]), env2)
  ensures forall i :: 0 <= i < |order| ==> EnvGet(env1, order[i]) == EnvGet(env2, order[i])
{
  var k := 0;
  while k < |order|
    invariant 0 <= k <= |order|
    invariant forall j :: 0 <= j < k ==> EnvGet(env1, order[j]) == EnvGet(env2, order[j])
  {
    var c := order[k];
    forall d: CellRef | contentDependsOn(SheetGet(cells, c), d)
      ensures EnvGet(env1, d) == EnvGet(env2, d)
    {
      if exists m :: 0 <= m < |keys| && keys[m] == d {
        var m :| 0 <= m < |keys| && keys[m] == d;
        var idx := ranks[d];
        assert 0 <= idx < k && order[idx] == d;
      }
    }
    EvalContentFrameIndependence(SheetGet(cells, c), env1, env2);
    k := k + 1;
  }
}

// ============================================================================
// 6. Cycle Detection Completeness & Soundness
// ============================================================================

lemma DistinctKeysSubsetCard<T>(keys: seq<T>, s: set<T>)
  requires forall i, j :: 0 <= i < j < |keys| ==> keys[i] != keys[j]
  requires forall m :: 0 <= m < |keys| ==> keys[m] in s
  ensures |keys| <= |s|
{
  var seen: set<T> := {};
  var k := 0;
  while k < |keys|
    invariant 0 <= k <= |keys|
    invariant |seen| == k
    invariant seen <= s
    invariant forall q :: 0 <= q < k ==> keys[q] in seen
    invariant forall q :: k <= q < |keys| ==> !(keys[q] in seen)
  {
    seen := seen + {keys[k]};
    k := k + 1;
  }
  SetSubsetCardinality(seen, s);
}

lemma FindMinRankKey(keys: seq<CellRef>, subset: set<CellRef>, rankFn: CellRef -> nat)
  returns (bestIdx: int)
  requires exists m :: 0 <= m < |keys| && keys[m] in subset
  ensures 0 <= bestIdx < |keys| && keys[bestIdx] in subset
  ensures forall q :: 0 <= q < |keys| && keys[q] in subset ==> rankFn(keys[bestIdx]) <= rankFn(keys[q])
{
  bestIdx :| 0 <= bestIdx < |keys| && keys[bestIdx] in subset;
  var i := 0;
  while i < |keys|
    invariant 0 <= i <= |keys|
    invariant 0 <= bestIdx < |keys| && keys[bestIdx] in subset
    invariant forall q :: 0 <= q < i && keys[q] in subset ==> rankFn(keys[bestIdx]) <= rankFn(keys[q])
  {
    if keys[i] in subset && rankFn(keys[i]) < rankFn(keys[bestIdx]) {
      bestIdx := i;
    }
    i := i + 1;
  }
}

// If a spreadsheet graph admits ANY valid topological ranking f: CellRef -> nat
// (d in depsMap[c] ==> f(d) < f(c)), then computeTopologicalPlan produces
// ZERO cycle cells (100% complete — never flags an acyclic sheet as #CYCLE!).
method AcyclicGraphHasZeroCycleCells(
  keys: SwiftArray<CellRef>,
  depsMap: SwiftMap<CellRef, SwiftSet<CellRef>>,
  rankFn: CellRef -> nat
) returns (plan: EvaluationPlan)
  requires |keys| <= 256
  requires forall i, j :: 0 <= i < j < |keys| ==> keys[i] != keys[j]
  requires forall m :: 0 <= m < |keys| ==> keys[m] in depsMap
  requires forall m, d :: 0 <= m < |keys| && d in depsMap[keys[m]] ==>
    (exists q :: 0 <= q < |keys| && keys[q] == d) && rankFn(d) < rankFn(keys[m])
  ensures plan.cycleCells == {}
  ensures |plan.order| == |keys|
{
  plan := computeTopologicalPlan(keys, depsMap);
  if exists m :: 0 <= m < |keys| && keys[m] in plan.cycleCells {
    var bestIdx := FindMinRankKey(keys, plan.cycleCells, rankFn);
    assert !(depsMap[keys[bestIdx]] <= plan.resolved);
    ghost var badDep :| badDep in depsMap[keys[bestIdx]] && !(badDep in plan.resolved);
    ghost var depIdx :| 0 <= depIdx < |keys| && keys[depIdx] == badDep;
    assert badDep in plan.cycleCells;
    assert rankFn(badDep) < rankFn(keys[bestIdx]);
    assert rankFn(keys[bestIdx]) <= rankFn(badDep);
    assert false;
  }
  assert forall m :: 0 <= m < |keys| ==> keys[m] in plan.resolved;
  DistinctKeysSubsetCard(keys, plan.resolved);
  assert |plan.order| == |keys|;
  assert |plan.cycleCells| == 0;
  assert plan.cycleCells == {};
}

// ============================================================================
// 7. SheetModel: Lossless Undo / Redo Round-Trip
// ============================================================================

method UndoRedoLosslessRoundTrip(s0: SheetModel, ref: CellRef, content: CellContent)
  requires |s0.cells| < 256 && |s0.undoStack| < 64 && |s0.redoStack| < 63
  requires forall i :: 0 <= i < |s0.undoStack| ==> |s0.undoStack[i]| <= 9223372036854775807
  requires forall i :: 0 <= i < |s0.redoStack| ==> |s0.redoStack[i]| <= 9223372036854775807
  requires CellRef_isValid(ref)
{
  var s1 := SheetModel_setCell(s0, ref, content);
  var s2, didUndo := SheetModel_undo(s1);
  assert didUndo;
  assert s2.cells == s0.cells;
  var s3, didRedo := SheetModel_redo(s2);
  assert didRedo;
  assert s3.cells == s1.cells;
}
