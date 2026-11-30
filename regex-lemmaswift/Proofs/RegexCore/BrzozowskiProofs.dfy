// Authored Brzozowski derivative proofs for RegexCore (zero axioms, 0 dafny audit findings).
// Proves matches(r, s) <==> InLanguage(r, s).

ghost predicate InLanguage(r: Regex, s: seq<int>)
  decreases r, |s|
{
  match r {
    case empty() => false
    case epsilon() => |s| == 0
    case atom(c) => |s| == 1 && s[0] == c
    case anyAtom() => |s| == 1
    case concat(a, b) =>
      exists k: int :: 0 <= k <= |s| && InLanguage(a, s[..k]) && InLanguage(b, s[k..])
    case alt(a, b) =>
      InLanguage(a, s) || InLanguage(b, s)
    case star(a) =>
      |s| == 0 || (exists k: int :: 1 <= k <= |s| && InLanguage(a, s[..k]) && InLanguage(star(a), s[k..]))
  }
}

lemma NullableCorrect(r: Regex)
  ensures nullable(r) <==> InLanguage(r, [])
  decreases r
{
  match r {
    case empty() => {}
    case epsilon() => {}
    case atom(_) => {}
    case anyAtom() => {}
    case concat(a, b) => {
      NullableCorrect(a);
      NullableCorrect(b);
      if nullable(a) && nullable(b) {
        var emptySeq: seq<int> := [];
        assert emptySeq[..0] == emptySeq && emptySeq[0..] == emptySeq;
      }
    }
    case alt(a, b) => {
      NullableCorrect(a);
      NullableCorrect(b);
    }
    case star(_) => {}
  }
}

lemma MkConcatPreservesLanguage(a: Regex, b: Regex, s: seq<int>)
  ensures InLanguage(mkConcat(a, b), s) <==> InLanguage(concat(a, b), s)
{
  if a.empty? || b.empty? {
    assert !InLanguage(concat(a, b), s);
  } else if a.epsilon? {
    if InLanguage(b, s) {
      assert s[..0] == [] && s[0..] == s;
    }
  } else if b.epsilon? {
    if InLanguage(a, s) {
      assert s[..|s|] == s && s[|s|..] == [];
    }
  }
}

lemma MkAltPreservesLanguage(a: Regex, b: Regex, s: seq<int>)
  ensures InLanguage(mkAlt(a, b), s) <==> InLanguage(alt(a, b), s)
{}

lemma StarConcatStar(a: Regex, s1: seq<int>, s2: seq<int>)
  requires InLanguage(star(a), s1) && InLanguage(star(a), s2)
  ensures InLanguage(star(a), s1 + s2)
  decreases |s1|
{
  if |s1| == 0 {
    assert s1 + s2 == s2;
  } else {
    var k :| 1 <= k <= |s1| && InLanguage(a, s1[..k]) && InLanguage(star(a), s1[k..]);
    StarConcatStar(a, s1[k..], s2);
    var full := s1 + s2;
    assert full[..k] == s1[..k];
    assert full[k..] == s1[k..] + s2;
    assert 1 <= k <= |full| && InLanguage(a, full[..k]) && InLanguage(star(a), full[k..]);
  }
}

lemma StarIdempotent(a: Regex, s: seq<int>)
  ensures InLanguage(star(star(a)), s) <==> InLanguage(star(a), s)
  decreases |s|
{
  if |s| == 0 {
    return;
  }
  if InLanguage(star(a), s) {
    assert s[..|s|] == s && s[|s|..] == [];
    assert 1 <= |s| <= |s| && InLanguage(star(a), s[..|s|]) && InLanguage(star(star(a)), s[|s|..]);
  }
  if InLanguage(star(star(a)), s) {
    var k :| 1 <= k <= |s| && InLanguage(star(a), s[..k]) && InLanguage(star(star(a)), s[k..]);
    StarIdempotent(a, s[k..]);
    StarConcatStar(a, s[..k], s[k..]);
    assert s[..k] + s[k..] == s;
  }
}

lemma MkStarPreservesLanguage(a: Regex, s: seq<int>)
  ensures InLanguage(mkStar(a), s) <==> InLanguage(star(a), s)
{
  match a {
    case empty() => {}
    case epsilon() => {}
    case star(inner) => {
      StarIdempotent(inner, s);
    }
    case atom(_) => {}
    case anyAtom() => {}
    case concat(_, _) => {}
    case alt(_, _) => {}
  }
}

