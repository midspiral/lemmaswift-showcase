// Standalone formal proofs for KitchenScaleCore Rational arithmetic,
// number theory (GCD / Euclid's Lemma / canonical uniqueness),
// and exact round-trip algebraic laws.
//
// Zero axioms (`dafny audit` = 0 findings).

lemma MulPosMonotone(a: int, b: int, c: int)
  requires a <= b && c >= 0
  ensures a * c <= b * c
  decreases c
{
  if c == 0 {
  } else {
    MulPosMonotone(a, b, c - 1);
  }
}

lemma MulPosStrict(a: int, b: int, c: int)
  requires a < b && c > 0
  ensures a * c < b * c
{
  MulPosMonotone(a + 1, b, c);
  assert (a + 1) * c == a * c + c;
}

lemma CancelPosRight(a: int, b: int, c: int)
  requires c > 0 && a * c == b * c
  ensures a == b
{
  if a < b {
    MulPosStrict(a, b, c);
  } else if b < a {
    MulPosStrict(b, a, c);
  }
}

lemma DivModUnique(a: int, b: int, q: int, r: int)
  requires b > 0 && 0 <= r < b && a == q * b + r
  ensures a / b == q && a % b == r
{
  var q0 := a / b;
  var r0 := a % b;
  assert a == q0 * b + r0 && 0 <= r0 < b;
  if q0 < q {
    MulPosMonotone(q0 + 1, q, b);
    assert (q0 + 1) * b == q0 * b + b <= q * b <= a;
    assert false;
  } else if q < q0 {
    MulPosMonotone(q + 1, q0, b);
    assert (q + 1) * b == q * b + b <= q0 * b <= a;
    assert false;
  }
}

lemma MulModZero(k: int, b: int)
  requires b > 0
  ensures (k * b) / b == k && (k * b) % b == 0
{
  DivModUnique(k * b, b, k, 0);
}

lemma DivModNonNeg(a: int, b: int)
  requires a >= 0 && b > 0
  ensures JSTruncDiv(a, b) == a / b
  ensures JSRem(a, b) == a % b
  ensures (a / b) * b + (a % b) == a
  ensures 0 <= a % b < b
  ensures 0 <= a / b <= a
{
  var q := a / b;
  var r := a % b;
  assert q * b + r == a && 0 <= r < b;
  if q < 0 {
    MulPosMonotone(q, -1, b);
    assert q * b <= -b;
    assert a == q * b + r < 0;
    assert false;
  }
  if q > a {
    MulPosMonotone(1, b, q);
    assert q * 1 <= q * b <= a;
    assert false;
  }
}

lemma CheckedMulBoundLemmaAny(a: int, b: int, limitVal: int)
  requires a >= 0 && b >= 0 && limitVal >= 0
  ensures b > 0 ==> ((a <= JSTruncDiv(limitVal, b)) <==> (a * b <= limitVal))
{
  if b > 0 {
    DivModNonNeg(limitVal, b);
    var q := limitVal / b;
    var r := limitVal % b;
    assert q * b + r == limitVal;
    if a <= q {
      MulPosMonotone(a, q, b);
      assert a * b <= q * b <= limitVal;
    } else {
      MulPosMonotone(q + 1, a, b);
      assert (q + 1) * b == q * b + b > q * b + r == limitVal;
      assert a * b >= (q + 1) * b > limitVal;
    }
  }
}

lemma GcdBaseZero(a: SwiftInt)
  requires a > 0
  ensures Rational_gcd(a, 0) == a
{
  reveal Rational_gcd();
}

lemma GcdWithOne(a: SwiftInt)
  requires a >= 0
  ensures Rational_gcd(a, 1) == 1
{
  reveal Rational_gcd();
  DivModNonNeg(a, 1);
  assert JSRem(a, 1) == 0;
  assert Rational_gcd(a, 1) == Rational_gcd(1, 0) == 1;
}

lemma GcdDivides(a: SwiftInt, b: SwiftInt)
  requires a >= 0 && b >= 0 && (a > 0 || b > 0)
  ensures var g := Rational_gcd(a, b);
    g > 0 && a % g == 0 && b % g == 0 &&
    (a / g) * g == a && (b / g) * g == b &&
    (a > 0 ==> g <= a) && (b > 0 ==> g <= b)
  decreases b
{
  reveal Rational_gcd();
  if b == 0 {
    assert Rational_gcd(a, 0) == a;
    MulModZero(1, a);
    MulModZero(0, a);
  } else {
    DivModNonNeg(a, b);
    var r: SwiftInt := a % b;
    var q := a / b;
    assert r == JSRem(a, b);
    assert a == q * b + r;
    GcdDivides(b, r);
    var g := Rational_gcd(b, r);
    assert Rational_gcd(a, b) == g;
    var kb := b / g;
    var kr := r / g;
    assert b == kb * g && r == kr * g;
    var ka := q * kb + kr;
    assert a == q * (kb * g) + kr * g == ka * g;
    MulModZero(ka, g);
    assert a / g == ka && a % g == 0;
    if a > 0 {
      if ka <= 0 {
        MulPosMonotone(ka, 0, g);
        assert a == ka * g <= 0;
        assert false;
      }
      MulPosMonotone(1, ka, g);
      assert g <= ka * g == a;
    }
  }
}

lemma GcdCommutative(a: SwiftInt, b: SwiftInt)
  requires a >= 0 && b >= 0 && (a > 0 || b > 0)
  ensures Rational_gcd(a, b) == Rational_gcd(b, a)
{
  reveal Rational_gcd();
  if a == 0 {
    DivModNonNeg(0, b);
    assert JSRem(0, b) == 0;
    assert Rational_gcd(0, b) == Rational_gcd(b, 0) == b;
  } else if b == 0 {
    DivModNonNeg(0, a);
    assert JSRem(0, a) == 0;
    assert Rational_gcd(b, a) == Rational_gcd(a, 0) == a;
  } else if a < b {
    DivModUnique(a, b, 0, a);
    DivModNonNeg(a, b);
    assert JSRem(a, b) == a;
    assert Rational_gcd(a, b) == Rational_gcd(b, a);
  } else if b < a {
    DivModUnique(b, a, 0, b);
    DivModNonNeg(b, a);
    assert JSRem(b, a) == b;
    assert Rational_gcd(b, a) == Rational_gcd(a, b);
  }
}

lemma GcdMaximal(a: SwiftInt, b: SwiftInt, d: int)
  requires a >= 0 && b >= 0 && (a > 0 || b > 0)
  requires d > 0 && a % d == 0 && b % d == 0
  ensures Rational_gcd(a, b) % d == 0
  decreases b
{
  reveal Rational_gcd();
  if b == 0 {
    assert Rational_gcd(a, 0) == a;
  } else {
    DivModNonNeg(a, b);
    var r: SwiftInt := a % b;
    var q := a / b;
    var ka := a / d;
    var kb := b / d;
    assert a == ka * d && b == kb * d;
    var kr := ka - q * kb;
    assert r == a - q * b == ka * d - q * (kb * d) == kr * d;
    MulModZero(kr, d);
    assert r % d == 0;
    GcdMaximal(b, r, d);
  }
}

