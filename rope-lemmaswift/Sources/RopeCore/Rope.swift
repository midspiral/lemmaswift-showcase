// Generic AVL-Balanced Rope Text Buffer (Value-Semantics Core).
// Supports O(1) cached length/height, O(log n) indexed element access,
// AVL-balanced concatenation (Adams/Tarjan join), split, insert, and delete.

public indirect enum Rope<Element: Equatable>: Equatable {
  case empty
  case leaf([Element])
  case branch(left: Rope<Element>, right: Rope<Element>, leftWeight: Int, totalLength: Int, height: Int)

  //@ contract Returns 0 for .empty, elements.count for .leaf, and the cached totalLength for .branch.
  //@ verify
  //@ pure
  //@ ensures switch self { case .empty: \result == 0; case .leaf(let elements): \result == elements.count; case .branch(_, _, _, let totalLength, _): \result == totalLength }
  public var length: Int {
    switch self {
    case .empty:
      return 0
    case .leaf(let elements):
      return elements.count
    case .branch(_, _, _, let totalLength, _):
      return totalLength
    }
  }

  //@ contract Returns 0 for .empty, 1 for .leaf, and the cached height for .branch.
  //@ verify
  //@ pure
  //@ ensures switch self { case .empty: \result == 0; case .leaf: \result == 1; case .branch(_, _, _, _, let h): \result == h }
  public var height: Int {
    switch self {
    case .empty:
      return 0
    case .leaf(_):
      return 1
    case .branch(_, _, _, _, let h):
      return h
    }
  }

  //@ contract Returns true if and only if the rope is .empty, a .leaf with empty elements, or a .branch with totalLength == 0.
  //@ verify
  //@ pure
  //@ ensures switch self { case .empty: \result; case .leaf(let elements): \result == elements.isEmpty; case .branch(_, _, _, let totalLength, _): \result == (totalLength == 0) }
  public var isEmpty: Bool {
    switch self {
    case .empty:
      return true
    case .leaf(let elements):
      return elements.isEmpty
    case .branch(_, _, _, let totalLength, _):
      return totalLength == 0
    }
  }

  //@ contract Returns 0 for .empty or .leaf, and left.height - right.height for .branch.
  //@ verify
  //@ pure
  //@ ensures switch self { case .empty, .leaf: \result == 0; case .branch(let left, let right, _, _, _): \result == left.height - right.height }
  public var balanceFactor: Int {
    switch self {
    case .empty:
      return 0
    case .leaf(_):
      return 0
    case .branch(let left, let right, _, _, _):
      return left.height - right.height
    }
  }

  //@ verify
  //@ pure
  public var isWellFormed: Bool {
    switch self {
    case .empty:
      return true
    case .leaf(let elements):
      return !elements.isEmpty
    case .branch(let left, let right, let leftWeight, let totalLength, let h):
      let maxChild = left.height >= right.height ? left.height : right.height
      return left.isWellFormed
        && right.isWellFormed
        && left.length > 0
        && right.length > 0
        && leftWeight == left.length
        && totalLength == left.length + right.length
        && h == 1 + maxChild
    }
  }

  //@ verify
  //@ pure
  public var isBalanced: Bool {
    switch self {
    case .empty:
      return true
    case .leaf(_):
      return true
    case .branch(let left, let right, _, _, _):
      let diff = left.height - right.height
      return -1 <= diff && diff <= 1 && left.isBalanced && right.isBalanced
    }
  }

  //@ verify
  //@ pure
  public func flatten() -> [Element] {
    switch self {
    case .empty:
      return []
    case .leaf(let elements):
      return elements
    case .branch(let left, let right, _, _, _):
      return left.flatten() + right.flatten()
    }
  }

  //@ contract Constructs a well-formed, balanced Rope from elements: .empty if elements is empty, or .leaf(elements) otherwise, with length == elements.count.
  //@ verify
  //@ pure
  //@ ensures \result.isWellFormed && \result.isBalanced && \result.length == elements.count
  //@ ensures elements.isEmpty ==> \result == .empty
  //@ ensures !elements.isEmpty ==> \result == .leaf(elements)
  public static func fromArray(_ elements: [Element]) -> Rope<Element> {
    if elements.isEmpty {
      return .empty
    }
    return .leaf(elements)
  }

  //@ verify
  //@ pure
  public static func makeBranch(_ left: Rope<Element>, _ right: Rope<Element>) -> Rope<Element> {
    if left.isEmpty {
      return right
    }
    if right.isEmpty {
      return left
    }
    let lh = left.height
    let rh = right.height
    let maxH = lh >= rh ? lh : rh
    return .branch(
      left: left,
      right: right,
      leftWeight: left.length,
      totalLength: left.length + right.length,
      height: 1 + maxH
    )
  }

  //@ verify
  //@ pure
  public static func rotateLeft(_ node: Rope<Element>) -> Rope<Element> {
    switch node {
    case .branch(let a, let right, _, _, _):
      switch right {
      case .branch(let b, let c, _, _, _):
        return Rope.makeBranch(Rope.makeBranch(a, b), c)
      case .empty, .leaf(_):
        return node
      }
    case .empty, .leaf(_):
      return node
    }
  }

  //@ verify
  //@ pure
  public static func rotateRight(_ node: Rope<Element>) -> Rope<Element> {
    switch node {
    case .branch(let left, let c, _, _, _):
      switch left {
      case .branch(let a, let b, _, _, _):
        return Rope.makeBranch(a, Rope.makeBranch(b, c))
      case .empty, .leaf(_):
        return node
      }
    case .empty, .leaf(_):
      return node
    }
  }

  // Rebalances a branch whose children differ in height by at most 2.
  //@ verify
  //@ pure
  public static func balance(_ left: Rope<Element>, _ right: Rope<Element>) -> Rope<Element> {
    let diff = left.height - right.height
    if diff > 1 {
      switch left {
      case .branch(let ll, let lr, _, _, _):
        if lr.height > ll.height {
          return Rope.rotateRight(Rope.makeBranch(Rope.rotateLeft(left), right))
        } else {
          return Rope.rotateRight(Rope.makeBranch(left, right))
        }
      case .empty, .leaf(_):
        return Rope.makeBranch(left, right)
      }
    } else if diff < -1 {
      switch right {
      case .branch(let rl, let rr, _, _, _):
        if rl.height > rr.height {
          return Rope.rotateLeft(Rope.makeBranch(left, Rope.rotateRight(right)))
        } else {
          return Rope.rotateLeft(Rope.makeBranch(left, right))
        }
      case .empty, .leaf(_):
        return Rope.makeBranch(left, right)
      }
    } else {
      return Rope.makeBranch(left, right)
    }
  }

  // AVL-balanced concatenation (Adams/Tarjan join).
  //@ verify
  //@ pure
  public func concat(_ other: Rope<Element>) -> Rope<Element> {
    if self.isEmpty {
      return other
    }
    if other.isEmpty {
      return self
    }
    if self.height > other.height + 1 {
      switch self {
      case .branch(let l, let r, _, _, _):
        return Rope.balance(l, r.concat(other))
      case .empty, .leaf(_):
        return Rope.makeBranch(self, other)
      }
    } else if other.height > self.height + 1 {
      switch other {
      case .branch(let l, let r, _, _, _):
        return Rope.balance(self.concat(l), r)
      case .empty, .leaf(_):
        return Rope.makeBranch(self, other)
      }
    } else {
      return Rope.makeBranch(self, other)
    }
  }

  // O(log n) indexed element lookup using cached leftWeight.
  //@ verify
  //@ pure
  //@ requires isWellFormed
  public func element(at index: Int) -> Element? {
    if index < 0 || index >= length {
      return nil
    }
    switch self {
    case .empty:
      return nil
    case .leaf(let elements):
      return elements[index]
    case .branch(let left, let right, let leftWeight, _, _):
      if index < leftWeight {
        return left.element(at: index)
      } else {
        return right.element(at: index - leftWeight)
      }
    }
  }

  // O(log n) split into (prefix, suffix) at `index`.
  //@ verify
  //@ pure
  //@ requires isWellFormed && 0 <= index && index <= length
  public func split(at index: Int) -> (Rope<Element>, Rope<Element>) {
    if index == 0 {
      return (.empty, self)
    }
    if index == length {
      return (self, .empty)
    }
    switch self {
    case .empty:
      return (.empty, .empty)
    case .leaf(let elements):
      let leftSlice = Array(elements[0..<index])
      let rightSlice = Array(elements[index..<elements.count])
      return (Rope.fromArray(leftSlice), Rope.fromArray(rightSlice))
    case .branch(let left, let right, let leftWeight, _, _):
      if index < leftWeight {
        let (ll, lr) = left.split(at: index)
        return (ll, lr.concat(right))
      } else if index == leftWeight {
        return (left, right)
      } else {
        let (rl, rr) = right.split(at: index - leftWeight)
        return (left.concat(rl), rr)
      }
    }
  }

  //@ verify
  //@ pure
  //@ requires isWellFormed && 0 <= index && index <= length
  public func insert(_ chunk: [Element], at index: Int) -> Rope<Element> {
    if chunk.isEmpty {
      return self
    }
    let (prefix, suffix) = split(at: index)
    return prefix.concat(Rope.fromArray(chunk)).concat(suffix)
  }

  //@ verify
  //@ pure
  //@ requires isWellFormed && 0 <= start && 0 <= count && start + count <= length
  public func delete(from start: Int, count: Int) -> Rope<Element> {
    if count == 0 {
      return self
    }
    let (prefix, _) = split(at: start)
    let (_, suffix) = split(at: start + count)
    return prefix.concat(suffix)
  }
}

extension Rope: Codable where Element: Codable {}
extension Rope: Sendable where Element: Sendable {}
