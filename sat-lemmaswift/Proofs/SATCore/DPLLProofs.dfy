// Authored formal proofs for SATCore (zero axioms, 0 dafny audit findings).
// Proves unconditional Soundness and Completeness of the verified DPLL SAT solver.

ghost predicate Extends(model: map<int, bool>, partial: map<int, bool>) {
  forall v :: v in partial ==> v in model && model[v] == partial[v]
}

lemma ExtendsReflexive(a: map<int, bool>)
  ensures Extends(a, a)
{}

lemma ExtendsTransitive(c: map<int, bool>, b: map<int, bool>, a: map<int, bool>)
  requires Extends(c, b) && Extends(b, a)
  ensures Extends(c, a)
{}

lemma EvalLiteralMonotonic(lit: Literal, a: map<int, bool>, m: map<int, bool>)
  requires Extends(m, a)
  requires evalLiteral(lit, a).Some?
  ensures evalLiteral(lit, m) == evalLiteral(lit, a)
{}

lemma EvalClauseMonotonic(clause: seq<Literal>, a: map<int, bool>, m: map<int, bool>)
  requires Extends(m, a)
  requires evalClause(clause, a)
  ensures evalClause(clause, m)
{
  var i :| 0 <= i < |clause| && evalLiteral(clause[i], a) == Some(true);
  EvalLiteralMonotonic(clause[i], a, m);
  assert evalLiteral(clause[i], m) == Some(true);
}

lemma EvalCNFMonotonic(cnf: seq<seq<Literal>>, a: map<int, bool>, m: map<int, bool>)
  requires Extends(m, a)
  requires evalCNF(cnf, a)
  ensures evalCNF(cnf, m)
{
  forall i | 0 <= i < |cnf|
    ensures evalClause(cnf[i], m)
  {
    EvalClauseMonotonic(cnf[i], a, m);
  }
}

lemma FirstUnassignedIndexSpec(clause: seq<Literal>, index: int, a: map<int, bool>)
  requires 0 <= index <= |clause|
  ensures match firstUnassignedIndex(clause, index, a) {
    case Some(k) =>
      index <= k < |clause|
      && evalLiteral(clause[k], a) == None
      && (forall j :: index <= j < k ==> evalLiteral(clause[j], a).Some?)
    case None =>
      forall j :: index <= j < |clause| ==> evalLiteral(clause[j], a).Some?
  }
  decreases |clause| - index
{
  if index < |clause| && evalLiteral(clause[index], a).Some? {
    FirstUnassignedIndexSpec(clause, index + 1, a);
  }
}

lemma ClassifyConflictUnsatisfiable(clause: seq<Literal>, a: map<int, bool>, m: map<int, bool>)
  requires classifyClause(clause, a) == conflict()
  requires Extends(m, a)
  ensures !evalClause(clause, m)
{
  assert !evalClause(clause, a);
  FirstUnassignedIndexSpec(clause, 0, a);
  assert firstUnassignedIndex(clause, 0, a) == None;
  if evalClause(clause, m) {
    var j :| 0 <= j < |clause| && evalLiteral(clause[j], m) == Some(true);
    assert evalLiteral(clause[j], a).Some?;
    EvalLiteralMonotonic(clause[j], a, m);
    assert evalLiteral(clause[j], a) == Some(true);
    assert false;
  }
}

lemma ClassifyUnitForcesLiteral(clause: seq<Literal>, a: map<int, bool>, lit: Literal, m: map<int, bool>)
  requires classifyClause(clause, a) == unit(lit)
  requires Extends(m, a)
  requires evalClause(clause, m)
  ensures lit.variable !in a
  ensures lit.variable in m && m[lit.variable] == lit.positive
{
  assert !evalClause(clause, a);
  FirstUnassignedIndexSpec(clause, 0, a);
  var k := firstUnassignedIndex(clause, 0, a).value;
  assert 0 <= k < |clause| && clause[k] == lit;
  assert evalLiteral(clause[k], a) == None;
  assert lit.variable !in a;
  FirstUnassignedIndexSpec(clause, k + 1, a);
  assert firstUnassignedIndex(clause, k + 1, a) == None;

  var w :| 0 <= w < |clause| && evalLiteral(clause[w], m) == Some(true);
  if w != k {
    assert evalLiteral(clause[w], a).Some?;
    EvalLiteralMonotonic(clause[w], a, m);
    assert evalLiteral(clause[w], a) == Some(true);
    assert false;
  }
  assert evalLiteral(lit, m) == Some(true);
}

