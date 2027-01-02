// Standalone formal proofs for KitchenScaleCore Baker's Math (Module 2):
// - Exact mathematical `real` interpretation of canonical `Rational` values
// - Starter decomposition identity (`levainFlour + levainWater == levain`, `levainWater / levainFlour == starterHydration`)
// - Exact weight conservation (`sum(addedFlours) + addedWater + levain + salt + enrichment == totalDoughWeight`)
// - Exact true hydration identity (`(addedWater + levainWater) / (sum(addedFlours) + levainFlour) == targetHydration`)
// - Exact Mode 1 <-> Mode 2 consistency & round-trip structural equality
// - Impossible formula rejection (non-negative added flour & water)
//
// Zero axioms (`dafny audit` = 0 findings).

ghost function RatVal(r: Rational): real
  requires r.denominator > 0
{
  (r.numerator as real) / (r.denominator as real)
}

lemma RatValEqualIffCrossMul(r1: Rational, r2: Rational)
  requires r1.denominator > 0 && r2.denominator > 0
  ensures (RatVal(r1) == RatVal(r2)) <==> ((r1.numerator as int) * (r2.denominator as int) == (r2.numerator as int) * (r1.denominator as int))
{
  var n1 := r1.numerator as real;
  var d1 := r1.denominator as real;
  var n2 := r2.numerator as real;
  var d2 := r2.denominator as real;
  assert d1 > 0.0 && d2 > 0.0;
  if RatVal(r1) == RatVal(r2) {
    assert (n1 / d1) * d1 * d2 == (n2 / d2) * d1 * d2;
    assert n1 * d2 == n2 * d1;
  }
  if (r1.numerator as int) * (r2.denominator as int) == (r2.numerator as int) * (r1.denominator as int) {
    assert n1 * d2 == n2 * d1;
    assert (n1 * d2) / (d1 * d2) == (n2 * d1) / (d1 * d2);
    assert n1 / d1 == n2 / d2;
  }
}

lemma RatValCanonicalEq(r1: Rational, r2: Rational)
  requires Rational_isCanonical(r1) && Rational_isCanonical(r2)
  ensures (r1 == r2) <==> (RatVal(r1) == RatVal(r2))
{
  CanonicalEqualityTheorem(r1, r2);
  RatValEqualIffCrossMul(r1, r2);
}

lemma RatValFromAdd(a: Rational, b: Rational, r: Rational)
  requires a.denominator > 0 && b.denominator > 0 && r.denominator > 0
  requires (r.numerator as int) * (a.denominator as int) * (b.denominator as int) == ((a.numerator as int) * (b.denominator as int) + (b.numerator as int) * (a.denominator as int)) * (r.denominator as int)
  ensures RatVal(r) == RatVal(a) + RatVal(b)
{
  var an := a.numerator as real;
  var ad := a.denominator as real;
  var bn := b.numerator as real;
  var bd := b.denominator as real;
  var rn := r.numerator as real;
  var rd := r.denominator as real;
  assert rn * ad * bd == (an * bd + bn * ad) * rd;
  assert (rn * ad * bd) / (ad * bd * rd) == ((an * bd + bn * ad) * rd) / (ad * bd * rd);
  assert rn / rd == an / ad + bn / bd;
}

lemma RatValFromSub(a: Rational, b: Rational, r: Rational)
  requires a.denominator > 0 && b.denominator > 0 && r.denominator > 0
  requires (r.numerator as int) * (a.denominator as int) * (b.denominator as int) == ((a.numerator as int) * (b.denominator as int) - (b.numerator as int) * (a.denominator as int)) * (r.denominator as int)
  ensures RatVal(r) == RatVal(a) - RatVal(b)
{
  var an := a.numerator as real;
  var ad := a.denominator as real;
  var bn := b.numerator as real;
  var bd := b.denominator as real;
  var rn := r.numerator as real;
  var rd := r.denominator as real;
  assert rn * ad * bd == (an * bd - bn * ad) * rd;
  assert (rn * ad * bd) / (ad * bd * rd) == ((an * bd - bn * ad) * rd) / (ad * bd * rd);
  assert rn / rd == an / ad - bn / bd;
}

lemma RatValFromMul(a: Rational, b: Rational, r: Rational)
  requires a.denominator > 0 && b.denominator > 0 && r.denominator > 0
  requires (r.numerator as int) * (a.denominator as int) * (b.denominator as int) == (a.numerator as int) * (b.numerator as int) * (r.denominator as int)
  ensures RatVal(r) == RatVal(a) * RatVal(b)
{
  var an := a.numerator as real;
  var ad := a.denominator as real;
  var bn := b.numerator as real;
  var bd := b.denominator as real;
  var rn := r.numerator as real;
  var rd := r.denominator as real;
  assert rn * ad * bd == an * bn * rd;
  assert (rn * ad * bd) / (ad * bd * rd) == (an * bn * rd) / (ad * bd * rd);
  assert rn / rd == (an / ad) * (bn / bd);
}

