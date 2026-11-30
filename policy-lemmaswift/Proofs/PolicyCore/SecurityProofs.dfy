// Machine-checked Policy Compiler Correctness, Deny-Overrides,
// Global Revocation Completeness, and Least-Privilege Non-Interference proofs
// for PolicyCore. Zero axioms, zero `dafny audit` findings.

// ============================================================================
// 1. Policy AST Optimizer & Compiler Equivalence
// ============================================================================

lemma SimplifyPreservesSemantics(e: PolicyExpr, req: AccessRequest, roles: set<SwiftText>)
  ensures PolicyExpr_evaluate(PolicyExpr_simplify(e), req, roles) == PolicyExpr_evaluate(e, req, roles)
  decreases e
{
  match e {
    case always() => {}
    case never() => {}
    case hasPrincipal(_) => {}
    case hasAction(_) => {}
    case hasResource(_) => {}
    case hasRole(_) => {}
    case hasTag(_) => {}
    case not(inner) => {
      SimplifyPreservesSemantics(inner, req, roles);
      var s := PolicyExpr_simplify(inner);
      match s {
        case always() => {}
        case never() => {}
        case not(ii) => {}
        case hasPrincipal(_) => {}
        case hasAction(_) => {}
        case hasResource(_) => {}
        case hasRole(_) => {}
        case hasTag(_) => {}
        case and(_, _) => {}
        case or(_, _) => {}
      }
    }
    case and(l, r) => {
      SimplifyPreservesSemantics(l, req, roles);
      SimplifyPreservesSemantics(r, req, roles);
    }
    case or(l, r) => {
      SimplifyPreservesSemantics(l, req, roles);
      SimplifyPreservesSemantics(r, req, roles);
    }
  }
}

lemma CompiledPolicySetPreservesSemantics(
  rules: seq<PolicyRule>,
  req: AccessRequest,
  roles: set<SwiftText>
)
  ensures evaluatePolicySet(compilePolicySet(rules), req, roles)
          == evaluatePolicySet(rules, req, roles)
{
  var mapped := seq(|rules|, i requires 0 <= i < |rules| => var x2 := rules[i]; PolicyRule_compiled(x2));
  var compiled := compilePolicySet(rules);

  // Show deny-match equivalence
  var origDeny := exists i :: 0 <= i < |rules| && rules[i].effect == deny() && PolicyRule_matches(rules[i], req, roles);
  var compDeny := exists j :: 0 <= j < |compiled| && compiled[j].effect == deny() && PolicyRule_matches(compiled[j], req, roles);
  if origDeny {
    var i :| 0 <= i < |rules| && rules[i].effect == deny() && PolicyRule_matches(rules[i], req, roles);
    SimplifyPreservesSemantics(rules[i].condition, req, roles);
    var c := mapped[i];
    assert c in mapped && c.condition != never();
    assert c in compiled;
    var j :| 0 <= j < |compiled| && compiled[j] == c;
    assert compDeny;
  }
  if compDeny {
    var j :| 0 <= j < |compiled| && compiled[j].effect == deny() && PolicyRule_matches(compiled[j], req, roles);
    var c := compiled[j];
    assert c in mapped;
    var i :| 0 <= i < |rules| && mapped[i] == c;
    SimplifyPreservesSemantics(rules[i].condition, req, roles);
    assert origDeny;
  }
  assert origDeny == compDeny;

  // Show allow-match equivalence
  var origAllow := exists i :: 0 <= i < |rules| && rules[i].effect == allow() && PolicyRule_matches(rules[i], req, roles);
  var compAllow := exists j :: 0 <= j < |compiled| && compiled[j].effect == allow() && PolicyRule_matches(compiled[j], req, roles);
  if origAllow {
    var i :| 0 <= i < |rules| && rules[i].effect == allow() && PolicyRule_matches(rules[i], req, roles);
    SimplifyPreservesSemantics(rules[i].condition, req, roles);
    var c := mapped[i];
    assert c in mapped && c.condition != never();
    assert c in compiled;
    var j :| 0 <= j < |compiled| && compiled[j] == c;
    assert compAllow;
  }
  if compAllow {
    var j :| 0 <= j < |compiled| && compiled[j].effect == allow() && PolicyRule_matches(compiled[j], req, roles);
    var c := compiled[j];
    assert c in mapped;
    var i :| 0 <= i < |rules| && mapped[i] == c;
    SimplifyPreservesSemantics(rules[i].condition, req, roles);
    assert origAllow;
  }
  assert origAllow == compAllow;
}

