//@ verify
//@ pure
public func lookup<Value: Equatable>(_ tree: RBTree<Value>, key: Int) -> Value? {
  switch tree {
  case .empty:
    return nil
  case .node(_, let left, let k, let v, let right):
    if key < k {
      return lookup(left, key: key)
    } else if key > k {
      return lookup(right, key: key)
    } else {
      return v
    }
  }
}

//@ verify
//@ pure
public func treeCount<Value: Equatable>(_ tree: RBTree<Value>) -> Int {
  switch tree {
  case .empty:
    return 0
  case .node(_, let left, _, _, let right):
    return 1 + treeCount(left) + treeCount(right)
  }
}

//@ contract Recolors a non-empty root node to .black while preserving its left subtree, key, value, and right subtree, or returns .empty for an empty tree.
//@ verify
//@ pure
//@ ensures switch tree { case .empty: \result == .empty; case .node(_, let left, let k, let v, let right): \result == .node(.black, left, k, v, right) }
public func makeBlack<Value: Equatable>(_ tree: RBTree<Value>) -> RBTree<Value> {
  switch tree {
  case .empty:
    return .empty
  case .node(_, let left, let k, let v, let right):
    return .node(.black, left, k, v, right)
  }
}

//@ contract Recolors a non-empty root node to .red while preserving its left subtree, key, value, and right subtree, or returns .empty for an empty tree.
//@ verify
//@ pure
//@ ensures switch tree { case .empty: \result == .empty; case .node(_, let left, let k, let v, let right): \result == .node(.red, left, k, v, right) }
public func makeRed<Value: Equatable>(_ tree: RBTree<Value>) -> RBTree<Value> {
  switch tree {
  case .empty:
    return .empty
  case .node(_, let left, let k, let v, let right):
    return .node(.red, left, k, v, right)
  }
}

//@ contract Returns true if and only if tree is a non-empty node colored .red.
//@ verify
//@ pure
//@ ensures switch tree { case .node(let c, _, _, _, _): \result == (c == .red); case .empty: !\result }
public func isRed<Value: Equatable>(_ tree: RBTree<Value>) -> Bool {
  switch tree {
  case .node(let c, _, _, _, _):
    return c == .red
  case .empty:
    return false
  }
}

//@ contract Returns true if and only if tree is a non-empty node colored .black.
//@ verify
//@ pure
//@ ensures switch tree { case .node(let c, _, _, _, _): \result == (c == .black); case .empty: !\result }
public func isBlackNode<Value: Equatable>(_ tree: RBTree<Value>) -> Bool {
  switch tree {
  case .node(let c, _, _, _, _):
    return c == .black
  case .empty:
    return false
  }
}

//@ verify
//@ pure
public func balanceRight<Value: Equatable>(
  _ left: RBTree<Value>,
  _ key: Int,
  _ value: Value,
  _ right: RBTree<Value>
) -> RBTree<Value> {
  switch right {
  case .empty:
    return .node(.black, left, key, value, right)
  case .node(let rc, let rl, let rx, let rv, let rr):
    if rc == .red {
      switch rl {
      case .node(let rlc, let b, let yx, let yv, let c):
        if rlc == .red {
          return .node(.red, .node(.black, left, key, value, b), yx, yv, .node(.black, c, rx, rv, rr))
        }
      case .empty:
        return balanceRightRR(left, key, value, rl, rx, rv, rr)
      }
      return balanceRightRR(left, key, value, rl, rx, rv, rr)
    }
    return .node(.black, left, key, value, right)
  }
}

//@ verify
//@ pure
public func balanceRightRR<Value: Equatable>(
  _ left: RBTree<Value>,
  _ key: Int,
  _ value: Value,
  _ rl: RBTree<Value>,
  _ rx: Int,
  _ rv: Value,
  _ rr: RBTree<Value>
) -> RBTree<Value> {
  switch rr {
  case .node(let rrc, let c, let zx, let zv, let d):
    if rrc == .red {
      return .node(.red, .node(.black, left, key, value, rl), rx, rv, .node(.black, c, zx, zv, d))
    }
    return .node(.black, left, key, value, .node(.red, rl, rx, rv, rr))
  case .empty:
    return .node(.black, left, key, value, .node(.red, rl, rx, rv, rr))
  }
}

