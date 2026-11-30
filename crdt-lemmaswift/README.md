# crdt-lemmaswift — Formally Verified CRDT & Offline-First Sync Engine

A standalone Swift 6 case study proving **Strong Eventual Consistency (SEC)** for a composable library of state-based Conflict-free Replicated Data Types (CRDTs) using [LemmaSwift](../LemmaSwift) (`textProfile = "opaque"`, `integerModel = "mathematical"`) and Dafny 4.11 with **zero axioms** and **zero `dafny audit` findings**.

## Verified Swift Modules (`Sources/CRDTCore/`)

| File | Types & Operations |
| :--- | :--- |
| [`Clock.swift`](Sources/CRDTCore/Clock.swift) | `Timestamp` — Lamport logical clock with deterministic replica tie-breaking (`isValid`, `isBefore`, `next(for:)`, `join(_:)`) |
| [`RegistersAndCounters.swift`](Sources/CRDTCore/RegistersAndCounters.swift) | Generic `LWWRegister<Value: Equatable>`, unconditionally commutative `LWWBool` (`true` breaks equal-timestamp ties), `GCounter` (via `Dictionary.merging`), and `PNCounter` |
| [`ORSet.swift`](Sources/CRDTCore/ORSet.swift) | Generic Add-Wins Observed-Remove Set `ORSet<Element: Hashable>` (`empty`, `contains`, `add`, `remove`, `merge`) |
| [`SyncedLibrary.swift`](Sources/CRDTCore/SyncedLibrary.swift) | Composed multi-device offline document store `SyncedNote` & `SyncedLibrary` (`LWWRegister<String>` text/author + `ORSet<String>` tags + `LWWBool` tombstone + `GCounter` cross-device views) |

## Machine-Checked Proofs (`Proofs/CRDTCore/SemilatticeProofs.dfy`)

All **107 proof obligations** verify with 0 errors, 0 warnings, and 0 `dafny audit` findings:

1. **Strict Total Order & Join-Semilattice on `Timestamp`**: `TimestampIrreflexive`, `TimestampAsymmetric`, `TimestampTransitive`, `TimestampTrichotomy`, `TimestampJoinIdempotent`, `TimestampJoinCommutative`, `TimestampJoinAssociative`, `TimestampJoinUpperBound`.
2. **Unconditional Join-Semilattice on `LWWBool`**: idempotence, commutativity, associativity.
3. **Generic `LWWRegister<V>`**: idempotence, associativity, equivocation-free commutativity (`RegisterCompatible`), and compatibility preservation under merge.
4. **`GCounter` & `PNCounter`**: unconditional idempotence, commutativity, associativity, non-negativity preservation, and per-replica monotonicity.
5. **Generic `ORSet<Element>`**: unconditional idempotence, commutativity, associativity, empty/add/remove semantics, and **`ORSetAddWinsConcurrent`** (a concurrent `add` with an unobserved tag always survives a concurrent `remove` under either merge order).
6. **Strong Eventual Consistency on `SyncedNote` & `SyncedLibrary`**: `WellFormedLibrary` preservation across all mutations & merges, anti-entropy absorption (`SyncedLibraryMergeAbsorbs`), and **`ThreeReplicaStrongEventualConsistency`** — proving all 6 merge permutations and associative groupings of 3 offline replicas (`iPhone`, `Mac`, `iPad`) converge bit-for-bit to the exact same `SyncedLibrary`.

## Language Extensions Unlocked by This Case Study

Building `crdt-lemmaswift` surfaced and motivated three reusable additions to LemmaSwift's Value-Semantics Core:

1. **`Dictionary.merging(_:uniquingKeysWith:)`**: lowered directly to a Dafny map comprehension over `a.Keys + b.Keys` with zero closure allocation and clean extensionality proofs.
2. **Generic `Hashable` keys & datatypes**: propagating enclosing `Equatable`/`Hashable` generic constraints into verified computed properties, `supportsHashability`, and Dafny `datatype<T(==)>` declarations (enabling `ORSet<Element: Hashable>`).
3. **Empty conditional conformance extensions**: accepting `extension T: Codable where ... {}` / `Hashable` / `Sendable` without weakening structural-equality witness checks.

## Run Verification, Tests & SwiftUI Sync Lab

```bash
./verify.sh                # lemmaswift check + dafny audit + freshness + Swift build + CRDTCoreTests
./scripts/run-app.sh       # build, ad-hoc sign, and launch .build/CRDTSync.app (3-device Sync Lab)
```