lemma RatValFromDiv(a: Rational, b: Rational, r: Rational)
  requires a.denominator > 0 && b.denominator > 0 && b.numerator != 0 && r.denominator > 0
  requires (r.numerator as int) * (a.denominator as int) * (b.numerator as int) == (a.numerator as int) * (b.denominator as int) * (r.denominator as int)
  ensures RatVal(r) == RatVal(a) / RatVal(b)
{
  var an := a.numerator as real;
  var ad := a.denominator as real;
  var bn := b.numerator as real;
  var bd := b.denominator as real;
  var rn := r.numerator as real;
  var rd := r.denominator as real;
  assert rn * ad * bn == an * bd * rd;
  assert (rn / rd) * (bn / bd) == an / ad;
  assert bn / bd != 0.0;
  assert rn / rd == (an / ad) / (bn / bd);
}

lemma RatValToCrossMul(a: Rational, b: Rational)
  requires a.denominator > 0 && b.denominator > 0
  requires RatVal(a) == RatVal(b)
  ensures (a.numerator as int) * (b.denominator as int) == (b.numerator as int) * (a.denominator as int)
{
  RatValEqualIffCrossMul(a, b);
}

/// Fast, timeout-free algebraic identity for the Baker's total dough multiplier `1 + h + s + e`.
lemma BakersMultiplierIdentity(h: Rational, s: Rational, e: Rational)
  requires h.denominator > 0 && s.denominator > 0 && e.denominator > 0
  requires h.numerator > 0 && s.numerator >= 0 && e.numerator >= 0
  ensures var hd := h.denominator as real;
    var sd := s.denominator as real;
    var ed := e.denominator as real;
    var multDen := (hd * sd) * ed;
    var multNum := (hd * sd) * ed + ((h.numerator as real) * sd) * ed + ((s.numerator as real) * hd) * ed + ((e.numerator as real) * hd) * sd;
    multDen != 0.0 &&
    multDen > 0.0 &&
    1.0 + RatVal(h) + RatVal(s) + RatVal(e) > 1.0 &&
    1.0 + RatVal(h) + RatVal(s) + RatVal(e) == multNum / multDen
{
  var hd := h.denominator as real;
  var sd := s.denominator as real;
  var ed := e.denominator as real;
  var hn := h.numerator as real;
  var sn := s.numerator as real;
  var en := e.numerator as real;
  assert hd > 0.0 && sd > 0.0 && ed > 0.0;
  assert hn > 0.0 && sn >= 0.0 && en >= 0.0;
  assert RatVal(h) > 0.0 && RatVal(s) >= 0.0 && RatVal(e) >= 0.0;
  var hdsd := hd * sd;
  RealPosProduct(hd, sd);
  var multDen := hdsd * ed;
  RealPosProduct(hdsd, ed);
  var t0 := hdsd * ed;
  var t1 := (hn * sd) * ed;
  var t2 := (sn * hd) * ed;
  var t3 := (en * hd) * sd;
  var multNum := t0 + t1 + t2 + t3;
  assert t0 / multDen == 1.0;
  RealPosProduct(sd, ed);
  RealFracMul(hn, hd, sd * ed, sd * ed);
  assert t1 == hn * (sd * ed) && multDen == hd * (sd * ed) && (sd * ed) / (sd * ed) == 1.0;
  assert t1 / multDen == hn / hd;
  RealPosProduct(hd, ed);
  RealFracMul(sn, sd, hd * ed, hd * ed);
  assert t2 == sn * (hd * ed) && multDen == sd * (hd * ed) && (hd * ed) / (hd * ed) == 1.0;
  assert t2 / multDen == sn / sd;
  RealFracMul(en, ed, hdsd, hdsd);
  assert hdsd > 0.0 && t3 == en * hdsd && multDen == ed * hdsd && hdsd / hdsd == 1.0;
  assert t3 / multDen == en / ed;
  assert multNum / multDen == t0 / multDen + t1 / multDen + t2 / multDen + t3 / multDen;
}

lemma RealFracAdd(a: real, b: real, c: real, d: real)
  requires b != 0.0 && d != 0.0
  ensures b * d != 0.0
  ensures a / b + c / d == (a * d + c * b) / (b * d)
{
  RealFracMul(a, b, d, d);
  RealFracMul(c, d, b, b);
  assert d / d == 1.0 && b / b == 1.0;
  assert a / b == (a * d) / (b * d);
  assert c / d == (c * b) / (b * d);
  assert (a * d) / (b * d) + (c * b) / (b * d) == (a * d + c * b) / (b * d);
}

lemma IntMul3AsReal(a: int, b: int, c: int)
  ensures (((a * b) * c) as real) == ((a as real) * (b as real)) * (c as real)
  ensures (((a * b) * c) as real) == (a as real) * ((b as real) * (c as real))
{
  var ab := a * b;
  assert (ab as real) == (a as real) * (b as real);
  assert ((ab * c) as real) == (ab as real) * (c as real);
}