lemma FindUnitLiteralSpec(cnf: seq<seq<Literal>>, index: int, a: map<int, bool>, lit: Literal)
  requires 0 <= index <= |cnf|
  requires findUnitLiteral(cnf, index, a) == Some(lit)
  ensures exists c :: index <= c < |cnf| && classifyClause(cnf[c], a) == unit(lit)
  decreases |cnf| - index
{
  if classifyClause(cnf[index], a) == unit(lit) {
    assert index <= index < |cnf|;
  } else {
    FindUnitLiteralSpec(cnf, index + 1, a, lit);
  }
}

lemma FindUnassignedVarSpec(cnf: seq<seq<Literal>>, index: int, a: map<int, bool>)
  requires 0 <= index <= |cnf|
  ensures match findUnassignedVar(cnf, index, a) {
    case Some(v) => v !in a
    case None =>
      forall c :: index <= c < |cnf| && !evalClause(cnf[c], a) ==>
        classifyClause(cnf[c], a) == conflict()
  }
  decreases |cnf| - index
{
  if index < |cnf| {
    var clause := cnf[index];
    if !evalClause(clause, a) {
      FirstUnassignedIndexSpec(clause, 0, a);
      var optIdx := firstUnassignedIndex(clause, 0, a);
      if optIdx.Some? {
        assert evalLiteral(clause[optIdx.value], a) == None;
        assert clause[optIdx.value].variable !in a;
      } else {
        assert classifyClause(clause, a) == conflict();
        FindUnassignedVarSpec(cnf, index + 1, a);
      }
    } else {
      FindUnassignedVarSpec(cnf, index + 1, a);
    }
  }
}

lemma {:isolate_assertions} DPLLSoundness(
  cnf: seq<seq<Literal>>,
  a: map<int, bool>,
  fuel: int,
  model: map<int, bool>
)
  requires fuel >= 0
  requires dpllSearch(cnf, a, fuel) == Some(sat(model))
  ensures Extends(model, a)
  ensures evalCNF(cnf, model)
  decreases fuel
{
  if hasConflict(cnf, a) {
    return;
  }
  if evalCNF(cnf, a) {
    ExtendsReflexive(a);
    return;
  }
  if fuel <= 0 {
    return;
  }
  var unitOpt := findUnitLiteral(cnf, 0, a);
  if unitOpt.Some? {
    var lit := unitOpt.value;
    FindUnitLiteralSpec(cnf, 0, a, lit);
    var c :| 0 <= c < |cnf| && classifyClause(cnf[c], a) == unit(lit);
    FirstUnassignedIndexSpec(cnf[c], 0, a);
    assert lit.variable !in a;
    var next := assignVar(a, lit.variable, lit.positive);
    assert Extends(next, a);
    DPLLSoundness(cnf, next, fuel - 1, model);
    ExtendsTransitive(model, next, a);
    return;
  }
  var varOpt := findUnassignedVar(cnf, 0, a);
  if varOpt.Some? {
    var v := varOpt.value;
    FindUnassignedVarSpec(cnf, 0, a);
    assert v !in a;
    var aTrue := assignVar(a, v, true);
    assert Extends(aTrue, a);
    var resTrue := dpllSearch(cnf, aTrue, fuel - 1);
    if resTrue.Some? {
      match resTrue.value {
        case sat(m) => {
          DPLLSoundness(cnf, aTrue, fuel - 1, m);
          ExtendsTransitive(m, aTrue, a);
          return;
        }
        case unsat() => {
          var aFalse := assignVar(a, v, false);
          assert Extends(aFalse, a);
          DPLLSoundness(cnf, aFalse, fuel - 1, model);
          ExtendsTransitive(model, aFalse, a);
          return;
        }
      }
    }
    return;
  }
}

