import Foundation
import SATCore

func pos(_ v: Int) -> Literal { Literal(variable: v, positive: true) }
func neg(_ v: Int) -> Literal { Literal(variable: v, positive: false) }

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
  // 1. Empty CNF is trivially SAT
  expect(solveSAT([], fuel: 8) == .sat([:]), "empty CNF is SAT")

  // 2. Empty clause is trivially UNSAT
  expect(solveSAT([[]], fuel: 8) == .unsat, "empty clause is UNSAT")

  // 3. Unit propagation chain: x1, (~x1 v x2), (~x2 v x3), (~x3 v ~x4)
  let chain: [[Literal]] = [
    [pos(1)],
    [neg(1), pos(2)],
    [neg(2), pos(3)],
    [neg(3), neg(4)],
  ]
  if case .sat(let model) = solveSAT(chain, fuel: 16) {
    expect(evalCNF(chain, model), "chain model satisfies CNF")
    expect(model[1] == true && model[2] == true && model[3] == true && model[4] == false, "chain exact values")
  } else {
    expect(false, "chain should be SAT")
  }

  // 4. Classic Pigeonhole Principle PHP(3, 2): 3 pigeons into 2 holes -> UNSAT!
  // Variables: p(i, h) = i*2 + h + 1 for pigeon i in 0..2, hole h in 0..1
  func p(_ i: Int, _ h: Int) -> Int { i * 2 + h + 1 }
  let php32: [[Literal]] = [
    // Each pigeon must be in at least one hole
    [pos(p(0, 0)), pos(p(0, 1))],
    [pos(p(1, 0)), pos(p(1, 1))],
    [pos(p(2, 0)), pos(p(2, 1))],
    // No two pigeons in hole 0
    [neg(p(0, 0)), neg(p(1, 0))],
    [neg(p(0, 0)), neg(p(2, 0))],
    [neg(p(1, 0)), neg(p(2, 0))],
    // No two pigeons in hole 1
    [neg(p(0, 1)), neg(p(1, 1))],
    [neg(p(0, 1)), neg(p(2, 1))],
    [neg(p(1, 1)), neg(p(2, 1))],
  ]
  expect(solveSAT(php32, fuel: 64) == .unsat, "PHP(3, 2) is UNSAT")

  // 5. 3-SAT satisfiable benchmark (6 vars, 10 clauses)
  let threeSat: [[Literal]] = [
    [pos(1), pos(2), neg(3)],
    [neg(1), pos(3), pos(4)],
    [neg(2), neg(4), pos(5)],
    [pos(1), neg(5), pos(6)],
    [neg(3), neg(5), neg(6)],
    [pos(2), pos(4), pos(6)],
    [neg(1), neg(2), pos(3)],
    [pos(3), neg(4), neg(6)],
  ]
  if case .sat(let model) = solveSAT(threeSat, fuel: 32) {
    expect(evalCNF(threeSat, model), "3-SAT model satisfies CNF")
  } else {
    expect(false, "3-SAT benchmark should be SAT")
  }

  // 6. 2-coloring of triangle graph (K3) -> UNSAT
  let k3TwoColor: [[Literal]] = [
    [pos(1), pos(2)], [neg(1), neg(2)],
    [pos(2), pos(3)], [neg(2), neg(3)],
    [pos(1), pos(3)], [neg(1), neg(3)],
  ]
  expect(solveSAT(k3TwoColor, fuel: 32) == .unsat, "K3 2-coloring is UNSAT")

  // 7. Out-of-fuel returns nil (never falsely UNSAT!)
  expect(solveSAT(threeSat, fuel: 0) == nil, "fuel=0 returns nil")

  print("SATCoreTests: \(passed) passed, \(failed) failed")
  if failed > 0 { exit(1) }
}

runTests()