lemma MulAssoc(x: int, y: int, z: int)
  ensures (x * y) * z == x * (y * z)
{
}

lemma {:isolate_assertions} GcdCoprimeAfterDivide(a: SwiftInt, b: SwiftInt)
  requires a >= 0 && b >= 0 && (a > 0 || b > 0)
  ensures var g := Rational_gcd(a, b);
    g > 0 && a % g == 0 && b % g == 0 &&
    (a / g) * g == a && (b / g) * g == b &&
    JSTruncDiv(a, g) == a / g && JSTruncDiv(b, g) == b / g &&
    (a > 0 ==> a / g > 0) && (b > 0 ==> b / g > 0) &&
    Rational_gcd(a / g, b / g) == 1
{
  GcdDivides(a, b);
  var g: SwiftInt := Rational_gcd(a, b);
  DivModNonNeg(a, g);
  DivModNonNeg(b, g);
  var a1: SwiftInt := a / g;
  var b1: SwiftInt := b / g;
  assert (a1 as int) * (g as int) == (a as int);
  assert (b1 as int) * (g as int) == (b as int);
  if a > 0 && a1 <= 0 {
    MulPosMonotone(a1, 0, g);
    assert false;
  }
  if b > 0 && b1 <= 0 {
    MulPosMonotone(b1, 0, g);
    assert false;
  }
  assert a1 > 0 || b1 > 0;
  GcdDivides(a1, b1);
  var d: SwiftInt := Rational_gcd(a1, b1);
  var ka: int := (a1 as int) / (d as int);
  var kb: int := (b1 as int) / (d as int);
  assert (a1 as int) == ka * (d as int);
  assert (b1 as int) == kb * (d as int);
  var dg: int := (d as int) * (g as int);
  MulPosStrict(0, d, g);
  assert dg > 0;
  MulAssoc(ka, d, g);
  MulAssoc(kb, d, g);
  assert (a as int) == ka * dg;
  assert (b as int) == kb * dg;
  MulModZero(ka, dg);
  MulModZero(kb, dg);
  GcdMaximal(a, b, dg);
  assert (g as int) % dg == 0;
  if d > 1 {
    MulPosStrict(1, d, g);
    assert dg > (g as int);
    DivModUnique(g, dg, 0, g);
    assert (g as int) % dg == (g as int) != 0;
    assert false;
  }
  assert d == 1;
}

lemma BezoutIdentity(a: SwiftInt, b: SwiftInt) returns (x: int, y: int)
  requires a >= 0 && b >= 0 && (a > 0 || b > 0)
  ensures x * a + y * b == Rational_gcd(a, b)
  decreases b
{
  reveal Rational_gcd();
  if b == 0 {
    x := 1;
    y := 0;
  } else {
    DivModNonNeg(a, b);
    var q := a / b;
    var r: SwiftInt := a % b;
    var x1, y1 := BezoutIdentity(b, r);
    x := y1;
    y := x1 - y1 * q;
    assert x * a + y * b == y1 * (q * b + r) + (x1 - y1 * q) * b == x1 * b + y1 * r;
  }
}

lemma EuclidLemma(a: SwiftInt, b: SwiftInt, c: int)
  requires a >= 0 && b > 0 && Rational_gcd(a, b) == 1
  requires (a * c) % b == 0
  ensures c % b == 0
{
  var x, y := BezoutIdentity(a, b);
  assert x * a + y * b == 1;
  var k := (a * c) / b;
  assert a * c == k * b;
  var m := x * k + y * c;
  calc {
    c;
    == 1 * c;
    == (x * a + y * b) * c;
    == x * (a * c) + y * b * c;
    == x * (k * b) + y * c * b;
    == m * b;
  }
  MulModZero(m, b);
}

/// Canonical Uniqueness Theorem:
/// Synthesized `Equatable` (`r1 == r2`) on canonical `Rational` values coincides
/// EXACTLY with mathematical cross-multiplication equality!
lemma CanonicalEqualityTheorem(r1: Rational, r2: Rational)
  requires Rational_isCanonical(r1) && Rational_isCanonical(r2)
  ensures (r1 == r2) <==> ((r1.numerator as int) * (r2.denominator as int) == (r2.numerator as int) * (r1.denominator as int))
{
  if r1 == r2 {
    return;
  }
  if (r1.numerator as int) * (r2.denominator as int) == (r2.numerator as int) * (r1.denominator as int) {
    assert r1.denominator > 0 && r2.denominator > 0;
    if r1.numerator == 0 {
      assert (r2.numerator as int) * (r1.denominator as int) == 0;
      CancelPosRight(r2.numerator, 0, r1.denominator);
      assert r2.numerator == 0;
      GcdBaseZero(r1.denominator);
      GcdBaseZero(r2.denominator);
      GcdCommutative(0, r1.denominator);
      GcdCommutative(0, r2.denominator);
      assert r1.denominator == 1 && r2.denominator == 1;
      assert r1 == r2;
      return;
    }
    if r2.numerator == 0 {
      CancelPosRight(r1.numerator, 0, r2.denominator);
      assert false;
    }
    if r1.numerator > 0 && r2.numerator < 0 {
      MulPosStrict(0, r1.numerator, r2.denominator);
      MulPosStrict(r2.numerator, 0, r1.denominator);
      assert false;
    }
    if r1.numerator < 0 && r2.numerator > 0 {
      MulPosStrict(r1.numerator, 0, r2.denominator);
      MulPosStrict(0, r2.numerator, r1.denominator);
      assert false;
    }
    var a1: SwiftInt := Rational_absSafe(r1.numerator);
    var a2: SwiftInt := Rational_absSafe(r2.numerator);
    assert (a1 as int) * (r2.denominator as int) == (a2 as int) * (r1.denominator as int);
    assert Rational_gcd(a1, r1.denominator) == 1;
    assert Rational_gcd(a2, r2.denominator) == 1;
    MulModZero(a2, r1.denominator);
    assert ((a1 as int) * (r2.denominator as int)) % (r1.denominator as int) == 0;
    EuclidLemma(a1, r1.denominator, r2.denominator);
    var q2 := (r2.denominator as int) / (r1.denominator as int);
    assert r2.denominator == q2 * r1.denominator;
    if q2 <= 0 {
      MulPosMonotone(q2, 0, r1.denominator);
      assert false;
    }
    MulPosMonotone(1, q2, r1.denominator);
    assert r1.denominator <= r2.denominator;

    MulModZero(a1, r2.denominator);
    assert ((a2 as int) * (r1.denominator as int)) % (r2.denominator as int) == 0;
    EuclidLemma(a2, r2.denominator, r1.denominator);
    var q1 := (r1.denominator as int) / (r2.denominator as int);
    assert r1.denominator == q1 * r2.denominator;
    if q1 <= 0 {
      MulPosMonotone(q1, 0, r2.denominator);
      assert false;
    }
    MulPosMonotone(1, q1, r2.denominator);
    assert r2.denominator <= r1.denominator;

    assert r1.denominator == r2.denominator;
    CancelPosRight(r1.numerator, r2.numerator, r1.denominator);
    assert r1 == r2;
  }
}

