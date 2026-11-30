import Foundation
import RegexCore

func ascii(_ s: String) -> [Int] {
  s.unicodeScalars.map { Int($0.value) }
}

func ch(_ c: Character) -> Regex {
  .atom(Int(c.unicodeScalars.first!.value))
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

  // 1. (a|b)*abb
  let abStarAbb: Regex = .concat(
    .star(.alt(ch("a"), ch("b"))),
    .concat(ch("a"), .concat(ch("b"), ch("b")))
  )
  expect(matches(abStarAbb, ascii("abb")), "(a|b)*abb matches abb")
  expect(matches(abStarAbb, ascii("aabb")), "(a|b)*abb matches aabb")
  expect(matches(abStarAbb, ascii("bababb")), "(a|b)*abb matches bababb")
  expect(!matches(abStarAbb, ascii("ab")), "(a|b)*abb rejects ab")
  expect(!matches(abStarAbb, ascii("abba")), "(a|b)*abb rejects abba")
  expect(!matches(abStarAbb, ascii("cabb")), "(a|b)*abb rejects cabb")

  // 2. Wildcard: a.c*
  let wild: Regex = .concat(ch("a"), .concat(.anyAtom, .star(ch("c"))))
  expect(matches(wild, ascii("ax")), "a.c* matches ax")
  expect(matches(wild, ascii("azccc")), "a.c* matches azccc")
  expect(!matches(wild, ascii("a")), "a.c* rejects a")
  expect(!matches(wild, ascii("axcd")), "a.c* rejects axcd")

  // 3. ReDoS-immune nested star: (a*)*b — linear time with Brzozowski derivatives + smart constructors!
  let redos: Regex = .concat(.star(.star(ch("a"))), ch("b"))
  expect(matches(redos, ascii("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaab")), "(a*)*b matches 30 a's + b")
  expect(!matches(redos, ascii("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")), "(a*)*b rejects 30 a's without b in linear time")

  // 4. Empty and epsilon
  expect(!matches(.empty, []), "empty rejects epsilon")
  expect(matches(.epsilon, []), "epsilon matches epsilon")
  expect(!matches(.epsilon, ascii("a")), "epsilon rejects a")
  expect(matches(.star(.empty), []), "empty* matches epsilon")

  print("RegexCoreTests: \(passed) passed, \(failed) failed")
  if failed > 0 { exit(1) }
}

runTests()