lemma LevainSumReal(f: Rational, w: Rational, l: Rational)
  requires f.denominator > 0 && w.denominator > 0 && l.denominator > 0
  requires (f.numerator as int) * (w.denominator as int) * (l.denominator as int) + (w.numerator as int) * (f.denominator as int) * (l.denominator as int) == (l.numerator as int) * (f.denominator as int) * (w.denominator as int)
  ensures RatVal(f) + RatVal(w) == RatVal(l)
{
  var fn := f.numerator as real;
  var fd := f.denominator as real;
  var wn := w.numerator as real;
  var wd := w.denominator as real;
  var ln := l.numerator as real;
  var ld := l.denominator as real;
  RealPosProduct(fd, wd);
  RealFracAdd(fn, fd, wn, wd);
  IntMul3AsReal(f.numerator as int, w.denominator as int, l.denominator as int);
  IntMul3AsReal(w.numerator as int, f.denominator as int, l.denominator as int);
  IntMul3AsReal(l.numerator as int, f.denominator as int, w.denominator as int);
  var t1: int := ((f.numerator as int) * (w.denominator as int)) * (l.denominator as int);
  var t2: int := ((w.numerator as int) * (f.denominator as int)) * (l.denominator as int);
  var t3: int := ((l.numerator as int) * (f.denominator as int)) * (w.denominator as int);
  assert t1 + t2 == t3;
  assert (t1 as real) == (fn * wd) * ld;
  assert (t2 as real) == (wn * fd) * ld;
  assert (t3 as real) == ln * (fd * wd);
  assert (fn * wd + wn * fd) * ld == ln * (fd * wd);
  RealFracEqCross(fn * wd + wn * fd, fd * wd, ln, ld);
}

lemma {:isolate_assertions} MultiplierPositiveHelper(
  one: Rational,
  h: Rational,
  s: Rational,
  e: Rational,
  m1: Rational,
  m2: Rational,
  totalMult: Rational
)
  requires one.numerator == 1 && one.denominator == 1
  requires h.denominator > 0 && h.numerator > 0
  requires s.denominator > 0 && s.numerator >= 0
  requires e.denominator > 0 && e.numerator >= 0
  requires m1.denominator > 0 && m2.denominator > 0 && totalMult.denominator > 0
  requires (m1.numerator as int) * (one.denominator as int) * (h.denominator as int) == ((one.numerator as int) * (h.denominator as int) + (h.numerator as int) * (one.denominator as int)) * (m1.denominator as int)
  requires (m2.numerator as int) * (m1.denominator as int) * (s.denominator as int) == ((m1.numerator as int) * (s.denominator as int) + (s.numerator as int) * (m1.denominator as int)) * (m2.denominator as int)
  requires (totalMult.numerator as int) * (m2.denominator as int) * (e.denominator as int) == ((m2.numerator as int) * (e.denominator as int) + (e.numerator as int) * (m2.denominator as int)) * (totalMult.denominator as int)
  ensures totalMult.numerator > 0
{
  RatValFromAdd(one, h, m1);
  RatValFromAdd(m1, s, m2);
  RatValFromAdd(m2, e, totalMult);
  assert RatVal(one) == 1.0 && RatVal(h) > 0.0 && RatVal(s) >= 0.0 && RatVal(e) >= 0.0;
  assert RatVal(totalMult) > 1.0;
  if totalMult.numerator <= 0 {
    assert RatVal(totalMult) <= 0.0;
    assert false;
  }
}

lemma MulNonZeroImpliesSecondPos(a: Rational, b: Rational, prod: Rational)
  requires a.denominator > 0 && a.numerator > 0
  requires b.denominator > 0 && b.numerator >= 0
  requires prod.denominator > 0 && prod.numerator != 0
  requires (prod.numerator as int) * (a.denominator as int) * (b.denominator as int) == (a.numerator as int) * (b.numerator as int) * (prod.denominator as int)
  ensures b.numerator > 0 && prod.numerator > 0
{
  if b.numerator == 0 {
    assert (a.numerator as int) * (b.numerator as int) * (prod.denominator as int) == 0;
    assert (prod.numerator as int) * (a.denominator as int) * (b.denominator as int) != 0;
    assert false;
  }
  assert (a.numerator as int) * (b.numerator as int) * (prod.denominator as int) > 0;
  if prod.numerator < 0 {
    assert (prod.numerator as int) * (a.denominator as int) * (b.denominator as int) < 0;
    assert false;
  }
}

lemma OnePlusPosIsPos(one: Rational, x: Rational, res: Rational)
  requires one.numerator == 1 && one.denominator == 1
  requires x.denominator > 0 && x.numerator > 0
  requires res.denominator > 0
  requires (res.numerator as int) * (one.denominator as int) * (x.denominator as int) == ((one.numerator as int) * (x.denominator as int) + (x.numerator as int) * (one.denominator as int)) * (res.denominator as int)
  ensures res.numerator > 0
{
  assert (one.numerator as int) * (x.denominator as int) + (x.numerator as int) * (one.denominator as int) > 0;
  if res.numerator <= 0 {
    assert (res.numerator as int) * (one.denominator as int) * (x.denominator as int) <= 0;
    assert false;
  }
}

lemma MulNonNegIsNonNeg(a: Rational, b: Rational, prod: Rational)
  requires a.denominator > 0 && a.numerator >= 0
  requires b.denominator > 0 && b.numerator >= 0
  requires prod.denominator > 0
  requires (prod.numerator as int) * (a.denominator as int) * (b.denominator as int) == (a.numerator as int) * (b.numerator as int) * (prod.denominator as int)
  ensures prod.numerator >= 0
{
  if prod.numerator < 0 {
    assert (prod.numerator as int) * (a.denominator as int) * (b.denominator as int) < 0;
    assert (a.numerator as int) * (b.numerator as int) * (prod.denominator as int) >= 0;
    assert false;
  }
}