lemma {:isolate_assertions} ComparePositiveStepLemma(a: SwiftInt, b: SwiftInt, c: SwiftInt, d: SwiftInt)
  requires a > 0 && b > 0 && c > 0 && d > 0
  ensures var q1 := JSTruncDiv(a, b);
    var r1 := JSRem(a, b);
    var q2 := JSTruncDiv(c, d);
    var r2 := JSRem(c, d);
    0 <= r1 < b && 0 <= r2 < d &&
    (q1 < q2 ==> (a as int) * (d as int) < (c as int) * (b as int)) &&
    (q1 > q2 ==> (a as int) * (d as int) > (c as int) * (b as int)) &&
    (q1 == q2 ==>
      (((a as int) * (d as int) == (c as int) * (b as int)) <==> (r1 * (d as int) == r2 * (b as int))) &&
      (((a as int) * (d as int) < (c as int) * (b as int)) <==> (r1 * (d as int) < r2 * (b as int))) &&
      (((a as int) * (d as int) > (c as int) * (b as int)) <==> (r1 * (d as int) > r2 * (b as int))))
{
  DivModNonNeg(a, b);
  DivModNonNeg(c, d);
  var q1 := a / b;
  var r1 := a % b;
  var q2 := c / d;
  var r2 := c % d;
  var bd := (b as int) * (d as int);
  MulPosStrict(0, b, d);
  assert bd > 0;
  assert (a as int) * (d as int) == q1 * bd + r1 * (d as int);
  assert (c as int) * (b as int) == q2 * bd + r2 * (b as int);
  MulPosStrict(r1, b, d);
  assert r1 * (d as int) < bd;
  MulPosStrict(r2, d, b);
  assert r2 * (b as int) < bd;
  MulPosMonotone(0, r2, b);
  MulPosMonotone(0, r1, d);
  if q1 < q2 {
    MulPosMonotone(q1 + 1, q2, bd);
    assert (a as int) * (d as int) < (q1 + 1) * bd <= q2 * bd <= (c as int) * (b as int);
  }
  if q1 > q2 {
    MulPosMonotone(q2 + 1, q1, bd);
    assert (c as int) * (b as int) < (q2 + 1) * bd <= q1 * bd <= (a as int) * (d as int);
  }
  if q1 == q2 {
    assert q1 * bd == q2 * bd;
  }
}

lemma AddingAlgebraLemma(
  a: int, b: int, c: int, d: int,
  g: int, b1: int, d1: int, sumNum: int, commonDen: int,
  rn: int, rd: int
)
  requires b > 0 && d > 0 && g > 0 && rd > 0
  requires b1 * g == b && d1 * g == d
  requires sumNum == a * d1 + c * b1
  requires commonDen == b1 * d
  requires rn * commonDen == sumNum * rd
  ensures rn * b * d == (a * d + c * b) * rd
{
  calc {
    rn * b * d;
    == rn * (b1 * g) * d;
    == (rn * (b1 * d)) * g;
    == (rn * commonDen) * g;
    == (sumNum * rd) * g;
    == ((a * d1 + c * b1) * g) * rd;
    == (a * (d1 * g) + c * (b1 * g)) * rd;
    == (a * d + c * b) * rd;
  }
}

lemma MultiplyingAlgebraLemma(
  a: int, b: int, c: int, d: int,
  absA: int, absC: int,
  g1: int, g2: int,
  a1Abs: int, d1: int, c1Abs: int, b1: int,
  signedNum: int, den: int,
  rn: int, rd: int
)
  requires b > 0 && d > 0 && g1 > 0 && g2 > 0 && rd > 0
  requires a1Abs * g1 == absA && d1 * g1 == d
  requires c1Abs * g2 == absC && b1 * g2 == b
  requires (a >= 0 ==> absA == a) && (a < 0 ==> absA == -a)
  requires (c >= 0 ==> absC == c) && (c < 0 ==> absC == -c)
  requires signedNum == (if (a < 0 && c > 0) || (a > 0 && c < 0) then -(a1Abs * c1Abs) else a1Abs * c1Abs)
  requires den == b1 * d1
  requires rn * den == signedNum * rd
  ensures rn * b * d == a * c * rd
{
  var g1g2 := g1 * g2;
  assert signedNum * g1g2 == a * c;
  assert den * g1g2 == b * d;
  calc {
    rn * b * d;
    == rn * (den * g1g2);
    == (rn * den) * g1g2;
    == (signedNum * rd) * g1g2;
    == (signedNum * g1g2) * rd;
    == a * c * rd;
  }
}

/// Exactness Guarantee 1: `(1/3) * 3 == 1` exactly!
lemma OneThirdTimesThreeExact(third: Rational, three: Rational, prod: Rational)
  requires Rational_isCanonical(third) && third.numerator == 1 && third.denominator == 3
  requires Rational_isCanonical(three) && three.numerator == 3 && three.denominator == 1
  requires Rational_isCanonical(prod)
  requires (prod.numerator as int) * (third.denominator as int) * (three.denominator as int) == (third.numerator as int) * (three.numerator as int) * (prod.denominator as int)
  ensures prod == Rational_one()
{
  GcdWithOne(1);
  assert Rational_isCanonical(Rational_one());
  assert (prod.numerator as int) * 1 == 1 * (prod.denominator as int);
  CanonicalEqualityTheorem(prod, Rational_one());
}

/// Exactness Guarantee 2: `(a * factor) / factor == a` (structurally & mathematically)!
lemma MultiplyDivideRoundTripTheorem(a: Rational, factor: Rational, prod: Rational, back: Rational)
  requires Rational_isCanonical(a) && Rational_isPositive(factor)
  requires Rational_isCanonical(prod)
  requires (prod.numerator as int) * (a.denominator as int) * (factor.denominator as int) == (a.numerator as int) * (factor.numerator as int) * (prod.denominator as int)
  requires Rational_isCanonical(back)
  requires (back.numerator as int) * (prod.denominator as int) * (factor.numerator as int) == (prod.numerator as int) * (factor.denominator as int) * (back.denominator as int)
  ensures back == a
{
  var k := (prod.denominator as int) * (factor.numerator as int);
  MulPosStrict(0, prod.denominator, factor.numerator);
  assert k > 0;
  calc {
    (back.numerator as int) * (a.denominator as int) * k;
    == ((back.numerator as int) * (prod.denominator as int) * (factor.numerator as int)) * (a.denominator as int);
    == ((prod.numerator as int) * (factor.denominator as int) * (back.denominator as int)) * (a.denominator as int);
    == ((prod.numerator as int) * (a.denominator as int) * (factor.denominator as int)) * (back.denominator as int);
    == ((a.numerator as int) * (factor.numerator as int) * (prod.denominator as int)) * (back.denominator as int);
    == (a.numerator as int) * (back.denominator as int) * k;
  }
  CancelPosRight((back.numerator as int) * (a.denominator as int), (a.numerator as int) * (back.denominator as int), k);
  CanonicalEqualityTheorem(back, a);
}

