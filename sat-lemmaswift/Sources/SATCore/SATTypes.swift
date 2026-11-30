public struct Literal: Equatable, Hashable, Sendable {
  public let variable: Int
  public let positive: Bool

  public init(variable: Int, positive: Bool) {
    self.variable = variable
    self.positive = positive
  }

  //@ verify
  //@ pure
  public func negated() -> Literal {
    Literal(variable: variable, positive: !positive)
  }
}

public enum ClauseStatus: Equatable, Hashable, Sendable {
  case satisfied
  case conflict
  case unit(Literal)
  case unresolved
}

public enum SatResult: Equatable, Hashable, Sendable {
  case sat([Int: Bool])
  case unsat
}