lemma {:isolate_assertions} BakersDoughWeightCrossMulEquiv(
  totalFlour: Rational,
  doughWeight: Rational,
  h: Rational,
  s: Rational,
  e: Rational
)
  requires totalFlour.denominator > 0 && doughWeight.denominator > 0
  requires h.denominator > 0 && s.denominator > 0 && e.denominator > 0
  requires h.numerator > 0 && s.numerator >= 0 && e.numerator >= 0
  ensures (RatVal(doughWeight) == RatVal(totalFlour) * (1.0 + RatVal(h) + RatVal(s) + RatVal(e))) <==>
    ((doughWeight.numerator as int) * (totalFlour.denominator as int) * (h.denominator as int) * (s.denominator as int) * (e.denominator as int) ==
     (totalFlour.numerator as int) * ((h.denominator as int) * (s.denominator as int) * (e.denominator as int) + (h.numerator as int) * (s.denominator as int) * (e.denominator as int) + (s.numerator as int) * (h.denominator as int) * (e.denominator as int) + (e.numerator as int) * (h.denominator as int) * (s.denominator as int)) * (doughWeight.denominator as int))
{
  BakersMultiplierIdentity(h, s, e);
  var hd := h.denominator as real;
  var sd := s.denominator as real;
  var ed := e.denominator as real;
  var multDen := (hd * sd) * ed;
  var multNum := (hd * sd) * ed + ((h.numerator as real) * sd) * ed + ((s.numerator as real) * hd) * ed + ((e.numerator as real) * hd) * sd;
  var fd := totalFlour.denominator as real;
  var wd := doughWeight.denominator as real;
  var fn := totalFlour.numerator as real;
  var wn := doughWeight.numerator as real;
  RealFracMul(fn, fd, multNum, multDen);
  RealFracEqCross(wn, wd, fn * multNum, fd * multDen);
  assert multNum == (((h.denominator as int) * (s.denominator as int) * (e.denominator as int) + (h.numerator as int) * (s.denominator as int) * (e.denominator as int) + (s.numerator as int) * (h.denominator as int) * (e.denominator as int) + (e.numerator as int) * (h.denominator as int) * (s.denominator as int)) as real);
  assert wn * (fd * multDen) == (((doughWeight.numerator as int) * (totalFlour.denominator as int) * (h.denominator as int) * (s.denominator as int) * (e.denominator as int)) as real);
  assert (fn * multNum) * wd == (((totalFlour.numerator as int) * ((h.denominator as int) * (s.denominator as int) * (e.denominator as int) + (h.numerator as int) * (s.denominator as int) * (e.denominator as int) + (s.numerator as int) * (h.denominator as int) * (e.denominator as int) + (e.numerator as int) * (h.denominator as int) * (s.denominator as int)) * (doughWeight.denominator as int)) as real);
}

ghost function SumFlourSharesReal(blend: seq<FlourComponent>): real
  requires forall i :: 0 <= i < |blend| ==> blend[i].share.denominator > 0
  decreases |blend|
{
  if |blend| == 0 then 0.0
  else SumFlourSharesReal(blend[..|blend|-1]) + RatVal(blend[|blend|-1].share)
}

ghost function SumWeightedFloursReal(flours: seq<WeightedFlour>): real
  requires forall i :: 0 <= i < |flours| ==> flours[i].grams.denominator > 0
  decreases |flours|
{
  if |flours| == 0 then 0.0
  else SumWeightedFloursReal(flours[..|flours|-1]) + RatVal(flours[|flours|-1].grams)
}

lemma SumWeightedFloursDistributes(
  blend: seq<FlourComponent>,
  flours: seq<WeightedFlour>,
  addedFlour: Rational
)
  requires |flours| == |blend|
  requires addedFlour.denominator > 0
  requires forall i :: 0 <= i < |blend| ==> blend[i].share.denominator > 0 && flours[i].grams.denominator > 0
  requires forall i :: 0 <= i < |blend| ==>
    (flours[i].grams.numerator as int) * (addedFlour.denominator as int) * (blend[i].share.denominator as int) ==
    (addedFlour.numerator as int) * (blend[i].share.numerator as int) * (flours[i].grams.denominator as int)
  ensures SumWeightedFloursReal(flours) == RatVal(addedFlour) * SumFlourSharesReal(blend)
  decreases |blend|
{
  if |blend| == 0 {
  } else {
    var k := |blend| - 1;
    SumWeightedFloursDistributes(blend[..k], flours[..k], addedFlour);
    RatValFromMul(addedFlour, blend[k].share, flours[k].grams);
  }
}