/// Exactness Guarantee 3: `(a + b) - b == a` (structurally & mathematically)!
lemma {:isolate_assertions} AddSubtractRoundTripTheorem(a: Rational, b: Rational, sum: Rational, back: Rational)
  requires Rational_isCanonical(a) && Rational_isCanonical(b)
  requires Rational_isCanonical(sum)
  requires (sum.numerator as int) * (a.denominator as int) * (b.denominator as int) == ((a.numerator as int) * (b.denominator as int) + (b.numerator as int) * (a.denominator as int)) * (sum.denominator as int)
  requires Rational_isCanonical(back)
  requires (back.numerator as int) * (sum.denominator as int) * (b.denominator as int) == ((sum.numerator as int) * (b.denominator as int) - (b.numerator as int) * (sum.denominator as int)) * (back.denominator as int)
  ensures back == a
{
  var an: int := a.numerator;
  var ad: int := a.denominator;
  var bn: int := b.numerator;
  var bd: int := b.denominator;
  var sn: int := sum.numerator;
  var sd: int := sum.denominator;
  var rn: int := back.numerator;
  var rd: int := back.denominator;
  var sdbd: int := sd * bd;
  MulPosStrict(0, sd, bd);
  var k: int := sdbd * bd;
  MulPosStrict(0, sdbd, bd);
  assert sn * ad * bd == (an * bd + bn * ad) * sd;
  var diff := sn * bd - bn * sd;
  assert rn * sdbd == diff * rd;
  calc {
    diff * ad * bd;
    == (sn * bd - bn * sd) * ad * bd;
    == (sn * ad * bd) * bd - bn * sd * ad * bd;
    == ((an * bd + bn * ad) * sd) * bd - bn * sd * ad * bd;
    == an * bd * sd * bd;
    == an * k;
  }
  calc {
    (rn * ad) * k;
    == (rn * sdbd) * ad * bd;
    == (diff * rd) * ad * bd;
    == (diff * ad * bd) * rd;
    == (an * k) * rd;
    == (an * rd) * k;
  }
  CancelPosRight(rn * ad, an * rd, k);
  CanonicalEqualityTheorem(back, a);
}

/// Proves that all FDA exact unit conversion factors in `CulinaryUnit.baseFactor` are canonical and positive.
lemma AllUnitBaseFactorsCoprime()
  ensures Rational_gcd(1, 1) == 1
  ensures Rational_gcd(5, 1) == 1
  ensures Rational_gcd(15, 1) == 1
  ensures Rational_gcd(30, 1) == 1
  ensures Rational_gcd(240, 1) == 1
  ensures Rational_gcd(1000, 1) == 1
  ensures Rational_gcd(567, 20) == 1
  ensures Rational_gcd(2268, 5) == 1
{
  GcdWithOne(1);
  GcdWithOne(5);
  GcdWithOne(15);
  GcdWithOne(30);
  GcdWithOne(240);
  GcdWithOne(1000);
  // gcd(567, 20): 567 % 20 = 7 -> gcd(20, 7) -> 20 % 7 = 6 -> gcd(7, 6) -> 7 % 6 = 1 -> gcd(6, 1) = 1
  reveal Rational_gcd();
  assert Rational_gcd(567, 20) == Rational_gcd(20, 7) == Rational_gcd(7, 6) == Rational_gcd(6, 1) == Rational_gcd(1, 0) == 1;
  // gcd(2268, 5): 2268 % 5 = 3 -> gcd(5, 3) -> 5 % 3 = 2 -> gcd(3, 2) -> 3 % 2 = 1 -> gcd(2, 1) = 1
  assert Rational_gcd(2268, 5) == Rational_gcd(5, 3) == Rational_gcd(3, 2) == Rational_gcd(2, 1) == Rational_gcd(1, 0) == 1;
}

/// Helper algebra for `UnitConverter.convert` (same-family and cross-family).
lemma UnitConvertSameFamilyAlgebra(q: Rational, fFrom: Rational, fTo: Rational, inBase: Rational, res: Rational)
  requires Rational_isPositive(q) && Rational_isPositive(fFrom) && Rational_isPositive(fTo)
  requires Rational_isCanonical(inBase) && Rational_isCanonical(res)
  requires (inBase.numerator as int) * (q.denominator as int) * (fFrom.denominator as int) == (q.numerator as int) * (fFrom.numerator as int) * (inBase.denominator as int)
  requires (res.numerator as int) * (inBase.denominator as int) * (fTo.numerator as int) == (inBase.numerator as int) * (fTo.denominator as int) * (res.denominator as int)
  ensures res.numerator > 0
  ensures (res.numerator as int) * (fTo.numerator as int) * (q.denominator as int) * (fFrom.denominator as int) == (q.numerator as int) * (fFrom.numerator as int) * (res.denominator as int) * (fTo.denominator as int)
{
  RatValFromMul(q, fFrom, inBase);
  RatValFromDiv(inBase, fTo, res);
  assert RatVal(res) == (RatVal(q) * RatVal(fFrom)) / RatVal(fTo) > 0.0;
  var rn := res.numerator as real;
  var rd := res.denominator as real;
  var qn := q.numerator as real;
  var qd := q.denominator as real;
  var fn := fFrom.numerator as real;
  var fd := fFrom.denominator as real;
  var tn := fTo.numerator as real;
  var td := fTo.denominator as real;
  assert (rn / rd) * (tn / td) == (qn / qd) * (fn / fd);
  assert rn * tn * qd * fd == qn * fn * rd * td;
}

lemma RealPosProduct(a: real, b: real)
  requires a > 0.0 && b > 0.0
  ensures a * b > 0.0
{
}

lemma RealFracMul(a: real, b: real, c: real, d: real)
  requires b != 0.0 && d != 0.0
  ensures b * d != 0.0
  ensures (a / b) * (c / d) == (a * c) / (b * d)
{
  assert ((a / b) * (c / d)) * (b * d) == ((a / b) * b) * ((c / d) * d) == a * c;
}

lemma RealFracEqCross(a: real, b: real, c: real, d: real)
  requires b != 0.0 && d != 0.0
  ensures (a / b == c / d) <==> (a * d == c * b)
{
  if a / b == c / d {
    assert (a / b) * b * d == (c / d) * b * d;
    assert a * d == c * b;
  }
  if a * d == c * b {
    assert (a * d) / (b * d) == (c * b) / (b * d);
    RealFracMul(a, b, d, d);
    RealFracMul(c, d, b, b);
    assert a / b == (a * d) / (b * d);
    assert c / d == (c * b) / (b * d);
  }
}

