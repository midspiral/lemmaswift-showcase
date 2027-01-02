# Guarantees: RegexCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **5** verified contracts: 5 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `nullable` | Returns true if and only if regex r accepts the empty string: false for empty/atom/anyAtom, true for epsilon/star, conjunction for concat, and disjunction for alt. | ✅ confirmed |
| `mkConcat` | Smart constructor for concatenation: annihilates with .empty, eliminates .epsilon identities on either side, and returns .concat(a, b) otherwise. | ✅ confirmed |
| `mkAlt` | Smart constructor for alternation: eliminates .empty identities on either side, collapses identical branches (a == b ==> a), and returns .alt(a, b) otherwise. | ✅ confirmed |
| `mkStar` | Smart constructor for Kleene star: maps .empty and .epsilon to .epsilon, is idempotent on .star(inner), and returns .star(a) otherwise. | ✅ confirmed |
| `matches` | Matches input against regex r from index 0 via matchesFrom(r, input, 0), reducing to nullable(r) when input is empty. | ✅ confirmed |

## Confirmed Guarantees

**Returns true if and only if regex r accepts the empty string: false for empty/atom/anyAtom, true for epsilon/star, conjunction for concat, and disjunction for alt.** — `nullable`
```swift
public func nullable(_ r: Regex) -> Bool
  ensures switch r { case .empty, .atom, .anyAtom: !\result; case .epsilon, .star: \result; case .concat(let a, let b): \result == (nullable(a) && nullable(b)); case .alt(let a, let b): \result == (nullable(a) || nullable(b)) }
```
- Back-translation: For any regex r, the Bool returned by nullable(r) is determined by r's top-level constructor. It is false for empty, atom and anyAtom. It is true for epsilon and star. For concat(a, b) it equals nullable(a) AND nullable(b). For alt(a, b) it equals nullable(a) OR nullable(b). Note: the contract fixes the result in every listed case, so it is a complete recursive definition and probably mirrors the function body. It does not itself state that the result means r accepts the empty input.

**Smart constructor for concatenation: annihilates with .empty, eliminates .epsilon identities on either side, and returns .concat(a, b) otherwise.** — `mkConcat`
```swift
public func mkConcat(_ a: Regex, _ b: Regex) -> Regex
  ensures (a == .empty || b == .empty) ==> \result == .empty
  ensures (a == .epsilon && b != .empty) ==> \result == b
  ensures (a != .empty && a != .epsilon && b == .epsilon) ==> \result == a
  ensures (a != .empty && a != .epsilon && b != .empty && b != .epsilon) ==> \result == .concat(a, b)
```
- Back-translation: For any regexes a and b: if either is empty, the result is empty. Otherwise, if a is epsilon, the result is b. Otherwise, if b is epsilon, the result is a. Otherwise the result is concat(a, b). The four clauses cover all inputs without conflicting, so the output is completely determined. The contract is purely structural: it says nothing about which inputs the result matches, and it does not claim any simplification beyond these cases.

**Smart constructor for alternation: eliminates .empty identities on either side, collapses identical branches (a == b ==> a), and returns .alt(a, b) otherwise.** — `mkAlt`
```swift
public func mkAlt(_ a: Regex, _ b: Regex) -> Regex
  ensures a == .empty ==> \result == b
  ensures (a != .empty && b == .empty) ==> \result == a
  ensures (a != .empty && b != .empty && a == b) ==> \result == a
  ensures (a != .empty && b != .empty && a != b) ==> \result == .alt(a, b)
```
- Back-translation: For any regexes a and b: if a is empty, the result is b. Otherwise, if b is empty, the result is a. Otherwise, if a equals b, the result is a. Otherwise the result is alt(a, b). The clauses cover all inputs, so the output is completely determined. Duplicates are removed only when a == b as whole values; the contract does not require flattening, reordering or detecting duplicates nested inside alternations. It makes no statement about matching behaviour.

**Smart constructor for Kleene star: maps .empty and .epsilon to .epsilon, is idempotent on .star(inner), and returns .star(a) otherwise.** — `mkStar`
```swift
public func mkStar(_ a: Regex) -> Regex
  ensures switch a { case .empty, .epsilon: \result == .epsilon; case .star(let inner): \result == .star(inner); case .atom, .anyAtom, .concat, .alt: \result == .star(a) }
```
- Back-translation: For any regex a: if a is empty or epsilon, the result is epsilon. If a is already star(inner), the result is star(inner), which is a unchanged, so no second star is added. If a is an atom, anyAtom, concat or alt, the result is star(a). Every constructor is covered, so the output is completely determined. The contract is structural only and does not state that the result matches the same inputs as star(a).

**Matches input against regex r from index 0 via matchesFrom(r, input, 0), reducing to nullable(r) when input is empty.** — `matches`
```swift
public func matches(_ r: Regex, _ input: [Int]) -> Bool
  ensures \result == matchesFrom(r, input, 0)
  ensures input.isEmpty ==> \result == nullable(r)
```
- Back-translation: For any regex r and integer list input, matches(r, input) returns the same Bool as matchesFrom(r, input, 0). When input is empty, that Bool also equals nullable(r). Note: the first clause only defers to matchesFrom, whose behaviour is not specified in this contract, and may simply mirror the function body. So for non-empty input, this contract alone does not say what counts as a match, and it does not say whether matching is of the whole input or only part of it.

