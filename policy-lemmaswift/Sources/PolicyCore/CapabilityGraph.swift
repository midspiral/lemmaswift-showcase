// Zanzibar-Lite ReBAC / Capability Delegation Graph.
// Computes cycle-safe transitive role/group reachability with global revocation,
// and combines reachability with Deny-Overrides policy evaluation.

public struct RelationTuple: Codable, Equatable, Hashable, Sendable {
  public let subject: String
  public let parent: String

  public init(subject: String, parent: String) {
    self.subject = subject
    self.parent = parent
  }
}

public struct CapabilityGraph: Codable, Equatable, Hashable, Sendable {
  public let tuples: [RelationTuple]
  public let revoked: Set<String>

  public init(tuples: [RelationTuple], revoked: Set<String>) {
    self.tuples = tuples
    self.revoked = revoked
  }

  //@ contract Returns an empty CapabilityGraph with no tuples and no revoked entities.
  //@ verify
  //@ pure
  //@ ensures \result.tuples.isEmpty && \result.revoked.isEmpty
  public static var empty: CapabilityGraph {
    CapabilityGraph(tuples: [], revoked: [])
  }

  //@ contract Returns a copy of this CapabilityGraph with entity added to revoked and tuples unchanged.
  //@ verify
  //@ pure
  //@ ensures \result.tuples == tuples && \result.revoked == revoked.union([entity])
  public func revoking(_ entity: String) -> CapabilityGraph {
    var next = revoked
    next.insert(entity)
    return CapabilityGraph(tuples: tuples, revoked: next)
  }

  //@ contract Returns a copy of this CapabilityGraph with all occurrences of target removed from tuples and revoked unchanged.
  //@ verify
  //@ pure
  //@ ensures \result.tuples == tuples.filter { $0 != target } && \result.revoked == revoked
  public func removingTuple(_ target: RelationTuple) -> CapabilityGraph {
    CapabilityGraph(
      tuples: tuples.filter { $0 != target },
      revoked: revoked
    )
  }

  // Single hop expansion over non-revoked delegation edges (pure recursive fold
  // over `tuples` so Dafny can reason directly by induction without loop slots).
  //@ verify
  //@ pure
  //@ decreases remaining.count
  public static func expandTuples(
    _ remaining: [RelationTuple],
    frontier: Set<String>,
    revoked: Set<String>,
    accumulated: Set<String>
  ) -> Set<String> {
    if remaining.isEmpty {
      return accumulated
    }
    let head = remaining[0]
    let tail = Array(remaining.dropFirst(1))
    if frontier.contains(head.subject) && !revoked.contains(head.parent) {
      return CapabilityGraph.expandTuples(
        tail,
        frontier: frontier,
        revoked: revoked,
        accumulated: accumulated.union([head.parent])
      )
    } else {
      return CapabilityGraph.expandTuples(
        tail,
        frontier: frontier,
        revoked: revoked,
        accumulated: accumulated
      )
    }
  }

  //@ verify
  //@ pure
  public func stepExpand(_ frontier: Set<String>) -> Set<String> {
    CapabilityGraph.expandTuples(tuples, frontier: frontier, revoked: revoked, accumulated: frontier)
  }

  // Cycle-safe bounded transitive closure of roles/groups reachable from `principal`.
  // Revoked principals immediately yield an empty role set.
  //@ verify
  //@ pure
  //@ requires maxHops >= 0
  //@ decreases maxHops
  public func reachableRoles(from principal: String, maxHops: Int) -> Set<String> {
    if revoked.contains(principal) {
      return []
    }
    if maxHops == 0 {
      return [principal]
    }
    let prev = reachableRoles(from: principal, maxHops: maxHops - 1)
    return stepExpand(prev)
  }

  // Full end-to-end authorization entry point:
  // 1. Revoked principals are unconditionally forbidden (fail-closed kill-switch).
  // 2. Computes transitive non-revoked roles up to `maxHops`.
  // 3. Evaluates policy set under Deny-Overrides, failing closed (.notApplicable -> .forbid).
  //@ contract Authorizes request with non-negative maxHops fail-closed: unconditionally returns .forbid when request.principal is revoked, and otherwise returns .permit if and only if evaluatePolicySet returns .permit on reachableRoles(from: request.principal, maxHops: maxHops) (and .forbid otherwise).
  //@ verify
  //@ pure
  //@ requires maxHops >= 0
  //@ ensures revoked.contains(request.principal) ==> \result == .forbid
  //@ ensures !revoked.contains(request.principal) ==> (\result == (evaluatePolicySet(rules, request: request, roles: reachableRoles(from: request.principal, maxHops: maxHops)) == .permit ? .permit : .forbid))
  public func authorize(
    rules: [PolicyRule],
    request: AccessRequest,
    maxHops: Int
  ) -> Decision {
    if revoked.contains(request.principal) {
      return .forbid
    }
    let roles = reachableRoles(from: request.principal, maxHops: maxHops)
    let raw = evaluatePolicySet(rules, request: request, roles: roles)
    if raw == .permit {
      return .permit
    }
    return .forbid
  }
}