lemma AuthorizeCompiledEquivalent(
  graph: CapabilityGraph,
  rules: seq<PolicyRule>,
  req: AccessRequest,
  maxHops: int
)
  requires maxHops >= 0
  ensures CapabilityGraph_authorize(graph, compilePolicySet(rules), req, maxHops)
          == CapabilityGraph_authorize(graph, rules, req, maxHops)
{
  if req.principal !in graph.revoked {
    var roles := CapabilityGraph_reachableRoles(graph, req.principal, maxHops);
    CompiledPolicySetPreservesSemantics(rules, req, roles);
  }
}

// ============================================================================
// 2. Deny-Overrides & Fail-Closed Authorization Characterization
// ============================================================================

lemma DenyAlwaysOverridesAllow(
  rules: seq<PolicyRule>,
  req: AccessRequest,
  roles: set<SwiftText>,
  denyIdx: int
)
  requires 0 <= denyIdx < |rules|
  requires rules[denyIdx].effect == deny() && PolicyRule_matches(rules[denyIdx], req, roles)
  ensures evaluatePolicySet(rules, req, roles) == forbid()
{}

lemma PermitCharacterization(
  rules: seq<PolicyRule>,
  req: AccessRequest,
  roles: set<SwiftText>
)
  ensures evaluatePolicySet(rules, req, roles) == permit() <==>
    (exists i :: 0 <= i < |rules| && rules[i].effect == allow() && PolicyRule_matches(rules[i], req, roles))
    && (forall j :: 0 <= j < |rules| && rules[j].effect == deny() ==> !PolicyRule_matches(rules[j], req, roles))
{}

lemma AuthorizeFailClosed(
  graph: CapabilityGraph,
  rules: seq<PolicyRule>,
  req: AccessRequest,
  maxHops: int
)
  requires maxHops >= 0
  ensures var d := CapabilityGraph_authorize(graph, rules, req, maxHops);
    (d == permit() || d == forbid())
    && (d == permit() ==>
        req.principal !in graph.revoked
        && evaluatePolicySet(rules, req, CapabilityGraph_reachableRoles(graph, req.principal, maxHops)) == permit())
{}

// ============================================================================
// 3. Zanzibar Reachability Characterization & Global Revocation Completeness
// ============================================================================

lemma ExpandTuplesCharacterization(
  remaining: seq<RelationTuple>,
  frontier: set<SwiftText>,
  revoked: set<SwiftText>,
  accumulated: set<SwiftText>,
  x: SwiftText
)
  ensures x in CapabilityGraph_expandTuples(remaining, frontier, revoked, accumulated) <==>
    (x in accumulated
     || (exists i :: 0 <= i < |remaining|
           && remaining[i].subject in frontier
           && remaining[i].parent == x
           && x !in revoked))
  decreases |remaining|
{
  if |remaining| == 0 {
  } else {
    var head := remaining[0];
    var tail := DropFirst(remaining, 1);
    assert tail == remaining[1..];
    var nextAcc := if head.subject in frontier && head.parent !in revoked
                   then accumulated + {head.parent}
                   else accumulated;
    ExpandTuplesCharacterization(tail, frontier, revoked, nextAcc, x);
    if exists i :: 0 <= i < |remaining| && remaining[i].subject in frontier && remaining[i].parent == x && x !in revoked {
      var i :| 0 <= i < |remaining| && remaining[i].subject in frontier && remaining[i].parent == x && x !in revoked;
      if i == 0 {
        assert x in nextAcc;
      } else {
        assert 0 <= i - 1 < |tail| && tail[i - 1] == remaining[i];
      }
    }
    if exists j :: 0 <= j < |tail| && tail[j].subject in frontier && tail[j].parent == x && x !in revoked {
      var j :| 0 <= j < |tail| && tail[j].subject in frontier && tail[j].parent == x && x !in revoked;
      assert 0 <= j + 1 < |remaining| && remaining[j + 1] == tail[j];
    }
  }
}

lemma StepExpandPreservesNoRevoked(
  graph: CapabilityGraph,
  frontier: set<SwiftText>
)
  requires forall r :: r in frontier ==> r !in graph.revoked
  ensures forall r :: r in CapabilityGraph_stepExpand(graph, frontier) ==> r !in graph.revoked
{
  forall r | r in CapabilityGraph_stepExpand(graph, frontier)
    ensures r !in graph.revoked
  {
    ExpandTuplesCharacterization(graph.tuples, frontier, graph.revoked, frontier, r);
  }
}

