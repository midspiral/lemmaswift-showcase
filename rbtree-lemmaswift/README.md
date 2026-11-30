# `rbtree-lemmaswift` — Formally Verified Persistent Red-Black Tree

A generic persistent Red-Black tree (`indirect enum RBTree<Value: Equatable>`) implementing Okasaki's 4-case `balance`/`insert` and Kahrs's functional `delete` (`balLeft`, `balRight`, `fuse`, `del`) in Swift 6, verified in Dafny 4.11 with **0 axioms** and **0 `dafny audit` findings**.

## Proven Theorems ([`RBTreeProofs.dfy`](Proofs/RBTreeCore/RBTreeProofs.dfy))

1. **`LookupRefinesMap`** — Under strict BST ordering, `lookup(t, k)` agrees exactly with `ToMap(t)[k]`.
2. **`InsertPreservesRBAndRefinesMap`** — `insert(t, k, v)` preserves strict BST ordering, no red-red parent/child violations, uniform black-height, black root, and exact map refinement `ToMap(insert(t, k, v)) == ToMap(t)[k := v]`.
3. **`DeletePreservesRBAndRefinesMap`** — `delete(t, k)` preserves all Red-Black and BST invariants and exact map refinement `ToMap(delete(t, k)) == ToMap(t) - {k}`.
4. **`RBTreeAlgebraicLaws`** — `lookup(insert(t, k, v), q) == (q == k ? Some(v) : lookup(t, q))` and `lookup(delete(t, k), q) == (q == k ? None : lookup(t, q))`.

## Run

```bash
./verify.sh
./scripts/run-app.sh
```
