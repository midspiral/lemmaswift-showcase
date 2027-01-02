//@ contract Returns true if and only if regex r accepts the empty string: false for empty/atom/anyAtom, true for epsilon/star, conjunction for concat, and disjunction for alt.
//@ verify
//@ pure
//@ ensures switch r { case .empty, .atom, .anyAtom: !\result; case .epsilon, .star: \result; case .concat(let a, let b): \result == (nullable(a) && nullable(b)); case .alt(let a, let b): \result == (nullable(a) || nullable(b)) }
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

//@ contract Smart constructor for concatenation: annihilates with .empty, eliminates .epsilon identities on either side, and returns .concat(a, b) otherwise.
//@ verify
//@ pure
//@ ensures (a == .empty || b == .empty) ==> \result == .empty
//@ ensures (a == .epsilon && b != .empty) ==> \result == b
//@ ensures (a != .empty && a != .epsilon && b == .epsilon) ==> \result == a
//@ ensures (a != .empty && a != .epsilon && b != .empty && b != .epsilon) ==> \result == .concat(a, b)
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

//@ contract Smart constructor for alternation: eliminates .empty identities on either side, collapses identical branches (a == b ==> a), and returns .alt(a, b) otherwise.
//@ verify
//@ pure
//@ ensures a == .empty ==> \result == b
//@ ensures (a != .empty && b == .empty) ==> \result == a
//@ ensures (a != .empty && b != .empty && a == b) ==> \result == a
//@ ensures (a != .empty && b != .empty && a != b) ==> \result == .alt(a, b)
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

//@ contract Smart constructor for Kleene star: maps .empty and .epsilon to .epsilon, is idempotent on .star(inner), and returns .star(a) otherwise.
//@ verify
//@ pure
//@ ensures switch a { case .empty, .epsilon: \result == .epsilon; case .star(let inner): \result == .star(inner); case .atom, .anyAtom, .concat, .alt: \result == .star(a) }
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

//@ contract Matches input against regex r from index 0 via matchesFrom(r, input, 0), reducing to nullable(r) when input is empty.
//@ verify
//@ pure
//@ ensures \result == matchesFrom(r, input, 0)
//@ ensures input.isEmpty ==> \result == nullable(r)
public func matches(_ r: Regex, _ input: [Int]) -> Bool {
  matchesFrom(r, input, 0)
}
