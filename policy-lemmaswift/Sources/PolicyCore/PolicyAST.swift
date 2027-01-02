// Recursive Policy AST, Algebraic Optimizer/Compiler, and Deny-Overrides Evaluator.

public enum Effect: String, Codable, Equatable, Hashable, Sendable {
  case allow
  case deny
}

public enum Decision: String, Codable, Equatable, Hashable, Sendable {
  case permit
  case forbid
  case notApplicable
}

public struct AccessRequest: Codable, Equatable, Hashable, Sendable {
  public let principal: String
  public let action: String
  public let resource: String
  public let environmentTags: Set<String>

  public init(
    principal: String,
    action: String,
    resource: String,
    environmentTags: Set<String>
  ) {
    self.principal = principal
    self.action = action
    self.resource = resource
    self.environmentTags = environmentTags
  }
}

public indirect enum PolicyExpr: Codable, Equatable, Hashable, Sendable {
  case always
  case never
  case hasPrincipal(String)
  case hasAction(String)
  case hasResource(String)
  case hasRole(String)
  case hasTag(String)
  case not(PolicyExpr)
  case and(PolicyExpr, PolicyExpr)
  case or(PolicyExpr, PolicyExpr)

  //@ verify
  //@ pure
  public func evaluate(request: AccessRequest, roles: Set<String>) -> Bool {
    switch self {
    case .always:
      return true
    case .never:
      return false
    case .hasPrincipal(let p):
      return request.principal == p
    case .hasAction(let a):
      return request.action == a
    case .hasResource(let r):
      return request.resource == r
    case .hasRole(let role):
      return roles.contains(role)
    case .hasTag(let tag):
      return request.environmentTags.contains(tag)
    case .not(let inner):
      return !inner.evaluate(request: request, roles: roles)
    case .and(let lhs, let rhs):
      return lhs.evaluate(request: request, roles: roles) && rhs.evaluate(request: request, roles: roles)
    case .or(let lhs, let rhs):
      return lhs.evaluate(request: request, roles: roles) || rhs.evaluate(request: request, roles: roles)
    }
  }

  // Positive (negation-free) expressions are monotone in `roles`: revoking a role
  // can never flip evaluation from false to true.
  //@ verify
  //@ pure
  public var isMonotoneInRoles: Bool {
    switch self {
    case .always, .never, .hasPrincipal(_), .hasAction(_), .hasResource(_), .hasRole(_), .hasTag(_):
      return true
    case .not(_):
      return false
    case .and(let lhs, let rhs):
      return lhs.isMonotoneInRoles && rhs.isMonotoneInRoles
    case .or(let lhs, let rhs):
      return lhs.isMonotoneInRoles && rhs.isMonotoneInRoles
    }
  }

  // Semantics-preserving algebraic simplifier & constant folder.
  //@ verify
  //@ pure
  public func simplify() -> PolicyExpr {
    switch self {
    case .always, .never, .hasPrincipal(_), .hasAction(_), .hasResource(_), .hasRole(_), .hasTag(_):
      return self
    case .not(let inner):
      let s = inner.simplify()
      switch s {
      case .always:
        return .never
      case .never:
        return .always
      case .not(let innerInner):
        return innerInner
      default:
        return .not(s)
      }
    case .and(let lhs, let rhs):
      let sl = lhs.simplify()
      let sr = rhs.simplify()
      if sl == .never || sr == .never {
        return .never
      }
      if sl == .always {
        return sr
      }
      if sr == .always {
        return sl
      }
      if sl == sr {
        return sl
      }
      return .and(sl, sr)
    case .or(let lhs, let rhs):
      let sl = lhs.simplify()
      let sr = rhs.simplify()
      if sl == .always || sr == .always {
        return .always
      }
      if sl == .never {
        return sr
      }
      if sr == .never {
        return sl
      }
      if sl == sr {
        return sl
      }
      return .or(sl, sr)
    }
  }
}

public struct PolicyRule: Codable, Equatable, Hashable, Sendable {
  public let id: String
  public let effect: Effect
  public let condition: PolicyExpr

  public init(id: String, effect: Effect, condition: PolicyExpr) {
    self.id = id
    self.effect = effect
    self.condition = condition
  }

  //@ contract Returns true if and only if this rule's condition evaluates to true for request and roles.
  //@ verify
  //@ pure
  //@ ensures \result == condition.evaluate(request: request, roles: roles)
  public func matches(request: AccessRequest, roles: Set<String>) -> Bool {
    condition.evaluate(request: request, roles: roles)
  }

  //@ contract Returns a copy of this rule with the same id and effect and its condition simplified via condition.simplify().
  //@ verify
  //@ pure
  //@ ensures \result.id == id && \result.effect == effect && \result.condition == condition.simplify()
  public func compiled() -> PolicyRule {
    PolicyRule(id: id, effect: effect, condition: condition.simplify())
  }
}

// Deny-Overrides Policy Set Evaluator (AWS IAM / Cedar semantics).
// Explicit deny always overrides any allow; if no rule matches, returns .notApplicable.
//@ contract Evaluates rules under deny-overrides semantics: returns .forbid if any matching .deny rule exists, else .permit if any matching .allow rule exists, else .notApplicable.
//@ verify
//@ pure
//@ ensures rules.contains { $0.effect == .deny && $0.matches(request: request, roles: roles) } ==> \result == .forbid
//@ ensures (!rules.contains { $0.effect == .deny && $0.matches(request: request, roles: roles) } && rules.contains { $0.effect == .allow && $0.matches(request: request, roles: roles) }) ==> \result == .permit
//@ ensures (!rules.contains { $0.effect == .deny && $0.matches(request: request, roles: roles) } && !rules.contains { $0.effect == .allow && $0.matches(request: request, roles: roles) }) ==> \result == .notApplicable
public func evaluatePolicySet(
  _ rules: [PolicyRule],
  request: AccessRequest,
  roles: Set<String>
) -> Decision {
  let hasDeny = rules.contains { $0.effect == .deny && $0.matches(request: request, roles: roles) }
  if hasDeny {
    return .forbid
  }
  let hasAllow = rules.contains { $0.effect == .allow && $0.matches(request: request, roles: roles) }
  if hasAllow {
    return .permit
  }
  return .notApplicable
}

// Policy Compiler: simplifies every rule's AST and eliminates dead (.never) rules.
//@ contract Compiles every rule via compiled() and filters out dead rules whose compiled condition is .never.
//@ verify
//@ pure
//@ ensures \result == rules.map { $0.compiled() }.filter { $0.condition != .never }
public func compilePolicySet(_ rules: [PolicyRule]) -> [PolicyRule] {
  rules
    .map { $0.compiled() }
    .filter { $0.condition != .never }
}
