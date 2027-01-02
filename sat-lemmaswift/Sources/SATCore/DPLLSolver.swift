//@ contract Evaluates a literal under assignment: returns nil when lit.variable is unassigned, the assigned Bool when lit.positive is true, and its negation when lit.positive is false.
//@ verify
//@ pure
//@ ensures switch assignment[lit.variable] { case .some(let v): \result == (lit.positive ? v : !v); case .none: \result == nil }
public func evalLiteral(_ lit: Literal, _ assignment: [Int: Bool]) -> Bool? {
  if let value = assignment[lit.variable] {
    return lit.positive ? value : !value
  }
  return nil
}

//@ contract Returns true if and only if at least one literal in clause evaluates to true under assignment.
//@ verify
//@ pure
//@ ensures \result == clause.contains(where: { evalLiteral($0, assignment) == true })
public func evalClause(_ clause: [Literal], _ assignment: [Int: Bool]) -> Bool {
  clause.contains(where: { evalLiteral($0, assignment) == true })
}

//@ contract Returns true if and only if every clause in cnf is satisfied under assignment.
//@ verify
//@ pure
//@ ensures \result == cnf.allSatisfy { evalClause($0, assignment) }
public func evalCNF(_ cnf: [[Literal]], _ assignment: [Int: Bool]) -> Bool {
  cnf.allSatisfy { evalClause($0, assignment) }
}

//@ verify
//@ pure
//@ requires 0 <= index && index <= clause.count
//@ decreases clause.count - index
public func firstUnassignedIndex(_ clause: [Literal], _ index: Int, _ assignment: [Int: Bool]) -> Int? {
  if index >= clause.count {
    return nil
  }
  if evalLiteral(clause[index], assignment) == nil {
    return index
  }
  return firstUnassignedIndex(clause, index + 1, assignment)
}

//@ verify
//@ pure
public func classifyClause(_ clause: [Literal], _ assignment: [Int: Bool]) -> ClauseStatus {
  if evalClause(clause, assignment) {
    return .satisfied
  }
  if let firstIdx = firstUnassignedIndex(clause, 0, assignment) {
    if firstIdx >= 0 && firstIdx < clause.count {
      if firstUnassignedIndex(clause, firstIdx + 1, assignment) == nil {
        return .unit(clause[firstIdx])
      }
      return .unresolved
    }
    return .conflict
  }
  return .conflict
}

//@ verify
//@ pure
public func hasConflict(_ cnf: [[Literal]], _ assignment: [Int: Bool]) -> Bool {
  cnf.contains(where: { classifyClause($0, assignment) == .conflict })
}

//@ verify
//@ pure
//@ requires 0 <= index && index <= cnf.count
//@ decreases cnf.count - index
public func findUnitLiteral(_ cnf: [[Literal]], _ index: Int, _ assignment: [Int: Bool]) -> Literal? {
  if index >= cnf.count {
    return nil
  }
  switch classifyClause(cnf[index], assignment) {
  case .unit(let lit):
    return lit
  case .satisfied, .conflict, .unresolved:
    return findUnitLiteral(cnf, index + 1, assignment)
  }
}

//@ verify
//@ pure
//@ requires 0 <= index && index <= cnf.count
//@ decreases cnf.count - index
public func findUnassignedVar(_ cnf: [[Literal]], _ index: Int, _ assignment: [Int: Bool]) -> Int? {
  if index >= cnf.count {
    return nil
  }
  let clause = cnf[index]
  if !evalClause(clause, assignment) {
    if let litIdx = firstUnassignedIndex(clause, 0, assignment) {
      if litIdx >= 0 && litIdx < clause.count {
        return clause[litIdx].variable
      }
    }
  }
  return findUnassignedVar(cnf, index + 1, assignment)
}

//@ contract Returns a copy of assignment with variable mapped to value, preserving all other variable bindings and adding variable to the key set.
//@ verify
//@ pure
//@ ensures \result[variable] == value
//@ ensures Set<Int>(\result.keys) == Set<Int>(assignment.keys).union([variable])
//@ ensures forall(v: int, v != variable ==> \result[v] == assignment[v])
public func assignVar(_ assignment: [Int: Bool], _ variable: Int, _ value: Bool) -> [Int: Bool] {
  var next = assignment
  next[variable] = value
  return next
}

//@ verify
//@ pure
//@ requires fuel >= 0
//@ decreases fuel
public func dpllSearch(_ cnf: [[Literal]], _ assignment: [Int: Bool], fuel: Int) -> SatResult? {
  if hasConflict(cnf, assignment) {
    return .unsat
  }
  if evalCNF(cnf, assignment) {
    return .sat(assignment)
  }
  if fuel <= 0 {
    return nil
  }
  if let unitLit = findUnitLiteral(cnf, 0, assignment) {
    return dpllSearch(cnf, assignVar(assignment, unitLit.variable, unitLit.positive), fuel: fuel - 1)
  }
  if let variable = findUnassignedVar(cnf, 0, assignment) {
    let tryTrue = dpllSearch(cnf, assignVar(assignment, variable, true), fuel: fuel - 1)
    switch tryTrue {
    case .some(let res):
      switch res {
      case .sat(let model):
        return .sat(model)
      case .unsat:
        return dpllSearch(cnf, assignVar(assignment, variable, false), fuel: fuel - 1)
      }
    case .none:
      return nil
    }
  }
  return .unsat
}

//@ contract Solves cnf from the empty assignment with non-negative fuel by delegating to dpllSearch(cnf, [:], fuel: fuel); immediately returns .unsat if cnf has a conflict under [:] and .sat([:]) if conflict-free and already satisfied under [:].
//@ verify
//@ pure
//@ requires fuel >= 0
//@ ensures \result == dpllSearch(cnf, [:], fuel: fuel)
//@ ensures hasConflict(cnf, [:]) ==> \result == .unsat
//@ ensures (!hasConflict(cnf, [:]) && evalCNF(cnf, [:])) ==> \result == .sat([:])
public func solveSAT(_ cnf: [[Literal]], fuel: Int) -> SatResult? {
  dpllSearch(cnf, [:], fuel: fuel)
}
