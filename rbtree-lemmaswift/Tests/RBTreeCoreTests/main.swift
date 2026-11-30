import Foundation
import RBTreeCore

func checkRBInvariants<V: Equatable>(_ t: RBTree<V>) -> (ok: Bool, blackHeight: Int) {
  func check(_ node: RBTree<V>, lo: Int?, hi: Int?) -> (Bool, Int) {
    switch node {
    case .empty:
      return (true, 0)
    case .node(let c, let l, let k, _, let r):
      if let lo, k <= lo { return (false, 0) }
      if let hi, k >= hi { return (false, 0) }
      if c == .red {
        if isRed(l) || isRed(r) { return (false, 0) }
      }
      let (lok, lbh) = check(l, lo: lo, hi: k)
      let (rok, rbh) = check(r, lo: k, hi: hi)
      if !lok || !rok || lbh != rbh { return (false, 0) }
      return (true, lbh + (c == .black ? 1 : 0))
    }
  }
  if isRed(t) { return (false, 0) }
  return check(t, lo: nil, hi: nil)
}

func runTests() {
  var passed = 0
  var failed = 0

  func expect(_ condition: Bool, _ label: String) {
    if condition {
      passed += 1
    } else {
      failed += 1
      fputs("FAIL: \(label)\n", stderr)
    }
  }

  var tree: RBTree<String> = .empty
  var ref: [Int: String] = [:]

  // Deterministic pseudo-random differential fuzzing: 300 inserts, updates, deletes
  var rng: UInt64 = 0xCAFE_BABE_1234_5678
  func nextKey() -> Int {
    rng = rng &* 6364136223846793005 &+ 1442695040888963407
    return Int((rng >> 33) % 60) - 30
  }

  for step in 0..<300 {
    let k = nextKey()
    if step % 3 == 2 {
      tree = delete(tree, key: k)
      ref.removeValue(forKey: k)
    } else {
      let val = "v\(step)"
      tree = insert(tree, key: k, value: val)
      ref[k] = val
    }
    let inv = checkRBInvariants(tree)
    expect(inv.ok, "RB invariants hold at step \(step)")
    expect(treeCount(tree) == ref.count, "count matches model at step \(step)")
    for probe in -32...32 {
      if lookup(tree, key: probe) != ref[probe] {
        expect(false, "lookup mismatch at step \(step) key \(probe)")
      }
    }
  }

  // Delete everything until empty
  for k in Array(ref.keys).sorted() {
    tree = delete(tree, key: k)
    ref.removeValue(forKey: k)
    expect(checkRBInvariants(tree).ok, "RB invariants after deleting \(k)")
  }
  expect(tree == .empty, "tree empty after deleting all keys")

  print("RBTreeCoreTests: \(passed) passed, \(failed) failed")
  if failed > 0 { exit(1) }
}

runTests()
