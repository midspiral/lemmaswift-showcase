//@ verify
//@ pure
public func evalLiteral(_ lit: Literal, _ assignment: [Int: Bool]) -> Bool? {
  if let value = assignment[lit.variable] {
    return lit.positive ? value : !value
  }
  return nil
}

//@ verify
//@ pure
public func evalClause(_ clause: [Literal], _ assignment: [Int: Bool]) -> Bool {
  clause.contains(where: { evalLiteral($0, assignment) == true })
}

//@ verify
//@ pure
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

//@ verify
//@ pure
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

//@ verify
//@ pure
//@ requires fuel >= 0
public func solveSAT(_ cnf: [[Literal]], fuel: Int) -> SatResult? {
  dpllSearch(cnf, [:], fuel: fuel)
}