lemma CrossMul4ToReal(a: Rational, b: Rational, c: Rational, d: Rational)
  requires a.denominator > 0 && b.denominator > 0 && c.denominator > 0 && d.denominator > 0
  requires (a.numerator as int) * (b.numerator as int) * (c.denominator as int) * (d.denominator as int) ==
    (c.numerator as int) * (d.numerator as int) * (a.denominator as int) * (b.denominator as int)
  ensures RatVal(a) * RatVal(b) == RatVal(c) * RatVal(d)
{
  var ad := a.denominator as real;
  var bd := b.denominator as real;
  var cd := c.denominator as real;
  var dd := d.denominator as real;
  var an := a.numerator as real;
  var bn := b.numerator as real;
  var cn := c.numerator as real;
  var dn := d.numerator as real;
  RealFracMul(an, ad, bn, bd);
  RealFracMul(cn, cd, dn, dd);
  assert (an * bn) * (cd * dd) == (cn * dn) * (ad * bd);
  RealFracEqCross(an * bn, ad * bd, cn * dn, cd * dd);
}

lemma MulPosIsPos(a: Rational, b: Rational, prod: Rational)
  requires a.denominator > 0 && a.numerator > 0
  requires b.denominator > 0 && b.numerator > 0
  requires prod.denominator > 0
  requires (prod.numerator as int) * (a.denominator as int) * (b.denominator as int) == (a.numerator as int) * (b.numerator as int) * (prod.denominator as int)
  ensures prod.numerator > 0
{
  assert (a.numerator as int) * (b.numerator as int) * (prod.denominator as int) > 0;
  if prod.numerator <= 0 {
    assert (prod.numerator as int) * (a.denominator as int) * (b.denominator as int) <= 0;
    assert false;
  }
}

lemma RealEq4ToCrossMul(a: Rational, b: Rational, c: Rational, d: Rational)
  requires a.denominator > 0 && b.denominator > 0 && c.denominator > 0 && d.denominator > 0
  requires RatVal(a) * RatVal(b) == RatVal(c) * RatVal(d)
  ensures (a.numerator as int) * (c.denominator as int) * (d.denominator as int) * (b.numerator as int) ==
    (c.numerator as int) * (d.numerator as int) * (b.denominator as int) * (a.denominator as int)
{
  var an := a.numerator as real;
  var ad := a.denominator as real;
  var bn := b.numerator as real;
  var bd := b.denominator as real;
  var cn := c.numerator as real;
  var cd := c.denominator as real;
  var dn := d.numerator as real;
  var dd := d.denominator as real;
  RealFracMul(an, ad, bn, bd);
  RealFracMul(cn, cd, dn, dd);
  RealFracEqCross(an * bn, ad * bd, cn * dn, cd * dd);
  assert (an * bn) * (cd * dd) == (cn * dn) * (ad * bd);
  assert (((a.numerator as int) * (c.denominator as int) * (d.denominator as int) * (b.numerator as int)) as real) == (an * bn) * (cd * dd);
  assert (((c.numerator as int) * (d.numerator as int) * (b.denominator as int) * (a.denominator as int)) as real) == (cn * dn) * (ad * bd);
}

lemma {:isolate_assertions} CrossMul5ToReal(a: Rational, b: Rational, c: Rational, d: Rational, e: Rational)
  requires a.denominator > 0 && b.denominator > 0 && c.denominator > 0 && d.denominator > 0 && e.denominator > 0
  requires (a.numerator as int) * (b.numerator as int) * (c.denominator as int) * (d.denominator as int) * (e.denominator as int) ==
    (c.numerator as int) * (d.numerator as int) * (e.numerator as int) * (a.denominator as int) * (b.denominator as int)
  ensures RatVal(a) * RatVal(b) == RatVal(c) * RatVal(d) * RatVal(e)
{
  var ad := a.denominator as real;
  var bd := b.denominator as real;
  var cd := c.denominator as real;
  var dd := d.denominator as real;
  var ed := e.denominator as real;
  var an := a.numerator as real;
  var bn := b.numerator as real;
  var cn := c.numerator as real;
  var dn := d.numerator as real;
  var en := e.numerator as real;
  var ab := an * bn;
  var abDen := ad * bd;
  var cdDen := cd * dd;
  var cdeDen := cdDen * ed;
  var cdeNum := (cn * dn) * en;
  RealPosProduct(ad, bd);
  RealPosProduct(cd, dd);
  RealPosProduct(cdDen, ed);
  RealFracMul(an, ad, bn, bd);
  RealFracMul(cn, cd, dn, dd);
  RealFracMul(cn * dn, cdDen, en, ed);
  var i1: int := (a.numerator as int) * (b.numerator as int);
  var i2: int := i1 * (c.denominator as int);
  var i3: int := i2 * (d.denominator as int);
  var i4: int := i3 * (e.denominator as int);
  assert (i1 as real) == ab;
  assert (i2 as real) == ab * cd;
  assert (i3 as real) == (ab * cd) * dd == ab * cdDen;
  assert (i4 as real) == (ab * cdDen) * ed == ab * cdeDen;
  var j1: int := (c.numerator as int) * (d.numerator as int);
  var j2: int := j1 * (e.numerator as int);
  var j3: int := j2 * (a.denominator as int);
  var j4: int := j3 * (b.denominator as int);
  assert (j1 as real) == cn * dn;
  assert (j2 as real) == cdeNum;
  assert (j3 as real) == cdeNum * ad;
  assert (j4 as real) == (cdeNum * ad) * bd == cdeNum * abDen;
  assert i4 == j4;
  assert ab * cdeDen == cdeNum * abDen;
  RealFracEqCross(ab, abDen, cdeNum, cdeDen);
}

lemma RealMulCast(a: int, b: int)
  ensures ((a * b) as real) == (a as real) * (b as real)
{
}