lemma NoRevokedRoleEverReached(
  graph: CapabilityGraph,
  principal: SwiftText,
  maxHops: int
)
  requires maxHops >= 0
  ensures forall r :: r in CapabilityGraph_reachableRoles(graph, principal, maxHops) ==> r !in graph.revoked
  decreases maxHops
{
  if principal in graph.revoked || maxHops == 0 {
  } else {
    NoRevokedRoleEverReached(graph, principal, maxHops - 1);
    var prev := CapabilityGraph_reachableRoles(graph, principal, maxHops - 1);
    StepExpandPreservesNoRevoked(graph, prev);
  }
}

lemma RevokedPrincipalGetsNoRoles(
  graph: CapabilityGraph,
  principal: SwiftText,
  maxHops: int
)
  requires maxHops >= 0 && principal in graph.revoked
  ensures CapabilityGraph_reachableRoles(graph, principal, maxHops) == {}
{}

lemma RevokedPrincipalUnconditionallyForbidden(
  graph: CapabilityGraph,
  rules: seq<PolicyRule>,
  req: AccessRequest,
  maxHops: int
)
  requires maxHops >= 0 && req.principal in graph.revoked
  ensures CapabilityGraph_authorize(graph, rules, req, maxHops) == forbid()
{}

// ============================================================================
// 4. Revocation Monotonicity & Positive-Policy Non-Interference
// ============================================================================

lemma StepExpandMonotone(
  gSmall: CapabilityGraph,
  gBig: CapabilityGraph,
  fSmall: set<SwiftText>,
  fBig: set<SwiftText>
)
  requires forall t :: t in gSmall.tuples ==> t in gBig.tuples
  requires gBig.revoked <= gSmall.revoked
  requires fSmall <= fBig
  ensures CapabilityGraph_stepExpand(gSmall, fSmall) <= CapabilityGraph_stepExpand(gBig, fBig)
{
  forall x | x in CapabilityGraph_stepExpand(gSmall, fSmall)
    ensures x in CapabilityGraph_stepExpand(gBig, fBig)
  {
    ExpandTuplesCharacterization(gSmall.tuples, fSmall, gSmall.revoked, fSmall, x);
    ExpandTuplesCharacterization(gBig.tuples, fBig, gBig.revoked, fBig, x);
    if x !in fSmall {
      var i :| 0 <= i < |gSmall.tuples|
        && gSmall.tuples[i].subject in fSmall
        && gSmall.tuples[i].parent == x
        && x !in gSmall.revoked;
      var t := gSmall.tuples[i];
      assert t in gBig.tuples;
      var j :| 0 <= j < |gBig.tuples| && gBig.tuples[j] == t;
      assert gBig.tuples[j].subject in fBig && gBig.tuples[j].parent == x && x !in gBig.revoked;
    }
  }
}

lemma ReachableRolesMonotone(
  gSmall: CapabilityGraph,
  gBig: CapabilityGraph,
  principal: SwiftText,
  maxHops: int
)
  requires maxHops >= 0
  requires forall t :: t in gSmall.tuples ==> t in gBig.tuples
  requires gBig.revoked <= gSmall.revoked
  ensures CapabilityGraph_reachableRoles(gSmall, principal, maxHops)
          <= CapabilityGraph_reachableRoles(gBig, principal, maxHops)
  decreases maxHops
{
  if principal in gSmall.revoked {
    RevokedPrincipalGetsNoRoles(gSmall, principal, maxHops);
  } else if maxHops == 0 {
    assert principal !in gBig.revoked;
  } else {
    assert principal !in gBig.revoked;
    ReachableRolesMonotone(gSmall, gBig, principal, maxHops - 1);
    var pSmall := CapabilityGraph_reachableRoles(gSmall, principal, maxHops - 1);
    var pBig := CapabilityGraph_reachableRoles(gBig, principal, maxHops - 1);
    StepExpandMonotone(gSmall, gBig, pSmall, pBig);
  }
}

lemma RevokingEntityShrinksRoles(
  graph: CapabilityGraph,
  entity: SwiftText,
  principal: SwiftText,
  maxHops: int
)
  requires maxHops >= 0
  ensures CapabilityGraph_reachableRoles(CapabilityGraph_revoking(graph, entity), principal, maxHops)
          <= CapabilityGraph_reachableRoles(graph, principal, maxHops)
{
  ReachableRolesMonotone(CapabilityGraph_revoking(graph, entity), graph, principal, maxHops);
}