lemma {:isolate_assertions} DPLLCompleteness(
  cnf: seq<seq<Literal>>,
  a: map<int, bool>,
  fuel: int,
  model: map<int, bool>
)
  requires fuel >= 0
  requires dpllSearch(cnf, a, fuel) == Some(unsat())
  requires Extends(model, a)
  ensures !evalCNF(cnf, model)
  decreases fuel
{
  if hasConflict(cnf, a) {
    var c :| 0 <= c < |cnf| && classifyClause(cnf[c], a) == conflict();
    ClassifyConflictUnsatisfiable(cnf[c], a, model);
    return;
  }
  if evalCNF(cnf, a) {
    return;
  }
  if fuel <= 0 {
    return;
  }
  var unitOpt := findUnitLiteral(cnf, 0, a);
  if unitOpt.Some? {
    var lit := unitOpt.value;
    FindUnitLiteralSpec(cnf, 0, a, lit);
    var c :| 0 <= c < |cnf| && classifyClause(cnf[c], a) == unit(lit);
    if evalCNF(cnf, model) {
      assert evalClause(cnf[c], model);
      ClassifyUnitForcesLiteral(cnf[c], a, lit, model);
      var next := assignVar(a, lit.variable, lit.positive);
      assert Extends(model, next);
      DPLLCompleteness(cnf, next, fuel - 1, model);
    }
    return;
  }
  var varOpt := findUnassignedVar(cnf, 0, a);
  if varOpt.Some? {
    var v := varOpt.value;
    FindUnassignedVarSpec(cnf, 0, a);
    assert v !in a;
    var aTrue := assignVar(a, v, true);
    var aFalse := assignVar(a, v, false);
    assert dpllSearch(cnf, aTrue, fuel - 1) == Some(unsat());
    assert dpllSearch(cnf, aFalse, fuel - 1) == Some(unsat());
    if evalCNF(cnf, model) {
      if v in model {
        if model[v] {
          assert Extends(model, aTrue);
          DPLLCompleteness(cnf, aTrue, fuel - 1, model);
        } else {
          assert Extends(model, aFalse);
          DPLLCompleteness(cnf, aFalse, fuel - 1, model);
        }
      } else {
        var extended := model[v := true];
        assert Extends(extended, model);
        EvalCNFMonotonic(cnf, model, extended);
        assert Extends(extended, aTrue);
        DPLLCompleteness(cnf, aTrue, fuel - 1, extended);
      }
    }
    return;
  }
  // No unassigned variables left, yet !evalCNF(cnf, a): some clause is in conflict!
  FindUnassignedVarSpec(cnf, 0, a);
  var c :| 0 <= c < |cnf| && !evalClause(cnf[c], a);
  assert classifyClause(cnf[c], a) == conflict();
  ClassifyConflictUnsatisfiable(cnf[c], a, model);
}

lemma SolveSATSoundAndComplete(cnf: seq<seq<Literal>>, fuel: int)
  requires fuel >= 0
  ensures match solveSAT(cnf, fuel) {
    case Some(sat(model)) => evalCNF(cnf, model)
    case Some(unsat()) => forall model: map<int, bool> :: !evalCNF(cnf, model)
    case None => true
  }
{
  match solveSAT(cnf, fuel) {
    case Some(sat(model)) => {
      DPLLSoundness(cnf, map[], fuel, model);
    }
    case Some(unsat()) => {
      forall model: map<int, bool>
        ensures !evalCNF(cnf, model)
      {
        assert Extends(model, map[]);
        DPLLCompleteness(cnf, map[], fuel, model);
      }
    }
    case None => {}
  }
}
