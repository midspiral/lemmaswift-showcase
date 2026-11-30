import Foundation
import PolicyCore
import SwiftUI

@MainActor
@Observable
final class PolicyLabStore {
  var graph: CapabilityGraph = .empty
  var rules: [PolicyRule] = []
  var principal: String = "alice"
  var action: String = "deploy"
  var resource: String = "prod-db"
  var tags: Set<String> = ["mfa", "corp-vpn"]
  var maxHops: Int = 4
  var newSubject: String = "bob"
  var newParent: String = "prod-deployers"

  let allPrincipals = ["alice", "bob", "carol"]
  let allActions = ["deploy", "read", "delete"]
  let allResources = ["prod-db", "staging-api", "audit-log"]
  let allTags = ["mfa", "corp-vpn", "break-glass"]

  init() {
    loadDefaultOrg()
  }

  var request: AccessRequest {
    AccessRequest(
      principal: principal,
      action: action,
      resource: resource,
      environmentTags: tags
    )
  }

  var compiledRules: [PolicyRule] {
    compilePolicySet(rules)
  }

  var reachableRoles: [String] {
    graph.reachableRoles(from: principal, maxHops: maxHops).sorted()
  }

  var rawDecision: Decision {
    graph.authorize(rules: rules, request: request, maxHops: maxHops)
  }

  var compiledDecision: Decision {
    graph.authorize(rules: compiledRules, request: request, maxHops: maxHops)
  }

  var knownEntities: [String] {
    var set = Set(allPrincipals)
    for t in graph.tuples {
      set.insert(t.subject)
      set.insert(t.parent)
    }
    set.formUnion(graph.revoked)
    return set.sorted()
  }

  func toggleRevoked(_ entity: String) {
    if graph.revoked.contains(entity) {
      var next = graph.revoked
      next.remove(entity)
      graph = CapabilityGraph(tuples: graph.tuples, revoked: next)
    } else {
      graph = graph.revoking(entity)
    }
  }

  func removeTuple(_ tuple: RelationTuple) {
    graph = graph.removingTuple(tuple)
  }

  func addTuple(subject: String, parent: String) {
    let s = subject.trimmingCharacters(in: .whitespacesAndNewlines)
    let p = parent.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !s.isEmpty, !p.isEmpty else { return }
    let t = RelationTuple(subject: s, parent: p)
    if !graph.tuples.contains(t) {
      graph = CapabilityGraph(tuples: graph.tuples + [t], revoked: graph.revoked)
    }
  }

  func toggleTag(_ tag: String) {
    if tags.contains(tag) {
      tags.remove(tag)
    } else {
      tags.insert(tag)
    }
  }

  func loadDefaultOrg() {
    graph = CapabilityGraph(
      tuples: [
        RelationTuple(subject: "alice", parent: "eng-team"),
        RelationTuple(subject: "eng-team", parent: "prod-deployers"),
        RelationTuple(subject: "prod-deployers", parent: "infra-admins"),
        RelationTuple(subject: "infra-admins", parent: "eng-team"),
        RelationTuple(subject: "bob", parent: "contractors"),
        RelationTuple(subject: "contractors", parent: "staging-viewers"),
        RelationTuple(subject: "carol", parent: "security-auditors"),
      ],
      revoked: []
    )
    rules = [
      PolicyRule(
        id: "allow-prod-deploy",
        effect: .allow,
        condition: .and(
          .and(.always, .hasRole("prod-deployers")),
          .or(.never, .and(.hasAction("deploy"), .hasTag("mfa")))
        )
      ),
      PolicyRule(
        id: "allow-staging-read",
        effect: .allow,
        condition: .and(
          .or(.hasRole("staging-viewers"), .hasRole("eng-team")),
          .and(.hasAction("read"), .hasResource("staging-api"))
        )
      ),
      PolicyRule(
        id: "allow-audit-read",
        effect: .allow,
        condition: .and(.hasRole("security-auditors"), .hasResource("audit-log"))
      ),
      PolicyRule(
        id: "dead-legacy-rule",
        effect: .allow,
        condition: .and(.hasPrincipal("bob"), .not(.always))
      ),
      PolicyRule(
        id: "deny-contractors-prod",
        effect: .deny,
        condition: .and(.not(.not(.hasRole("contractors"))), .hasResource("prod-db"))
      ),
    ]
    principal = "alice"
    action = "deploy"
    resource = "prod-db"
    tags = ["mfa", "corp-vpn"]
    maxHops = 4
  }
}

extension PolicyExpr {
  var prettyDescription: String {
    switch self {
    case .always: return "true"
    case .never: return "false"
    case .hasPrincipal(let p): return "principal==\"\(p)\""
    case .hasAction(let a): return "action==\"\(a)\""
    case .hasResource(let r): return "resource==\"\(r)\""
    case .hasRole(let role): return "role(\"\(role)\")"
    case .hasTag(let tag): return "tag(\"\(tag)\")"
    case .not(let inner): return "!\(inner.prettyDescription)"
    case .and(let l, let r): return "(\(l.prettyDescription) && \(r.prettyDescription))"
    case .or(let l, let r): return "(\(l.prettyDescription) || \(r.prettyDescription))"
    }
  }
}
