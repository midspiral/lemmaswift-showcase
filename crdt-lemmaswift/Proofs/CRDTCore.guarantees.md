# Guarantees: CRDTCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **2** verified contracts: 2 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `Timestamp.next` | Given a valid timestamp and non-negative replicaId, returns a valid next Lamport timestamp strictly after self with logical == logical + 1 and the given replicaId. | ✅ confirmed |
| `GCounter.increment` | Increments the counter for replicaId by a non-negative delta, leaving all other replicas' counts unchanged. | ✅ confirmed |

## Confirmed Guarantees

**Given a valid timestamp and non-negative replicaId, returns a valid next Lamport timestamp strictly after self with logical == logical + 1 and the given replicaId.** — `Timestamp.next`
```swift
public func next(for replicaId: Int) -> Timestamp
  requires isValid && replicaId >= 0
  ensures \result.isValid
  ensures isBefore(\result)
  ensures \result.logical == logical + 1
  ensures \result.replicaId == replicaId
```
- Back-translation: For any valid timestamp and any non-negative replica ID, next(for: replicaId) returns a timestamp that is valid, that the original timestamp is before (according to isBefore), whose logical value is exactly the original logical value plus 1, and whose replica ID is the supplied replicaId. The contract places no requirement on how replicaId relates to the original timestamp's replica ID. Note: this is a function contract rather than a standalone lemma. The meanings of isValid and isBefore are not shown, so it is unknown whether the validity and ordering guarantees follow directly from the other facts.

**Increments the counter for replicaId by a non-negative delta, leaving all other replicas' counts unchanged.** — `GCounter.increment`
```swift
public func increment(replicaId: Int, by delta: Int) -> GCounter
  requires delta >= 0
  ensures \result.count(for: replicaId) == count(for: replicaId) + delta
  ensures forall(r: int, r != replicaId ==> \result.count(for: r) == count(for: r))
```
- Back-translation: For any GCounter, any replicaId and any non-negative delta, increment(replicaId, by: delta) returns a counter in which the count for replicaId equals its previous count plus delta, and the count for every other integer replica ID is unchanged. A delta of 0 is allowed, in which case every per-replica count is the same as before. replicaId is not required to be non-negative. The contract is stated only in terms of count(for:). It says nothing directly about any total value or other properties of the counter. Note: this is a function contract rather than a standalone lemma.

