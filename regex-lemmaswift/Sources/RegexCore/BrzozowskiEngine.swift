//@ verify
//@ pure
public func nullable(_ r: Regex) -> Bool {
  switch r {
  case .empty, .atom(_), .anyAtom:
    return false
  case .epsilon, .star(_):
    return true
  case .concat(let a, let b):
    return nullable(a) && nullable(b)
  case .alt(let a, let b):
    return nullable(a) || nullable(b)
  }
}

//@ verify
//@ pure
public func mkConcat(_ a: Regex, _ b: Regex) -> Regex {
  switch a {
  case .empty:
    return .empty
  case .epsilon:
    return b
  case .atom(_), .anyAtom, .concat(_, _), .alt(_, _), .star(_):
    switch b {
    case .empty:
      return .empty
    case .epsilon:
      return a
    case .atom(_), .anyAtom, .concat(_, _), .alt(_, _), .star(_):
      return .concat(a, b)
    }
  }
}

//@ verify
//@ pure
public func mkAlt(_ a: Regex, _ b: Regex) -> Regex {
  switch a {
  case .empty:
    return b
  case .epsilon, .atom(_), .anyAtom, .concat(_, _), .alt(_, _), .star(_):
    switch b {
    case .empty:
      return a
    case .epsilon, .atom(_), .anyAtom, .concat(_, _), .alt(_, _), .star(_):
      return a == b ? a : .alt(a, b)
    }
  }
}

//@ verify
//@ pure
public func mkStar(_ a: Regex) -> Regex {
  switch a {
  case .empty, .epsilon:
    return .epsilon
  case .star(let inner):
    return .star(inner)
  case .atom(_), .anyAtom, .concat(_, _), .alt(_, _):
    return .star(a)
  }
}

//@ verify
//@ pure
public func derivative(_ r: Regex, by c: Int) -> Regex {
  switch r {
  case .empty, .epsilon:
    return .empty
  case .atom(let x):
    return x == c ? .epsilon : .empty
  case .anyAtom:
    return .epsilon
  case .alt(let a, let b):
    return mkAlt(derivative(a, by: c), derivative(b, by: c))
  case .concat(let a, let b):
    let da = mkConcat(derivative(a, by: c), b)
    return nullable(a) ? mkAlt(da, derivative(b, by: c)) : da
  case .star(let a):
    return mkConcat(derivative(a, by: c), mkStar(a))
  }
}

//@ verify
//@ pure
//@ requires 0 <= index && index <= input.count
//@ decreases input.count - index
public func matchesFrom(_ r: Regex, _ input: [Int], _ index: Int) -> Bool {
  if index >= input.count {
    return nullable(r)
  }
  return matchesFrom(derivative(r, by: input[index]), input, index + 1)
}

//@ verify
//@ pure
public func matches(_ r: Regex, _ input: [Int]) -> Bool {
  matchesFrom(r, input, 0)
}
