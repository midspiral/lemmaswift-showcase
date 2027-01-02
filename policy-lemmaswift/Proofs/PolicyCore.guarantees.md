# Guarantees: PolicyCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **8** verified contracts: 8 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `CapabilityGraph.empty` | Returns an empty CapabilityGraph with no tuples and no revoked entities. | ✅ confirmed |
| `CapabilityGraph.revoking` | Returns a copy of this CapabilityGraph with entity added to revoked and tuples unchanged. | ✅ confirmed |
| `CapabilityGraph.removingTuple` | Returns a copy of this CapabilityGraph with all occurrences of target removed from tuples and revoked unchanged. | ✅ confirmed |
| `CapabilityGraph.authorize` | Authorizes request with non-negative maxHops fail-closed: unconditionally returns .forbid when request.principal is revoked, and otherwise returns .permit if and only if evaluatePolicySet returns .permit on reachableRoles(from: request.principal, maxHops: maxHops) (and .forbid otherwise). | ✅ confirmed |
| `PolicyRule.matches` | Returns true if and only if this rule's condition evaluates to true for request and roles. | ✅ confirmed |
| `PolicyRule.compiled` | Returns a copy of this rule with the same id and effect and its condition simplified via condition.simplify(). | ✅ confirmed |
| `evaluatePolicySet` | Evaluates rules under deny-overrides semantics: returns .forbid if any matching .deny rule exists, else .permit if any matching .allow rule exists, else .notApplicable. | ✅ confirmed |
| `compilePolicySet` | Compiles every rule via compiled() and filters out dead rules whose compiled condition is .never. | ✅ confirmed |

## Confirmed Guarantees

**Returns an empty CapabilityGraph with no tuples and no revoked entities.** — `CapabilityGraph.empty`
```swift
public static var empty: CapabilityGraph
  ensures \result.tuples.isEmpty && \result.revoked.isEmpty
```
- Back-translation: The static property `CapabilityGraph.empty` returns a graph whose `tuples` collection is empty and whose `revoked` collection is empty.

**Returns a copy of this CapabilityGraph with entity added to revoked and tuples unchanged.** — `CapabilityGraph.revoking`
```swift
public func revoking(_ entity: String) -> CapabilityGraph
  ensures \result.tuples == tuples && \result.revoked == revoked.union([entity])
```
- Back-translation: Calling `revoking(entity)` returns a graph with the same `tuples` as the original. Its `revoked` collection is the original `revoked` unioned with the single element `entity`. Flag: this probably just restates the implementation. It says nothing about the effect on authorization. It also does not require that `entity` was not already revoked.

**Returns a copy of this CapabilityGraph with all occurrences of target removed from tuples and revoked unchanged.** — `CapabilityGraph.removingTuple`
```swift
public func removingTuple(_ target: RelationTuple) -> CapabilityGraph
  ensures \result.tuples == tuples.filter { $0 != target } && \result.revoked == revoked
```
- Back-translation: Calling `removingTuple(target)` returns a graph whose `tuples` are the original tuples filtered to those not equal to `target`, so every element equal to `target` is excluded. Its `revoked` collection is unchanged. If `target` is not present, the filter removes nothing. Flag: this probably mirrors the implementation, and it makes no claim about how authorization or reachable roles change.

**Authorizes request with non-negative maxHops fail-closed: unconditionally returns .forbid when request.principal is revoked, and otherwise returns .permit if and only if evaluatePolicySet returns .permit on reachableRoles(from: request.principal, maxHops: maxHops) (and .forbid otherwise).** — `CapabilityGraph.authorize`
```swift
public func authorize(
    rules: [PolicyRule],
    request: AccessRequest,
    maxHops: Int
  ) -> Decision
  requires maxHops >= 0
  ensures revoked.contains(request.principal) ==> \result == .forbid
  ensures !revoked.contains(request.principal) ==> (\result == (evaluatePolicySet(rules, request: request, roles: reachableRoles(from: request.principal, maxHops: maxHops)) == .permit ? .permit : .forbid))
```
- Back-translation: Given a non-negative `maxHops`: if the request's principal is in `revoked`, the decision is `forbid`, regardless of the rules. Otherwise, the policy set is evaluated on the request using the roles returned by `reachableRoles(from: principal, maxHops: maxHops)`. The result is `permit` if that evaluation is `permit`, and `forbid` in every other case, including `notApplicable`. The two clauses cover all cases, so the output is fully determined and is always `permit` or `forbid`, never `notApplicable`. Note: the contract says nothing about what `reachableRoles` computes. The revocation check applies only to `request.principal`, not to roles or intermediate entities, as far as this contract states.

**Returns true if and only if this rule's condition evaluates to true for request and roles.** — `PolicyRule.matches`
```swift
public func matches(request: AccessRequest, roles: Set<String>) -> Bool
  ensures \result == condition.evaluate(request: request, roles: roles)
```
- Back-translation: `matches(request, roles)` returns the same Boolean as evaluating the rule's `condition` on that request and role set. The rule's `id` and `effect` are not involved in the stated result. Flag: this is a definitional restatement and says nothing about what condition evaluation means.

**Returns a copy of this rule with the same id and effect and its condition simplified via condition.simplify().** — `PolicyRule.compiled`
```swift
public func compiled() -> PolicyRule
  ensures \result.id == id && \result.effect == effect && \result.condition == condition.simplify()
```
- Back-translation: `compiled()` returns a rule with the same `id` and `effect` as the original, and with a condition equal to `condition.simplify()`. Flag: this mirrors what is likely the implementation. It does not guarantee that the simplified condition evaluates the same as the original, or that it is any simpler.

**Evaluates rules under deny-overrides semantics: returns .forbid if any matching .deny rule exists, else .permit if any matching .allow rule exists, else .notApplicable.** — `evaluatePolicySet`
```swift
public func evaluatePolicySet(
  _ rules: [PolicyRule],
  request: AccessRequest,
  roles: Set<String>
) -> Decision
  ensures rules.contains { $0.effect == .deny && $0.matches(request: request, roles: roles) } ==> \result == .forbid
  ensures (!rules.contains { $0.effect == .deny && $0.matches(request: request, roles: roles) } && rules.contains { $0.effect == .allow && $0.matches(request: request, roles: roles) }) ==> \result == .permit
  ensures (!rules.contains { $0.effect == .deny && $0.matches(request: request, roles: roles) } && !rules.contains { $0.effect == .allow && $0.matches(request: request, roles: roles) }) ==> \result == .notApplicable
```
- Back-translation: Deny overrides allow. If any rule with effect `deny` matches the request and roles, the result is `forbid`. If no deny rule matches but some `allow` rule does, the result is `permit`. If neither a deny rule nor an allow rule matches, the result is `notApplicable`. The three cases are exhaustive and mutually exclusive, so the output is fully determined. An empty rule list gives `notApplicable`.

**Compiles every rule via compiled() and filters out dead rules whose compiled condition is .never.** — `compilePolicySet`
```swift
public func compilePolicySet(_ rules: [PolicyRule]) -> [PolicyRule]
  ensures \result == rules.map { $0.compiled() }.filter { $0.condition != .never }
```
- Back-translation: The result is the input list with each rule replaced by its `compiled()` version, then filtered to keep only rules whose condition is not `.never`. Flag: this likely restates the implementation. It does not guarantee that evaluating the compiled set gives the same decision as evaluating the original set, for any request or roles.