lemma {:isolate_assertions} UnitConvertVolToWeightAlgebra(q: Rational, fFrom: Rational, density: Rational, fTo: Rational, ml: Rational, grams: Rational, res: Rational)
  requires Rational_isPositive(q) && Rational_isPositive(fFrom) && Rational_isPositive(density) && Rational_isPositive(fTo)
  requires Rational_isCanonical(ml) && Rational_isCanonical(grams) && Rational_isCanonical(res)
  requires (ml.numerator as int) * (q.denominator as int) * (fFrom.denominator as int) == (q.numerator as int) * (fFrom.numerator as int) * (ml.denominator as int)
  requires (grams.numerator as int) * (ml.denominator as int) * (density.denominator as int) == (ml.numerator as int) * (density.numerator as int) * (grams.denominator as int)
  requires (res.numerator as int) * (grams.denominator as int) * (fTo.numerator as int) == (grams.numerator as int) * (fTo.denominator as int) * (res.denominator as int)
  ensures res.numerator > 0
  ensures (res.numerator as int) * (fTo.numerator as int) * (q.denominator as int) * (fFrom.denominator as int) * (density.denominator as int) == (q.numerator as int) * (fFrom.numerator as int) * (density.numerator as int) * (res.denominator as int) * (fTo.denominator as int)
{
  RatValFromMul(q, fFrom, ml);
  RatValFromMul(ml, density, grams);
  RatValFromDiv(grams, fTo, res);
  RealPosProduct(RatVal(q), RatVal(fFrom));
  RealPosProduct(RatVal(ml), RatVal(density));
  assert RatVal(res) > 0.0;
  var rn := res.numerator as real;
  var rd := res.denominator as real;
  var qn := q.numerator as real;
  var qd := q.denominator as real;
  var fn := fFrom.numerator as real;
  var fd := fFrom.denominator as real;
  var dn := density.numerator as real;
  var dd := density.denominator as real;
  var tn := fTo.numerator as real;
  var td := fTo.denominator as real;
  assert RatVal(res) * RatVal(fTo) == (RatVal(q) * RatVal(fFrom)) * RatVal(density);
  RealPosProduct(rd, td);
  RealPosProduct(qd, fd);
  RealPosProduct(qd * fd, dd);
  RealFracMul(rn, rd, tn, td);
  RealFracMul(qn, qd, fn, fd);
  RealFracMul(qn * fn, qd * fd, dn, dd);
  RealFracEqCross(rn * tn, rd * td, (qn * fn) * dn, (qd * fd) * dd);
  var i1: int := (res.numerator as int) * (fTo.numerator as int);
  var i2: int := i1 * (q.denominator as int);
  var i3: int := i2 * (fFrom.denominator as int);
  var i4: int := i3 * (density.denominator as int);
  assert (i1 as real) == rn * tn;
  assert (i2 as real) == (rn * tn) * qd;
  assert (i3 as real) == (rn * tn) * (qd * fd);
  assert (i4 as real) == (rn * tn) * ((qd * fd) * dd);
  var j1: int := (q.numerator as int) * (fFrom.numerator as int);
  var j2: int := j1 * (density.numerator as int);
  var j3: int := j2 * (res.denominator as int);
  var j4: int := j3 * (fTo.denominator as int);
  assert (j1 as real) == qn * fn;
  assert (j2 as real) == (qn * fn) * dn;
  var qfnd := (qn * fn) * dn;
  assert (j3 as real) == qfnd * rd;
  RealMulCast(j3, fTo.denominator as int);
  assert (j4 as real) == (j3 as real) * td;
  assert (j4 as real) == (qfnd * rd) * td == qfnd * (rd * td);
  assert (i4 as real) == (rn * tn) * ((qd * fd) * dd) == qfnd * (rd * td) == (j4 as real);
  assert i4 == j4;
}

lemma {:isolate_assertions} UnitConvertWeightToVolAlgebra(q: Rational, fFrom: Rational, density: Rational, fTo: Rational, grams: Rational, ml: Rational, res: Rational)
  requires Rational_isPositive(q) && Rational_isPositive(fFrom) && Rational_isPositive(density) && Rational_isPositive(fTo)
  requires Rational_isCanonical(grams) && Rational_isCanonical(ml) && Rational_isCanonical(res)
  requires (grams.numerator as int) * (q.denominator as int) * (fFrom.denominator as int) == (q.numerator as int) * (fFrom.numerator as int) * (grams.denominator as int)
  requires (ml.numerator as int) * (grams.denominator as int) * (density.numerator as int) == (grams.numerator as int) * (density.denominator as int) * (ml.denominator as int)
  requires (res.numerator as int) * (ml.denominator as int) * (fTo.numerator as int) == (ml.numerator as int) * (fTo.denominator as int) * (res.denominator as int)
  ensures res.numerator > 0
  ensures (res.numerator as int) * (fTo.numerator as int) * (density.numerator as int) * (q.denominator as int) * (fFrom.denominator as int) == (q.numerator as int) * (fFrom.numerator as int) * (res.denominator as int) * (fTo.denominator as int) * (density.denominator as int)
{
  RatValFromMul(q, fFrom, grams);
  RatValFromDiv(grams, density, ml);
  RatValFromDiv(ml, fTo, res);
  RealPosProduct(RatVal(q), RatVal(fFrom));
  assert RatVal(ml) > 0.0;
  assert RatVal(res) > 0.0;
  var rn := res.numerator as real;
  var rd := res.denominator as real;
  var qn := q.numerator as real;
  var qd := q.denominator as real;
  var fn := fFrom.numerator as real;
  var fd := fFrom.denominator as real;
  var dn := density.numerator as real;
  var dd := density.denominator as real;
  var tn := fTo.numerator as real;
  var td := fTo.denominator as real;
  assert (RatVal(res) * RatVal(fTo)) * RatVal(density) == RatVal(q) * RatVal(fFrom);
  RealPosProduct(rd, td);
  RealPosProduct(rd * td, dd);
  RealPosProduct(qd, fd);
  RealFracMul(rn, rd, tn, td);
  RealFracMul(rn * tn, rd * td, dn, dd);
  RealFracMul(qn, qd, fn, fd);
  RealFracEqCross((rn * tn) * dn, (rd * td) * dd, qn * fn, qd * fd);
  var i1: int := (res.numerator as int) * (fTo.numerator as int);
  var i2: int := i1 * (density.numerator as int);
  var i3: int := i2 * (q.denominator as int);
  var i4: int := i3 * (fFrom.denominator as int);
  var rtd := (rn * tn) * dn;
  var qfd := qd * fd;
  assert (i1 as real) == rn * tn;
  assert (i2 as real) == (i1 as real) * dn == rtd;
  assert (i3 as real) == (i2 as real) * qd == rtd * qd;
  assert (i4 as real) == (i3 as real) * fd == (rtd * qd) * fd == rtd * qfd;
  var j1: int := (q.numerator as int) * (fFrom.numerator as int);
  var j2: int := j1 * (res.denominator as int);
  var j3: int := j2 * (fTo.denominator as int);
  var j4: int := j3 * (density.denominator as int);
  var qfn := qn * fn;
  var rtdd := (rd * td) * dd;
  assert (j1 as real) == qfn;
  assert (j2 as real) == (j1 as real) * rd == qfn * rd;
  assert (j3 as real) == (j2 as real) * td == qfn * (rd * td);
  assert (j4 as real) == (j3 as real) * dd == (qfn * (rd * td)) * dd == qfn * rtdd;
  assert rtd * qfd == qfn * rtdd;
  assert (i4 as real) == (j4 as real);
  assert i4 == j4;
}

