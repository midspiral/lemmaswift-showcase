# Guarantees: SATCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **5** verified contracts: 5 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `evalLiteral` | Evaluates a literal under assignment: returns nil when lit.variable is unassigned, the assigned Bool when lit.positive is true, and its negation when lit.positive is false. | ✅ confirmed |
| `evalClause` | Returns true if and only if at least one literal in clause evaluates to true under assignment. | ✅ confirmed |
| `evalCNF` | Returns true if and only if every clause in cnf is satisfied under assignment. | ✅ confirmed |
| `assignVar` | Returns a copy of assignment with variable mapped to value, preserving all other variable bindings and adding variable to the key set. | ✅ confirmed |
| `solveSAT` | Solves cnf from the empty assignment with non-negative fuel by delegating to dpllSearch(cnf, [:], fuel: fuel); immediately returns .unsat if cnf has a conflict under [:] and .sat([:]) if conflict-free and already satisfied under [:]. | ✅ confirmed |

## Confirmed Guarantees

**Evaluates a literal under assignment: returns nil when lit.variable is unassigned, the assigned Bool when lit.positive is true, and its negation when lit.positive is false.** — `evalLiteral`
```swift
public func evalLiteral(_ lit: Literal, _ assignment: [Int: Bool]) -> Bool?
  ensures switch assignment[lit.variable] { case .some(let v): \result == (lit.positive ? v : !v); case .none: \result == nil }
```
- Back-translation: For any literal and any assignment (a dictionary from Int to Bool): if the assignment has a value v for the literal's variable, the result is v when the literal is positive and not-v when it is not positive. If the assignment has no value for that variable, the result is nil.

**Returns true if and only if at least one literal in clause evaluates to true under assignment.** — `evalClause`
```swift
public func evalClause(_ clause: [Literal], _ assignment: [Int: Bool]) -> Bool
  ensures \result == clause.contains(where: { evalLiteral($0, assignment) == true })
```
- Back-translation: The result is true exactly when the clause contains at least one literal for which evalLiteral under the assignment returns true. Otherwise it is false. A literal that evaluates to false and one that evaluates to nil (unassigned) both fail to count. It follows that an empty clause gives false. A false result therefore does not distinguish a clause whose literals are all false from one that is still undetermined.

**Returns true if and only if every clause in cnf is satisfied under assignment.** — `evalCNF`
```swift
public func evalCNF(_ cnf: [[Literal]], _ assignment: [Int: Bool]) -> Bool
  ensures \result == cnf.allSatisfy { evalClause($0, assignment) }
```
- Back-translation: The result is true exactly when evalClause returns true for every clause in the formula under the given assignment. An empty formula gives true. A formula containing an empty clause gives false. A false result can mean that some clause is falsified or only that it is not yet satisfied. Note: the contract is phrased directly in terms of evalClause, so it may simply mirror the function body, which is not shown.

**Returns a copy of assignment with variable mapped to value, preserving all other variable bindings and adding variable to the key set.** — `assignVar`
```swift
public func assignVar(_ assignment: [Int: Bool], _ variable: Int, _ value: Bool) -> [Int: Bool]
  ensures \result[variable] == value
  ensures Set<Int>(\result.keys) == Set<Int>(assignment.keys).union([variable])
  ensures forall(v: int, v != variable ==> \result[v] == assignment[v])
```
- Back-translation: The returned dictionary maps the given variable to the given value. Its set of keys is the input's keys plus that variable. For every integer other than the variable, looking it up in the result gives the same thing as looking it up in the input (the same value, or absent in both). Together these fully determine the result: the input with that one key added or overwritten.

**Solves cnf from the empty assignment with non-negative fuel by delegating to dpllSearch(cnf, [:], fuel: fuel); immediately returns .unsat if cnf has a conflict under [:] and .sat([:]) if conflict-free and already satisfied under [:].** — `solveSAT`
```swift
public func solveSAT(_ cnf: [[Literal]], fuel: Int) -> SatResult?
  requires fuel >= 0
  ensures \result == dpllSearch(cnf, [:], fuel: fuel)
  ensures hasConflict(cnf, [:]) ==> \result == .unsat
  ensures (!hasConflict(cnf, [:]) && evalCNF(cnf, [:])) ==> \result == .sat([:])
```
- Back-translation: Given non-negative fuel, the result (an optional SatResult) equals what dpllSearch returns for the formula, starting from the empty assignment with that fuel. If hasConflict holds for the formula under the empty assignment, the result is unsat. If there is no such conflict and the formula already evaluates to true under the empty assignment, the result is sat with the empty assignment. The contract does not say in general that a sat answer's assignment satisfies the formula, that an unsat answer means the formula is unsatisfiable, when the result is nil, or that enough fuel gives a non-nil answer. Flags: (1) The first ensures only equates solveSAT with dpllSearch, so any correctness it gives depends on dpllSearch's contract, which is not shown; it may just mirror the implementation. (2) Given the contracts for evalLiteral, evalClause and evalCNF, every literal is unassigned under the empty assignment, so evalCNF(cnf, [:]) is true only when cnf is empty. The third ensures therefore covers only the empty formula (when it has no conflict). (3) hasConflict is not defined in what is shown.

