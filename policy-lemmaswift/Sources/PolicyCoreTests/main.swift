import Foundation
import PolicyCore

// Build a cyclic Zanzibar-lite org graph:
// alice -> eng-team -> prod-deployers -> infra-admins -> eng-team (cycle!)
// bob -> contractors -> staging-viewers
let graph = CapabilityGraph(
  tuples: [
    RelationTuple(subject: "alice", parent: "eng-team"),
    RelationTuple(subject: "eng-team", parent: "prod-deployers"),
    RelationTuple(subject: "prod-deployers", parent: "infra-admins"),
    RelationTuple(subject: "infra-admins", parent: "eng-team"),
    RelationTuple(subject: "bob", parent: "contractors"),
    RelationTuple(subject: "contractors", parent: "staging-viewers"),
  ],
  revoked: []
)

// Redundant + dead + double-negated policy rules to test optimizer & deny-overrides
let rules: [PolicyRule] = [
  PolicyRule(
    id: "allow-prod-deploy",
    effect: .allow,
    condition: .and(
      .and(.always, .hasRole("prod-deployers")),
      .or(.never, .and(.hasAction("deploy"), .hasTag("mfa")))
    )
  ),
  PolicyRule(
    id: "dead-rule",
    effect: .allow,
    condition: .and(.hasPrincipal("bob"), .not(.always))
  ),
  PolicyRule(
    id: "deny-contractors-prod",
    effect: .deny,
    condition: .and(.not(.not(.hasRole("contractors"))), .hasResource("prod-db"))
  ),
]

let compiled = compilePolicySet(rules)
precondition(compiled.count == 2, "Dead rule should be eliminated")

// 1. Alice deploys to prod with MFA -> permitted
let aliceReq = AccessRequest(
  principal: "alice",
  action: "deploy",
  resource: "prod-db",
  environmentTags: ["mfa", "corp-vpn"]
)
precondition(graph.authorize(rules: rules, request: aliceReq, maxHops: 4) == .permit)
precondition(graph.authorize(rules: compiled, request: aliceReq, maxHops: 4) == .permit)

// 2. Revoking intermediate group `eng-team` kills Alice's derived access!
let revokedGroup = graph.revoking("eng-team")
precondition(!revokedGroup.reachableRoles(from: "alice", maxHops: 4).contains("prod-deployers"))
precondition(revokedGroup.authorize(rules: rules, request: aliceReq, maxHops: 4) == .forbid)

// 3. Revoking Alice directly forbids unconditionally
let revokedAlice = graph.revoking("alice")
precondition(revokedAlice.reachableRoles(from: "alice", maxHops: 4).isEmpty)
precondition(revokedAlice.authorize(rules: rules, request: aliceReq, maxHops: 4) == .forbid)

// 4. Deny overrides Allow even if Bob is added to prod-deployers
let bobBoth = CapabilityGraph(
  tuples: graph.tuples + [RelationTuple(subject: "bob", parent: "prod-deployers")],
  revoked: []
)
let bobReq = AccessRequest(
  principal: "bob",
  action: "deploy",
  resource: "prod-db",
  environmentTags: ["mfa"]
)
precondition(bobBoth.authorize(rules: rules, request: bobReq, maxHops: 4) == .forbid)
precondition(bobBoth.authorize(rules: compiled, request: bobReq, maxHops: 4) == .forbid)

// 5. Codable JSON round-trip
let data = try JSONEncoder().encode(compiled)
let decoded = try JSONDecoder().decode([PolicyRule].self, from: data)
precondition(decoded == compiled)

print("PolicyCoreTests passed! Cycle-safe ReBAC, dead-rule compiler (3 -> 2 rules), deny-overrides, revocation kill-switch, and Codable OK.")