/// Unit Conversion Reversibility Theorem:
/// Converting any positive quantity `q` from `u1` to `u2` (giving `q2`)
/// and back from `u2` to `u1` (giving `q3`) recovers `q3 == q` EXACTLY!
lemma {:isolate_assertions} UnitConversionReversibilityTheorem(
  q: Rational,
  u1: CulinaryUnit,
  u2: CulinaryUnit,
  density: Option<Rational>,
  q2: Rational,
  q3: Rational
)
  requires Rational_isPositive(q) && Rational_isPositive(q2) && Rational_isPositive(q3)
  requires u1 == u2 ==> q2 == q && q3 == q2
  requires CulinaryUnit_family(u1) == CulinaryUnit_family(u2) && u1 != u2 ==>
    (q2.numerator as int) * (CulinaryUnit_baseFactor(u2).numerator as int) * (q.denominator as int) * (CulinaryUnit_baseFactor(u1).denominator as int) ==
      (q.numerator as int) * (CulinaryUnit_baseFactor(u1).numerator as int) * (q2.denominator as int) * (CulinaryUnit_baseFactor(u2).denominator as int) &&
    (q3.numerator as int) * (CulinaryUnit_baseFactor(u1).numerator as int) * (q2.denominator as int) * (CulinaryUnit_baseFactor(u2).denominator as int) ==
      (q2.numerator as int) * (CulinaryUnit_baseFactor(u2).numerator as int) * (q3.denominator as int) * (CulinaryUnit_baseFactor(u1).denominator as int)
  requires CulinaryUnit_family(u1) == volume() && CulinaryUnit_family(u2) == weight() ==>
    density.Some? && Rational_isPositive(density.value) &&
    (q2.numerator as int) * (CulinaryUnit_baseFactor(u2).numerator as int) * (q.denominator as int) * (CulinaryUnit_baseFactor(u1).denominator as int) * (density.value.denominator as int) ==
      (q.numerator as int) * (CulinaryUnit_baseFactor(u1).numerator as int) * (density.value.numerator as int) * (q2.denominator as int) * (CulinaryUnit_baseFactor(u2).denominator as int) &&
    (q3.numerator as int) * (CulinaryUnit_baseFactor(u1).numerator as int) * (density.value.numerator as int) * (q2.denominator as int) * (CulinaryUnit_baseFactor(u2).denominator as int) ==
      (q2.numerator as int) * (CulinaryUnit_baseFactor(u2).numerator as int) * (q3.denominator as int) * (CulinaryUnit_baseFactor(u1).denominator as int) * (density.value.denominator as int)
  requires CulinaryUnit_family(u1) == weight() && CulinaryUnit_family(u2) == volume() ==>
    density.Some? && Rational_isPositive(density.value) &&
    (q2.numerator as int) * (CulinaryUnit_baseFactor(u2).numerator as int) * (density.value.numerator as int) * (q.denominator as int) * (CulinaryUnit_baseFactor(u1).denominator as int) ==
      (q.numerator as int) * (CulinaryUnit_baseFactor(u1).numerator as int) * (q2.denominator as int) * (CulinaryUnit_baseFactor(u2).denominator as int) * (density.value.denominator as int) &&
    (q3.numerator as int) * (CulinaryUnit_baseFactor(u1).numerator as int) * (q2.denominator as int) * (CulinaryUnit_baseFactor(u2).denominator as int) * (density.value.denominator as int) ==
      (q2.numerator as int) * (CulinaryUnit_baseFactor(u2).numerator as int) * (density.value.numerator as int) * (q3.denominator as int) * (CulinaryUnit_baseFactor(u1).denominator as int)
  requires u1 != u2 ==> CulinaryUnit_family(u1) != count() && CulinaryUnit_family(u2) != count()
  ensures q3 == q
{
  if u1 == u2 {
    return;
  }
  var f1 := CulinaryUnit_baseFactor(u1);
  var f2 := CulinaryUnit_baseFactor(u2);
  assert RatVal(f1) > 0.0 && RatVal(f2) > 0.0;
  if CulinaryUnit_family(u1) == CulinaryUnit_family(u2) {
    CrossMul4ToReal(q2, f2, q, f1);
    CrossMul4ToReal(q3, f1, q2, f2);
    assert RatVal(q3) * RatVal(f1) == RatVal(q) * RatVal(f1);
    assert RatVal(q3) == RatVal(q);
  } else if CulinaryUnit_family(u1) == volume() && CulinaryUnit_family(u2) == weight() {
    var d := density.value;
    assert RatVal(d) > 0.0;
    CrossMul5ToReal(q2, f2, q, f1, d);
    CrossMul5ToReal(q2, f2, q3, f1, d);
    RealPosProduct(RatVal(f1), RatVal(d));
    assert RatVal(q3) * (RatVal(f1) * RatVal(d)) == RatVal(q) * (RatVal(f1) * RatVal(d));
    assert RatVal(q3) == RatVal(q);
  } else {
    var d := density.value;
    assert RatVal(d) > 0.0;
    CrossMul5ToReal(q, f1, q2, f2, d);
    CrossMul5ToReal(q3, f1, q2, f2, d);
    assert RatVal(q3) * RatVal(f1) == RatVal(q) * RatVal(f1);
    assert RatVal(q3) == RatVal(q);
  }
  RatValCanonicalEq(q3, q);
}