/// Helper algebra lemma used in `BakersMathSolver.solveFromTotalFlour`
/// to discharge starter decomposition and exact total dough weight in milliseconds.
lemma BakersSolveFromTotalFlourHelper(
  totalFlour: Rational,
  h: Rational,
  l: Rational,
  hs: Rational,
  s: Rational,
  e: Rational,
  totalWater: Rational,
  levain: Rational,
  levainFlour: Rational,
  levainWater: Rational,
  salt: Rational,
  enrichment: Rational,
  fw: Rational,
  fws: Rational,
  totalDoughWeight: Rational
)
  requires Rational_isPositive(totalFlour) && Rational_isPositive(h)
  requires Rational_isNonNegative(l) && (l.numerator > 0 ==> Rational_isPositive(hs))
  requires Rational_isNonNegative(s) && Rational_isNonNegative(e)
  requires Rational_isCanonical(totalWater) && Rational_isCanonical(levain)
  requires Rational_isCanonical(levainFlour) && Rational_isCanonical(levainWater)
  requires Rational_isCanonical(salt) && Rational_isCanonical(enrichment)
  requires Rational_isCanonical(fw) && Rational_isCanonical(fws) && Rational_isCanonical(totalDoughWeight)
  requires (totalWater.numerator as int) * (totalFlour.denominator as int) * (h.denominator as int) == (totalFlour.numerator as int) * (h.numerator as int) * (totalWater.denominator as int)
  requires (levain.numerator as int) * (totalFlour.denominator as int) * (l.denominator as int) == (totalFlour.numerator as int) * (l.numerator as int) * (levain.denominator as int)
  requires (salt.numerator as int) * (totalFlour.denominator as int) * (s.denominator as int) == (totalFlour.numerator as int) * (s.numerator as int) * (salt.denominator as int)
  requires (enrichment.numerator as int) * (totalFlour.denominator as int) * (e.denominator as int) == (totalFlour.numerator as int) * (e.numerator as int) * (enrichment.denominator as int)
  requires (fw.numerator as int) * (totalFlour.denominator as int) * (totalWater.denominator as int) == ((totalFlour.numerator as int) * (totalWater.denominator as int) + (totalWater.numerator as int) * (totalFlour.denominator as int)) * (fw.denominator as int)
  requires (fws.numerator as int) * (fw.denominator as int) * (salt.denominator as int) == ((fw.numerator as int) * (salt.denominator as int) + (salt.numerator as int) * (fw.denominator as int)) * (fws.denominator as int)
  requires (totalDoughWeight.numerator as int) * (fws.denominator as int) * (enrichment.denominator as int) == ((fws.numerator as int) * (enrichment.denominator as int) + (enrichment.numerator as int) * (fws.denominator as int)) * (totalDoughWeight.denominator as int)
  ensures totalWater.numerator > 0 && levain.numerator >= 0 && salt.numerator >= 0 && enrichment.numerator >= 0 && totalDoughWeight.numerator > 0
  ensures (totalDoughWeight.numerator as int) * (totalFlour.denominator as int) * (h.denominator as int) * (s.denominator as int) * (e.denominator as int) ==
    (totalFlour.numerator as int) * ((h.denominator as int) * (s.denominator as int) * (e.denominator as int) + (h.numerator as int) * (s.denominator as int) * (e.denominator as int) + (s.numerator as int) * (h.denominator as int) * (e.denominator as int) + (e.numerator as int) * (h.denominator as int) * (s.denominator as int)) * (totalDoughWeight.denominator as int)
{
  RatValFromMul(totalFlour, h, totalWater);
  RatValFromMul(totalFlour, l, levain);
  RatValFromMul(totalFlour, s, salt);
  RatValFromMul(totalFlour, e, enrichment);
  RatValFromAdd(totalFlour, totalWater, fw);
  RatValFromAdd(fw, salt, fws);
  RatValFromAdd(fws, enrichment, totalDoughWeight);
  RealPosProduct(RatVal(totalFlour), RatVal(h));
  assert RatVal(totalWater) > 0.0;
  assert RatVal(levain) >= 0.0 && RatVal(salt) >= 0.0 && RatVal(enrichment) >= 0.0;
  assert RatVal(totalDoughWeight) == RatVal(totalFlour) * (1.0 + RatVal(h) + RatVal(s) + RatVal(e));
  BakersMultiplierIdentity(h, s, e);
  RealPosProduct(RatVal(totalFlour), 1.0 + RatVal(h) + RatVal(s) + RatVal(e));
  assert RatVal(totalDoughWeight) > 0.0;
  BakersDoughWeightCrossMulEquiv(totalFlour, totalDoughWeight, h, s, e);
}