lemma RemovingTupleShrinksRoles(
  graph: CapabilityGraph,
  target: RelationTuple,
  principal: SwiftText,
  maxHops: int
)
  requires maxHops >= 0
  ensures CapabilityGraph_reachableRoles(CapabilityGraph_removingTuple(graph, target), principal, maxHops)
          <= CapabilityGraph_reachableRoles(graph, principal, maxHops)
{
  var shrunk := CapabilityGraph_removingTuple(graph, target);
  ReachableRolesMonotone(shrunk, graph, principal, maxHops);
}

lemma MonotoneExprPreservedBySuperset(
  e: PolicyExpr,
  req: AccessRequest,
  rSmall: set<SwiftText>,
  rBig: set<SwiftText>
)
  requires PolicyExpr_isMonotoneInRoles(e)
  requires rSmall <= rBig
  requires PolicyExpr_evaluate(e, req, rSmall)
  ensures PolicyExpr_evaluate(e, req, rBig)
  decreases e
{
  match e {
    case always() => {}
    case never() => {}
    case hasPrincipal(_) => {}
    case hasAction(_) => {}
    case hasResource(_) => {}
    case hasRole(_) => {}
    case hasTag(_) => {}
    case not(_) => {}
    case and(l, r) => {
      MonotoneExprPreservedBySuperset(l, req, rSmall, rBig);
      MonotoneExprPreservedBySuperset(r, req, rSmall, rBig);
    }
    case or(l, r) => {
      if PolicyExpr_evaluate(l, req, rSmall) {
        MonotoneExprPreservedBySuperset(l, req, rSmall, rBig);
      } else {
        MonotoneExprPreservedBySuperset(r, req, rSmall, rBig);
      }
    }
  }
}

ghost predicate PositiveAllowOnlyPolicies(rules: seq<PolicyRule>)
{
  forall i :: 0 <= i < |rules| ==>
    rules[i].effect == allow() && PolicyExpr_isMonotoneInRoles(rules[i].condition)
}

// Least-Privilege Non-Interference Theorem:
// Under positive monotone allow policies, revoking ANY entity (principal or
// intermediate group) or deleting ANY delegation tuple can NEVER escalate
// privilege (if access is permitted after revocation, it was permitted before).
lemma RevocationNonInterference(
  graph: CapabilityGraph,
  rules: seq<PolicyRule>,
  entity: SwiftText,
  target: RelationTuple,
  req: AccessRequest,
  maxHops: int
)
  requires maxHops >= 0
  requires PositiveAllowOnlyPolicies(rules)
  ensures CapabilityGraph_authorize(CapabilityGraph_revoking(graph, entity), rules, req, maxHops) == permit()
          ==> CapabilityGraph_authorize(graph, rules, req, maxHops) == permit()
  ensures CapabilityGraph_authorize(CapabilityGraph_removingTuple(graph, target), rules, req, maxHops) == permit()
          ==> CapabilityGraph_authorize(graph, rules, req, maxHops) == permit()
{
  var gRev := CapabilityGraph_revoking(graph, entity);
  if CapabilityGraph_authorize(gRev, rules, req, maxHops) == permit() {
    var rSmall := CapabilityGraph_reachableRoles(gRev, req.principal, maxHops);
    var rBig := CapabilityGraph_reachableRoles(graph, req.principal, maxHops);
    RevokingEntityShrinksRoles(graph, entity, req.principal, maxHops);
    var i :| 0 <= i < |rules| && rules[i].effect == allow() && PolicyRule_matches(rules[i], req, rSmall);
    MonotoneExprPreservedBySuperset(rules[i].condition, req, rSmall, rBig);
    assert PolicyRule_matches(rules[i], req, rBig);
  }

  var gRem := CapabilityGraph_removingTuple(graph, target);
  if CapabilityGraph_authorize(gRem, rules, req, maxHops) == permit() {
    var rSmall := CapabilityGraph_reachableRoles(gRem, req.principal, maxHops);
    var rBig := CapabilityGraph_reachableRoles(graph, req.principal, maxHops);
    RemovingTupleShrinksRoles(graph, target, req.principal, maxHops);
    var i :| 0 <= i < |rules| && rules[i].effect == allow() && PolicyRule_matches(rules[i], req, rSmall);
    MonotoneExprPreservedBySuperset(rules[i].condition, req, rSmall, rBig);
    assert PolicyRule_matches(rules[i], req, rBig);
  }
}