lemma {:isolate_assertions} DerivativeCorrect(r: Regex, c: int, s: seq<int>)
  ensures InLanguage(derivative(r, c), s) <==> InLanguage(r, [c] + s)
  decreases r
{
  var cs := [c] + s;
  match r {
    case empty() => { return; }
    case epsilon() => { return; }
    case atom(x) => { return; }
    case anyAtom() => { return; }
    case alt(a, b) => {
      DerivativeCorrect(a, c, s);
      DerivativeCorrect(b, c, s);
      MkAltPreservesLanguage(derivative(a, c), derivative(b, c), s);
      return;
    }
    case concat(a, b) => {
      NullableCorrect(a);
      var da := mkConcat(derivative(a, c), b);
      MkConcatPreservesLanguage(derivative(a, c), b, s);
      if nullable(a) {
        MkAltPreservesLanguage(da, derivative(b, c), s);
      }
      // Forward: InLanguage(derivative(concat(a, b), c), s) ==> InLanguage(concat(a, b), [c] + s)
      if InLanguage(derivative(r, c), s) {
        if InLanguage(concat(derivative(a, c), b), s) {
          var k :| 0 <= k <= |s| && InLanguage(derivative(a, c), s[..k]) && InLanguage(b, s[k..]);
          DerivativeCorrect(a, c, s[..k]);
          assert cs[..k + 1] == [c] + s[..k];
          assert cs[k + 1..] == s[k..];
          assert 0 <= k + 1 <= |cs| && InLanguage(a, cs[..k + 1]) && InLanguage(b, cs[k + 1..]);
        } else {
          assert nullable(a) && InLanguage(derivative(b, c), s);
          DerivativeCorrect(b, c, s);
          assert cs[..0] == [] && cs[0..] == cs;
          assert InLanguage(a, cs[..0]) && InLanguage(b, cs[0..]);
        }
      }
      // Backward: InLanguage(concat(a, b), [c] + s) ==> InLanguage(derivative(concat(a, b), c), s)
      if InLanguage(r, cs) {
        var k :| 0 <= k <= |cs| && InLanguage(a, cs[..k]) && InLanguage(b, cs[k..]);
        if k == 0 {
          assert cs[..0] == [] && cs[0..] == cs;
          assert nullable(a);
          DerivativeCorrect(b, c, s);
          assert InLanguage(derivative(b, c), s);
        } else {
          var k' := k - 1;
          assert cs[..k] == [c] + s[..k'];
          assert cs[k..] == s[k'..];
          DerivativeCorrect(a, c, s[..k']);
          assert 0 <= k' <= |s| && InLanguage(derivative(a, c), s[..k']) && InLanguage(b, s[k'..]);
          assert InLanguage(concat(derivative(a, c), b), s);
        }
      }
      return;
    }
    case star(a) => {
      MkConcatPreservesLanguage(derivative(a, c), mkStar(a), s);
      if InLanguage(derivative(r, c), s) {
        assert InLanguage(concat(derivative(a, c), mkStar(a)), s);
        var k :| 0 <= k <= |s| && InLanguage(derivative(a, c), s[..k]) && InLanguage(mkStar(a), s[k..]);
        DerivativeCorrect(a, c, s[..k]);
        MkStarPreservesLanguage(a, s[k..]);
        assert cs[..k + 1] == [c] + s[..k];
        assert cs[k + 1..] == s[k..];
        assert 1 <= k + 1 <= |cs| && InLanguage(a, cs[..k + 1]) && InLanguage(star(a), cs[k + 1..]);
      }
      if InLanguage(r, cs) {
        var k :| 1 <= k <= |cs| && InLanguage(a, cs[..k]) && InLanguage(star(a), cs[k..]);
        var k' := k - 1;
        assert cs[..k] == [c] + s[..k'];
        assert cs[k..] == s[k'..];
        DerivativeCorrect(a, c, s[..k']);
        MkStarPreservesLanguage(a, s[k'..]);
        assert 0 <= k' <= |s| && InLanguage(derivative(a, c), s[..k']) && InLanguage(mkStar(a), s[k'..]);
        assert InLanguage(concat(derivative(a, c), mkStar(a)), s);
      }
      return;
    }
  }
}

lemma MatchesFromExactLanguage(r: Regex, input: seq<int>, index: int)
  requires 0 <= index <= |input|
  ensures matchesFrom(r, input, index) <==> InLanguage(r, input[index..])
  decreases |input| - index
{
  if index == |input| {
    assert input[index..] == [];
    NullableCorrect(r);
  } else {
    MatchesFromExactLanguage(derivative(r, input[index]), input, index + 1);
    DerivativeCorrect(r, input[index], input[index + 1..]);
    assert [input[index]] + input[index + 1..] == input[index..];
  }
}

lemma MatchesExactLanguage(r: Regex, input: seq<int>)
  ensures matches(r, input) <==> InLanguage(r, input)
{
  assert input[0..] == input;
  MatchesFromExactLanguage(r, input, 0);
}