lemma StarterDecompositionHelper(
  levain: Rational,
  starterHyd: Rational,
  onePlusStarter: Rational,
  levainFlour: Rational,
  levainWater: Rational
)
  requires Rational_isPositive(levain) && Rational_isPositive(starterHyd)
  requires Rational_isCanonical(onePlusStarter) && Rational_isCanonical(levainFlour) && Rational_isCanonical(levainWater)
  requires (onePlusStarter.numerator as int) * 1 * (starterHyd.denominator as int) == (1 * (starterHyd.denominator as int) + (starterHyd.numerator as int) * 1) * (onePlusStarter.denominator as int)
  requires (levainFlour.numerator as int) * (levain.denominator as int) * (onePlusStarter.numerator as int) == (levain.numerator as int) * (onePlusStarter.denominator as int) * (levainFlour.denominator as int)
  requires (levainWater.numerator as int) * (levain.denominator as int) * (levainFlour.denominator as int) == ((levain.numerator as int) * (levainFlour.denominator as int) - (levainFlour.numerator as int) * (levain.denominator as int)) * (levainWater.denominator as int)
  ensures levainFlour.numerator > 0 && levainWater.numerator > 0
  ensures (levainFlour.numerator as int) * (levainWater.denominator as int) * (levain.denominator as int) + (levainWater.numerator as int) * (levainFlour.denominator as int) * (levain.denominator as int) == (levain.numerator as int) * (levainFlour.denominator as int) * (levainWater.denominator as int)
  ensures (levainWater.numerator as int) * (levainFlour.denominator as int) * (starterHyd.denominator as int) == (levainFlour.numerator as int) * (starterHyd.numerator as int) * (levainWater.denominator as int)
{
  RatValFromAdd(Rational_one(), starterHyd, onePlusStarter);
  assert RatVal(onePlusStarter) == 1.0 + RatVal(starterHyd) > 1.0;
  RatValFromDiv(levain, onePlusStarter, levainFlour);
  assert RatVal(levainFlour) == RatVal(levain) / (1.0 + RatVal(starterHyd)) > 0.0;
  RatValFromSub(levain, levainFlour, levainWater);
  assert RatVal(levainWater) == RatVal(levain) - RatVal(levainFlour);
  assert RatVal(levainWater) == RatVal(levainFlour) * RatVal(starterHyd);
  RealPosProduct(RatVal(levainFlour), RatVal(starterHyd));
  assert RatVal(levainWater) > 0.0;
  assert RatVal(levainFlour) + RatVal(levainWater) == RatVal(levain);
  var fn := levainFlour.numerator as real;
  var fd := levainFlour.denominator as real;
  var wn := levainWater.numerator as real;
  var wd := levainWater.denominator as real;
  var ln := levain.numerator as real;
  var ld := levain.denominator as real;
  var hn := starterHyd.numerator as real;
  var hd := starterHyd.denominator as real;
  assert (fn / fd + wn / wd) * (fd * wd * ld) == (ln / ld) * (fd * wd * ld);
  assert fn * wd * ld + wn * fd * ld == ln * fd * wd;
  assert (wn / wd) * (fd * wd * hd) == ((fn / fd) * (hn / hd)) * (fd * wd * hd);
  assert wn * fd * hd == fn * hn * wd;
}

lemma Mode2ExactDoughWeightHelper(
  targetW: Rational,
  h: Rational,
  s: Rational,
  e: Rational,
  m1: Rational,
  m2: Rational,
  totalMult: Rational,
  totalFlour: Rational,
  solDoughWeight: Rational
)
  requires Rational_isPositive(targetW) && Rational_isPositive(h)
  requires Rational_isNonNegative(s) && Rational_isNonNegative(e)
  requires Rational_isCanonical(m1) && Rational_isCanonical(m2) && Rational_isCanonical(totalMult)
  requires Rational_isCanonical(totalFlour) && Rational_isCanonical(solDoughWeight)
  requires (m1.numerator as int) * 1 * (h.denominator as int) == (1 * (h.denominator as int) + (h.numerator as int) * 1) * (m1.denominator as int)
  requires (m2.numerator as int) * (m1.denominator as int) * (s.denominator as int) == ((m1.numerator as int) * (s.denominator as int) + (s.numerator as int) * (m1.denominator as int)) * (m2.denominator as int)
  requires (totalMult.numerator as int) * (m2.denominator as int) * (e.denominator as int) == ((m2.numerator as int) * (e.denominator as int) + (e.numerator as int) * (m2.denominator as int)) * (totalMult.denominator as int)
  requires (totalFlour.numerator as int) * (targetW.denominator as int) * (totalMult.numerator as int) == (targetW.numerator as int) * (totalMult.denominator as int) * (totalFlour.denominator as int)
  requires (solDoughWeight.numerator as int) * (totalFlour.denominator as int) * (h.denominator as int) * (s.denominator as int) * (e.denominator as int) ==
    (totalFlour.numerator as int) * ((h.denominator as int) * (s.denominator as int) * (e.denominator as int) + (h.numerator as int) * (s.denominator as int) * (e.denominator as int) + (s.numerator as int) * (h.denominator as int) * (e.denominator as int) + (e.numerator as int) * (h.denominator as int) * (s.denominator as int)) * (solDoughWeight.denominator as int)
  ensures totalMult.numerator > 0 && totalFlour.numerator > 0
  ensures solDoughWeight == targetW
{
  RatValFromAdd(Rational_one(), h, m1);
  RatValFromAdd(m1, s, m2);
  RatValFromAdd(m2, e, totalMult);
  BakersMultiplierIdentity(h, s, e);
  assert RatVal(totalMult) == 1.0 + RatVal(h) + RatVal(s) + RatVal(e) > 1.0;
  RatValFromDiv(targetW, totalMult, totalFlour);
  assert RatVal(totalFlour) == RatVal(targetW) / RatVal(totalMult) > 0.0;
  BakersDoughWeightCrossMulEquiv(totalFlour, solDoughWeight, h, s, e);
  assert RatVal(solDoughWeight) == RatVal(totalFlour) * RatVal(totalMult) == RatVal(targetW);
  RatValCanonicalEq(solDoughWeight, targetW);
}