// Okasaki's 4-case Red-Black balance.
//@ verify
//@ pure
public func balance<Value: Equatable>(
  _ color: RBColor,
  _ left: RBTree<Value>,
  _ key: Int,
  _ value: Value,
  _ right: RBTree<Value>
) -> RBTree<Value> {
  if color == .red {
    return .node(.red, left, key, value, right)
  }
  switch left {
  case .empty:
    return balanceRight(left, key, value, right)
  case .node(let lc, let ll, let lx, let lv, let lr):
    if lc == .red {
      switch ll {
      case .node(let llc, let a, let ax, let av, let b):
        if llc == .red {
          return .node(.red, .node(.black, a, ax, av, b), lx, lv, .node(.black, lr, key, value, right))
        }
        return balanceLeftLR(left, ll, lx, lv, lr, key, value, right)
      case .empty:
        return balanceLeftLR(left, ll, lx, lv, lr, key, value, right)
      }
    }
    return balanceRight(left, key, value, right)
  }
}

//@ verify
//@ pure
public func balanceLeftLR<Value: Equatable>(
  _ left: RBTree<Value>,
  _ ll: RBTree<Value>,
  _ lx: Int,
  _ lv: Value,
  _ lr: RBTree<Value>,
  _ key: Int,
  _ value: Value,
  _ right: RBTree<Value>
) -> RBTree<Value> {
  switch lr {
  case .node(let lrc, let b, let yx, let yv, let c):
    if lrc == .red {
      return .node(.red, .node(.black, ll, lx, lv, b), yx, yv, .node(.black, c, key, value, right))
    }
    return balanceRight(left, key, value, right)
  case .empty:
    return balanceRight(left, key, value, right)
  }
}

//@ verify
//@ pure
public func insertRaw<Value: Equatable>(_ tree: RBTree<Value>, key: Int, value: Value) -> RBTree<Value> {
  switch tree {
  case .empty:
    return .node(.red, .empty, key, value, .empty)
  case .node(let c, let left, let k, let v, let right):
    if key < k {
      return balance(c, insertRaw(left, key: key, value: value), k, v, right)
    } else if key > k {
      return balance(c, left, k, v, insertRaw(right, key: key, value: value))
    } else {
      return .node(c, left, k, value, right)
    }
  }
}

//@ contract Root-color contract for insert: returns makeBlack(insertRaw(tree, key: key, value: value)), guaranteeing a non-red root.
//@ verify
//@ pure
//@ ensures \result == makeBlack(insertRaw(tree, key: key, value: value)) && !isRed(\result)
public func insert<Value: Equatable>(_ tree: RBTree<Value>, key: Int, value: Value) -> RBTree<Value> {
  makeBlack(insertRaw(tree, key: key, value: value))
}

// Kahrs's functional Red-Black deletion helpers (balLeft, balRight, fuse, del).

//@ verify
//@ pure
public func balLeft<Value: Equatable>(
  _ left: RBTree<Value>,
  _ key: Int,
  _ value: Value,
  _ right: RBTree<Value>
) -> RBTree<Value> {
  switch left {
  case .node(let lc, let a, let ax, let av, let b):
    if lc == .red {
      return .node(.red, .node(.black, a, ax, av, b), key, value, right)
    }
    return balLeftOnRight(left, key, value, right)
  case .empty:
    return balLeftOnRight(left, key, value, right)
  }
}

//@ verify
//@ pure
public func balLeftOnRight<Value: Equatable>(
  _ left: RBTree<Value>,
  _ key: Int,
  _ value: Value,
  _ right: RBTree<Value>
) -> RBTree<Value> {
  switch right {
  case .empty:
    return .node(.black, left, key, value, right)
  case .node(let rc, let rl, let rx, let rv, let rr):
    if rc == .black {
      return balance(.black, left, key, value, .node(.red, rl, rx, rv, rr))
    }
    switch rl {
    case .node(let rlc, let b, let yx, let yv, let c):
      if rlc == .black {
        return .node(.red, .node(.black, left, key, value, b), yx, yv, balance(.black, c, rx, rv, makeRed(rr)))
      }
      return .node(.black, left, key, value, right)
    case .empty:
      return .node(.black, left, key, value, right)
    }
  }
}