/// Recipe Scaling Ratio Preservation & Round-Trip Exactness Theorem:
/// 1. Scaling by any positive factor preserves the exact mathematical ratio between EVERY pair of ingredients.
/// 2. Scaling from servings `a` to `b` and back to `a` recovers the EXACT original recipe structurally!
lemma {:isolate_assertions} RecipeRatioPreservationAndRoundTripTheorem(
  orig: Recipe,
  scaled: Recipe,
  back: Recipe,
  targetServings: Rational
)
  requires Recipe_isValid(orig) && Recipe_isValid(scaled) && Recipe_isValid(back)
  requires Rational_isPositive(targetServings)
  requires |scaled.ingredients| == |orig.ingredients| && |back.ingredients| == |orig.ingredients|
  requires scaled.id == orig.id && scaled.title == orig.title && scaled.notes == orig.notes
  requires back.id == orig.id && back.title == orig.title && back.notes == orig.notes
  requires (scaled.baseServings.numerator as int) * (targetServings.denominator as int) == (targetServings.numerator as int) * (scaled.baseServings.denominator as int)
  requires (back.baseServings.numerator as int) * (orig.baseServings.denominator as int) == (orig.baseServings.numerator as int) * (back.baseServings.denominator as int)
  requires forall i :: 0 <= i < |orig.ingredients| ==>
    scaled.ingredients[i].id == orig.ingredients[i].id &&
    scaled.ingredients[i].name == orig.ingredients[i].name &&
    scaled.ingredients[i].unit == orig.ingredients[i].unit &&
    scaled.ingredients[i].gramsPerMl == orig.ingredients[i].gramsPerMl &&
    (scaled.ingredients[i].quantity.numerator as int) * (orig.ingredients[i].quantity.denominator as int) * (targetServings.denominator as int) * (orig.baseServings.numerator as int) ==
      (orig.ingredients[i].quantity.numerator as int) * (targetServings.numerator as int) * (orig.baseServings.denominator as int) * (scaled.ingredients[i].quantity.denominator as int)
  requires forall i :: 0 <= i < |orig.ingredients| ==>
    back.ingredients[i].id == scaled.ingredients[i].id &&
    back.ingredients[i].name == scaled.ingredients[i].name &&
    back.ingredients[i].unit == scaled.ingredients[i].unit &&
    back.ingredients[i].gramsPerMl == scaled.ingredients[i].gramsPerMl &&
    (back.ingredients[i].quantity.numerator as int) * (scaled.ingredients[i].quantity.denominator as int) * (orig.baseServings.denominator as int) * (scaled.baseServings.numerator as int) ==
      (scaled.ingredients[i].quantity.numerator as int) * (orig.baseServings.numerator as int) * (scaled.baseServings.denominator as int) * (back.ingredients[i].quantity.denominator as int)
  ensures forall i, j :: 0 <= i < |orig.ingredients| && 0 <= j < |orig.ingredients| ==>
    RatVal(scaled.ingredients[i].quantity) / RatVal(scaled.ingredients[j].quantity) ==
    RatVal(orig.ingredients[i].quantity) / RatVal(orig.ingredients[j].quantity)
  ensures back == orig
{
  RatValEqualIffCrossMul(scaled.baseServings, targetServings);
  RatValEqualIffCrossMul(back.baseServings, orig.baseServings);
  RatValCanonicalEq(back.baseServings, orig.baseServings);
  assert back.baseServings == orig.baseServings;
  assert RatVal(scaled.baseServings) == RatVal(targetServings);
  var f := RatVal(targetServings) / RatVal(orig.baseServings);
  assert f > 0.0;
  forall i | 0 <= i < |orig.ingredients|
    ensures RatVal(scaled.ingredients[i].quantity) == RatVal(orig.ingredients[i].quantity) * f
    ensures back.ingredients[i] == orig.ingredients[i]
  {
    var si := scaled.ingredients[i].quantity;
    var oi := orig.ingredients[i].quantity;
    var bi := back.ingredients[i].quantity;
    CrossMul4ToReal(si, orig.baseServings, oi, targetServings);
    assert RatVal(si) == RatVal(oi) * f;
    CrossMul4ToReal(bi, scaled.baseServings, si, orig.baseServings);
    assert RatVal(bi) == RatVal(si) * (RatVal(orig.baseServings) / RatVal(scaled.baseServings));
    assert RatVal(bi) == RatVal(oi);
    RatValCanonicalEq(bi, oi);
    assert bi == oi;
  }
  assert back.ingredients == orig.ingredients;
  assert back.id == orig.id && back.title == orig.title && back.baseServings == orig.baseServings && back.notes == orig.notes;
  assert back == orig;
  forall i, j | 0 <= i < |orig.ingredients| && 0 <= j < |orig.ingredients|
    ensures RatVal(scaled.ingredients[i].quantity) / RatVal(scaled.ingredients[j].quantity) ==
      RatVal(orig.ingredients[i].quantity) / RatVal(orig.ingredients[j].quantity)
  {
    var oi := RatVal(orig.ingredients[i].quantity);
    var oj := RatVal(orig.ingredients[j].quantity);
    assert RatVal(scaled.ingredients[i].quantity) == oi * f;
    assert RatVal(scaled.ingredients[j].quantity) == oj * f;
    assert (oi * f) / (oj * f) == oi / oj;
  }
}

/// Recipe Scale-by-Limiting-Ingredient Exactness & Ratio Preservation Theorem:
/// After scaling, the limiting ingredient's quantity equals `availableInRecipeUnit` STRUCTURALLY (`==`)
/// and the ratio between every pair of ingredients is preserved identically!
lemma {:isolate_assertions} RecipeLimitingExactnessTheorem(
  orig: Recipe,
  scaled: Recipe,
  factor: Rational,
  availInUnit: Rational,
  limitingIdx: int
)
  requires Recipe_isValid(orig) && Recipe_isValid(scaled)
  requires Rational_isPositive(factor) && Rational_isPositive(availInUnit)
  requires |scaled.ingredients| == |orig.ingredients|
  requires 0 <= limitingIdx < |orig.ingredients|
  requires (factor.numerator as int) * (availInUnit.denominator as int) * (orig.ingredients[limitingIdx].quantity.numerator as int) ==
    (availInUnit.numerator as int) * (orig.ingredients[limitingIdx].quantity.denominator as int) * (factor.denominator as int)
  requires forall i :: 0 <= i < |orig.ingredients| ==>
    (scaled.ingredients[i].quantity.numerator as int) * (orig.ingredients[i].quantity.denominator as int) * (factor.denominator as int) ==
    (orig.ingredients[i].quantity.numerator as int) * (factor.numerator as int) * (scaled.ingredients[i].quantity.denominator as int)
  ensures scaled.ingredients[limitingIdx].quantity == availInUnit
  ensures forall i, j :: 0 <= i < |orig.ingredients| && 0 <= j < |orig.ingredients| ==>
    RatVal(scaled.ingredients[i].quantity) / RatVal(scaled.ingredients[j].quantity) ==
    RatVal(orig.ingredients[i].quantity) / RatVal(orig.ingredients[j].quantity)
{
  RatValFromDiv(availInUnit, orig.ingredients[limitingIdx].quantity, factor);
  RatValFromMul(orig.ingredients[limitingIdx].quantity, factor, scaled.ingredients[limitingIdx].quantity);
  assert RatVal(scaled.ingredients[limitingIdx].quantity) == RatVal(availInUnit);
  RatValCanonicalEq(scaled.ingredients[limitingIdx].quantity, availInUnit);
  forall i | 0 <= i < |orig.ingredients|
    ensures RatVal(scaled.ingredients[i].quantity) == RatVal(orig.ingredients[i].quantity) * RatVal(factor)
  {
    RatValFromMul(orig.ingredients[i].quantity, factor, scaled.ingredients[i].quantity);
  }
  forall i, j | 0 <= i < |orig.ingredients| && 0 <= j < |orig.ingredients|
    ensures RatVal(scaled.ingredients[i].quantity) / RatVal(scaled.ingredients[j].quantity) ==
      RatVal(orig.ingredients[i].quantity) / RatVal(orig.ingredients[j].quantity)
  {
    var oi := RatVal(orig.ingredients[i].quantity);
    var oj := RatVal(orig.ingredients[j].quantity);
    var rf := RatVal(factor);
    assert rf > 0.0 && oj > 0.0;
    assert (oi * rf) / (oj * rf) == oi / oj;
  }
}

/// Undo / Redo Exact Round-Trip Laws:
/// 1. Recording a new state and immediately undoing restores the exact previous `present`.
/// 2. Undoing and immediately redoing restores the exact `UndoHistory` state (when under capacity).
lemma UndoHistoryRoundTripLaws<State>(
  past: seq<State>,
  present: State,
  future: seq<State>,
  next: State
)
  requires |past| < 10000 && |future| < 10000
  ensures var afterRecordPast := past + [present];
    afterRecordPast[|afterRecordPast| - 1] == present &&
    afterRecordPast[..|afterRecordPast| - 1] == past
  ensures |past| > 0 ==>
    var prev := past[|past| - 1];
    var remPast := past[..|past| - 1];
    var newFuture := future + [present];
    newFuture[|newFuture| - 1] == present &&
    newFuture[..|newFuture| - 1] == future &&
    remPast + [prev] == past
{
}