/// Theorem 1 & 2: Exact Weight Conservation & Exact True Hydration Identity!
lemma {:isolate_assertions} BakersWeightConservationAndHydrationTheorem(
  sol: SolvedBakersFormula
)
  requires Rational_isPositive(sol.totalFlour)
  requires Rational_isPositive(sol.formula.targetHydration)
  requires Rational_isNonNegative(sol.formula.levainFraction)
  requires sol.formula.levainFraction.numerator > 0 ==> Rational_isPositive(sol.formula.starterHydration)
  requires Rational_isNonNegative(sol.formula.saltFraction)
  requires Rational_isNonNegative(sol.formula.enrichmentFraction)
  requires Rational_isPositive(sol.totalWater) && Rational_isNonNegative(sol.levain)
  requires Rational_isNonNegative(sol.levainFlour) && Rational_isNonNegative(sol.levainWater)
  requires Rational_isNonNegative(sol.addedFlour) && Rational_isNonNegative(sol.addedWater)
  requires Rational_isNonNegative(sol.salt) && Rational_isNonNegative(sol.enrichment)
  requires Rational_isPositive(sol.totalDoughWeight)
  requires |sol.addedFlours| == |sol.formula.flourBlend|
  requires forall i :: 0 <= i < |sol.formula.flourBlend| ==>
    sol.formula.flourBlend[i].share.denominator > 0 &&
    sol.addedFlours[i].grams.denominator > 0 &&
    Rational_isPositive(sol.formula.flourBlend[i].share) &&
    Rational_isNonNegative(sol.addedFlours[i].grams)
  requires SumFlourSharesReal(sol.formula.flourBlend) == 1.0
  requires (sol.totalWater.numerator as int) * (sol.totalFlour.denominator as int) * (sol.formula.targetHydration.denominator as int) == (sol.totalFlour.numerator as int) * (sol.formula.targetHydration.numerator as int) * (sol.totalWater.denominator as int)
  requires (sol.levain.numerator as int) * (sol.totalFlour.denominator as int) * (sol.formula.levainFraction.denominator as int) == (sol.totalFlour.numerator as int) * (sol.formula.levainFraction.numerator as int) * (sol.levain.denominator as int)
  requires (sol.salt.numerator as int) * (sol.totalFlour.denominator as int) * (sol.formula.saltFraction.denominator as int) == (sol.totalFlour.numerator as int) * (sol.formula.saltFraction.numerator as int) * (sol.salt.denominator as int)
  requires (sol.enrichment.numerator as int) * (sol.totalFlour.denominator as int) * (sol.formula.enrichmentFraction.denominator as int) == (sol.totalFlour.numerator as int) * (sol.formula.enrichmentFraction.numerator as int) * (sol.enrichment.denominator as int)
  requires (sol.levainFlour.numerator as int) * (sol.levainWater.denominator as int) * (sol.levain.denominator as int) + (sol.levainWater.numerator as int) * (sol.levainFlour.denominator as int) * (sol.levain.denominator as int) == (sol.levain.numerator as int) * (sol.levainFlour.denominator as int) * (sol.levainWater.denominator as int)
  requires (sol.addedFlour.numerator as int) * (sol.totalFlour.denominator as int) * (sol.levainFlour.denominator as int) == ((sol.totalFlour.numerator as int) * (sol.levainFlour.denominator as int) - (sol.levainFlour.numerator as int) * (sol.totalFlour.denominator as int)) * (sol.addedFlour.denominator as int)
  requires (sol.addedWater.numerator as int) * (sol.totalWater.denominator as int) * (sol.levainWater.denominator as int) == ((sol.totalWater.numerator as int) * (sol.levainWater.denominator as int) - (sol.levainWater.numerator as int) * (sol.totalWater.denominator as int)) * (sol.addedWater.denominator as int)
  requires forall i :: 0 <= i < |sol.formula.flourBlend| ==>
    (sol.addedFlours[i].grams.numerator as int) * (sol.addedFlour.denominator as int) * (sol.formula.flourBlend[i].share.denominator as int) ==
    (sol.addedFlour.numerator as int) * (sol.formula.flourBlend[i].share.numerator as int) * (sol.addedFlours[i].grams.denominator as int)
  requires (sol.totalDoughWeight.numerator as int) * (sol.totalFlour.denominator as int) * (sol.formula.targetHydration.denominator as int) * (sol.formula.saltFraction.denominator as int) * (sol.formula.enrichmentFraction.denominator as int) ==
    (sol.totalFlour.numerator as int) * ((sol.formula.targetHydration.denominator as int) * (sol.formula.saltFraction.denominator as int) * (sol.formula.enrichmentFraction.denominator as int) + (sol.formula.targetHydration.numerator as int) * (sol.formula.saltFraction.denominator as int) * (sol.formula.enrichmentFraction.denominator as int) + (sol.formula.saltFraction.numerator as int) * (sol.formula.targetHydration.denominator as int) * (sol.formula.enrichmentFraction.denominator as int) + (sol.formula.enrichmentFraction.numerator as int) * (sol.formula.targetHydration.denominator as int) * (sol.formula.saltFraction.denominator as int)) * (sol.totalDoughWeight.denominator as int)
  ensures SumWeightedFloursReal(sol.addedFlours) + RatVal(sol.levainFlour) == RatVal(sol.totalFlour)
  ensures RatVal(sol.addedWater) + RatVal(sol.levainWater) == RatVal(sol.totalWater)
  ensures SumWeightedFloursReal(sol.addedFlours) + RatVal(sol.addedWater) + RatVal(sol.levain) + RatVal(sol.salt) + RatVal(sol.enrichment) == RatVal(sol.totalDoughWeight)
  ensures (RatVal(sol.addedWater) + RatVal(sol.levainWater)) / (SumWeightedFloursReal(sol.addedFlours) + RatVal(sol.levainFlour)) == RatVal(sol.formula.targetHydration)
{
  SumWeightedFloursDistributes(sol.formula.flourBlend, sol.addedFlours, sol.addedFlour);
  assert SumWeightedFloursReal(sol.addedFlours) == RatVal(sol.addedFlour);
  RatValFromSub(sol.totalFlour, sol.levainFlour, sol.addedFlour);
  RatValFromSub(sol.totalWater, sol.levainWater, sol.addedWater);
  RatValFromMul(sol.totalFlour, sol.formula.targetHydration, sol.totalWater);
  RatValFromMul(sol.totalFlour, sol.formula.saltFraction, sol.salt);
  RatValFromMul(sol.totalFlour, sol.formula.enrichmentFraction, sol.enrichment);
  LevainSumReal(sol.levainFlour, sol.levainWater, sol.levain);
  assert RatVal(sol.levainFlour) + RatVal(sol.levainWater) == RatVal(sol.levain);
  BakersDoughWeightCrossMulEquiv(sol.totalFlour, sol.totalDoughWeight, sol.formula.targetHydration, sol.formula.saltFraction, sol.formula.enrichmentFraction);
  assert RatVal(sol.totalDoughWeight) == RatVal(sol.totalFlour) * (1.0 + RatVal(sol.formula.targetHydration) + RatVal(sol.formula.saltFraction) + RatVal(sol.formula.enrichmentFraction));
  assert RatVal(sol.totalDoughWeight) == RatVal(sol.totalFlour) + RatVal(sol.totalWater) + RatVal(sol.salt) + RatVal(sol.enrichment);
}