//@ verify
//@ pure
public func balRight<Value: Equatable>(
  _ left: RBTree<Value>,
  _ key: Int,
  _ value: Value,
  _ right: RBTree<Value>
) -> RBTree<Value> {
  switch right {
  case .node(let rc, let a, let ax, let av, let b):
    if rc == .red {
      return .node(.red, left, key, value, .node(.black, a, ax, av, b))
    }
    return balRightOnLeft(left, key, value, right)
  case .empty:
    return balRightOnLeft(left, key, value, right)
  }
}

//@ verify
//@ pure
public func balRightOnLeft<Value: Equatable>(
  _ left: RBTree<Value>,
  _ key: Int,
  _ value: Value,
  _ right: RBTree<Value>
) -> RBTree<Value> {
  switch left {
  case .empty:
    return .node(.black, left, key, value, right)
  case .node(let lc, let ll, let lx, let lv, let lr):
    if lc == .black {
      return balance(.black, .node(.red, ll, lx, lv, lr), key, value, right)
    }
    switch lr {
    case .node(let lrc, let b, let yx, let yv, let c):
      if lrc == .black {
        return .node(.red, balance(.black, makeRed(ll), lx, lv, b), yx, yv, .node(.black, c, key, value, right))
      }
      return .node(.black, left, key, value, right)
    case .empty:
      return .node(.black, left, key, value, right)
    }
  }
}

//@ verify
//@ pure
public func fuse<Value: Equatable>(_ left: RBTree<Value>, _ right: RBTree<Value>) -> RBTree<Value> {
  switch left {
  case .empty:
    return right
  case .node(let lc, let l1, let lx, let lv, let l2):
    switch right {
    case .empty:
      return left
    case .node(let rc, let r1, let rx, let rv, let r2):
      if lc == .red && rc == .red {
        let mid = fuse(l2, r1)
        switch mid {
        case .node(let mc, let m1, let mx, let mv, let m2):
          if mc == .red {
            return .node(.red, .node(.red, l1, lx, lv, m1), mx, mv, .node(.red, m2, rx, rv, r2))
          }
          return .node(.red, l1, lx, lv, .node(.red, mid, rx, rv, r2))
        case .empty:
          return .node(.red, l1, lx, lv, .node(.red, mid, rx, rv, r2))
        }
      }
      if lc == .black && rc == .black {
        let mid = fuse(l2, r1)
        switch mid {
        case .node(let mc, let m1, let mx, let mv, let m2):
          if mc == .red {
            return .node(.red, .node(.black, l1, lx, lv, m1), mx, mv, .node(.black, m2, rx, rv, r2))
          }
          return balLeft(l1, lx, lv, .node(.black, mid, rx, rv, r2))
        case .empty:
          return balLeft(l1, lx, lv, .node(.black, mid, rx, rv, r2))
        }
      }
      if rc == .red {
        return .node(.red, fuse(left, r1), rx, rv, r2)
      }
      return .node(.red, l1, lx, lv, fuse(l2, right))
    }
  }
}

//@ verify
//@ pure
public func del<Value: Equatable>(_ tree: RBTree<Value>, key: Int) -> RBTree<Value> {
  switch tree {
  case .empty:
    return .empty
  case .node(_, let left, let k, let v, let right):
    if key < k {
      if isBlackNode(left) {
        return balLeft(del(left, key: key), k, v, right)
      }
      return .node(.red, del(left, key: key), k, v, right)
    } else if key > k {
      if isBlackNode(right) {
        return balRight(left, k, v, del(right, key: key))
      }
      return .node(.red, left, k, v, del(right, key: key))
    } else {
      return fuse(left, right)
    }
  }
}

//@ contract Root-color contract for delete: returns makeBlack(del(tree, key: key)), guaranteeing a non-red root.
//@ verify
//@ pure
//@ ensures \result == makeBlack(del(tree, key: key)) && !isRed(\result)
public func delete<Value: Equatable>(_ tree: RBTree<Value>, key: Int) -> RBTree<Value> {
  makeBlack(del(tree, key: key))
}