/// Theorem 3: Exact Mode 1 <-> Mode 2 Round-Trip Consistency!
lemma BakersMode1Mode2ConsistencyTheorem(
  formula: BakersFormula,
  totalFlour1: Rational,
  doughWeight1: Rational,
  totalFlour2: Rational,
  doughWeight2: Rational
)
  requires Rational_isPositive(formula.targetHydration)
  requires Rational_isNonNegative(formula.saltFraction) && Rational_isNonNegative(formula.enrichmentFraction)
  requires Rational_isPositive(totalFlour1) && Rational_isPositive(doughWeight1)
  requires Rational_isPositive(totalFlour2) && Rational_isPositive(doughWeight2)
  requires (doughWeight1.numerator as int) * (totalFlour1.denominator as int) * (formula.targetHydration.denominator as int) * (formula.saltFraction.denominator as int) * (formula.enrichmentFraction.denominator as int) ==
    (totalFlour1.numerator as int) * ((formula.targetHydration.denominator as int) * (formula.saltFraction.denominator as int) * (formula.enrichmentFraction.denominator as int) + (formula.targetHydration.numerator as int) * (formula.saltFraction.denominator as int) * (formula.enrichmentFraction.denominator as int) + (formula.saltFraction.numerator as int) * (formula.targetHydration.denominator as int) * (formula.enrichmentFraction.denominator as int) + (formula.enrichmentFraction.numerator as int) * (formula.targetHydration.denominator as int) * (formula.saltFraction.denominator as int)) * (doughWeight1.denominator as int)
  requires (doughWeight2.numerator as int) * (totalFlour2.denominator as int) * (formula.targetHydration.denominator as int) * (formula.saltFraction.denominator as int) * (formula.enrichmentFraction.denominator as int) ==
    (totalFlour2.numerator as int) * ((formula.targetHydration.denominator as int) * (formula.saltFraction.denominator as int) * (formula.enrichmentFraction.denominator as int) + (formula.targetHydration.numerator as int) * (formula.saltFraction.denominator as int) * (formula.enrichmentFraction.denominator as int) + (formula.saltFraction.numerator as int) * (formula.targetHydration.denominator as int) * (formula.enrichmentFraction.denominator as int) + (formula.enrichmentFraction.numerator as int) * (formula.targetHydration.denominator as int) * (formula.saltFraction.denominator as int)) * (doughWeight2.denominator as int)
  ensures (doughWeight1 == doughWeight2) <==> (totalFlour1 == totalFlour2)
{
  BakersMultiplierIdentity(formula.targetHydration, formula.saltFraction, formula.enrichmentFraction);
  BakersDoughWeightCrossMulEquiv(totalFlour1, doughWeight1, formula.targetHydration, formula.saltFraction, formula.enrichmentFraction);
  BakersDoughWeightCrossMulEquiv(totalFlour2, doughWeight2, formula.targetHydration, formula.saltFraction, formula.enrichmentFraction);
  var mult := 1.0 + RatVal(formula.targetHydration) + RatVal(formula.saltFraction) + RatVal(formula.enrichmentFraction);
  assert mult > 1.0;
  assert RatVal(doughWeight1) == RatVal(totalFlour1) * mult;
  assert RatVal(doughWeight2) == RatVal(totalFlour2) * mult;
  RatValCanonicalEq(doughWeight1, doughWeight2);
  RatValCanonicalEq(totalFlour1, totalFlour2);
}
