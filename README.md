# LemmaSwift Formal Verification Showcase

Fourteen self-contained **Swift 6 + Dafny 4.11** case studies formally verified end-to-end with **[LemmaSwift](https://github.com/midspiral/LemmaSwift)** — **6,037 verified proof obligations**, **0 axioms**, **0 `dafny audit` findings**, native Swift 6 test suites, and **13 runnable macOS SwiftUI apps**.

> **Platform & Preview Scope (`v0.1.0`)**: Validated on **macOS (Apple Silicon / macOS 14+)** with **Swift 6.3+ / Xcode** and **Dafny 4.11.0** (Linux is not yet validated for LemmaSwift's direct SourceKit/CryptoKit integration). See LemmaSwift's [Verified Swift Subset (`Docs/SUBSET.md`)](https://github.com/midspiral/LemmaSwift/blob/main/Docs/SUBSET.md) for the exact language boundary.

---

## Prerequisites & Quickstart

1. **Install prerequisites** on macOS:
   - Xcode with **Swift 6.3+** (`swift --version`)
   - **Dafny 4.11.0** on your `PATH` (`dafny --version`)
2. **Clone `LemmaSwift` beside `lemmaswift-showcase`**:
   ```bash
   git clone https://github.com/midspiral/LemmaSwift.git
   git clone https://github.com/midspiral/lemmaswift-showcase.git
   ```
   > **Branch note**: All 14 case studies target `LemmaSwift`'s `main` branch.
3. **Build LemmaSwift and verify all 14 case studies**:
   ```bash
   cd lemmaswift-showcase
   ./verify-all.sh
   ```

Every case study runs:
1. `lemmaswift check --config lemmaswift.toml` (Swift 6 typecheck + SourceKit semantic extraction + Dafny verification)
2. `dafny audit Proofs/<Module>/dfyconfig.toml` (strictly **0 findings** — zero axioms, zero `assume`)
3. `lemmaswift freshness --config lemmaswift.toml` (reproducible manifest check)
4. Native Swift 6 test suite (`swift build` + test execution)
5. Zero-warning macOS SwiftUI app build

---

## Case Study Matrix (14 Verified Projects · 6,037 Verified Proof Obligations · 13 SwiftUI Apps)

| # | Project | Model | Verified Obligations | Key Proven Theorems | SwiftUI App |
| --- | --- | --- | ---: | --- | --- |
| 1 | [`quota-lemmaswift`](quota-lemmaswift/) | `mathematical, asciiNoCR` | 74 | Token-bucket conservation, nonlinear refill bounds, booking quota invariants | — |
| 2 | [`sayings-lemmaswift`](sayings-lemmaswift/) | `mathematical, opaque` | 165 | Quiet-hours safety, deterministic shuffle permutation, Unicode-safe selection | [`Sayings.app`](sayings-lemmaswift/scripts/run-app.sh) |
| 3 | [`crdt-lemmaswift`](crdt-lemmaswift/) | `mathematical, opaque` | 112 | Join-semilattice laws (ACI), Add-Wins OR-Set, 3-Replica Strong Eventual Consistency | [`CRDTSync.app`](crdt-lemmaswift/scripts/run-app.sh) |
| 4 | [`rope-lemmaswift`](rope-lemmaswift/) | `mathematical, opaque` | 523 | Generic AVL `Rope<Element>`, Adams/Tarjan join, O(log n) lookup/split/insert/delete refinement, lossless undo/redo | [`RopeStudio.app`](rope-lemmaswift/scripts/run-app.sh) |
| 5 | [`policy-lemmaswift`](policy-lemmaswift/) | `mathematical, opaque` | 68 | Recursive `PolicyExpr` AST optimizer equivalence, Deny-Overrides, Zanzibar ReBAC revocation completeness & non-interference | [`PolicyLab.app`](policy-lemmaswift/scripts/run-app.sh) |
| 6 | [`raft-lemmaswift`](raft-lemmaswift/) | `mathematical, opaque` | 86 | Quorum intersection, inductive `ClusterInvariant` under drops/dups/reordering, Election Safety, Term Monotonicity, Leader Append-Only | [`RaftLab.app`](raft-lemmaswift/scripts/run-app.sh) |
| 7 | [`ledger-lemmaswift`](ledger-lemmaswift/) | `swiftChecked, opaque` | 100 | 64-bit overflow-free Double-Entry Ledger (`TotalSupply` conservation), Price-Time Priority Limit Order Book, order quantity conservation | [`TradingBlotter.app`](ledger-lemmaswift/scripts/run-app.sh) |
| 8 | [`compiler-lemmaswift`](compiler-lemmaswift/) | `mathematical, opaque` | 213 | CompCert-style AST → Stack Bytecode compiler with relative jumps & lexical `let` frames: `runVM(compile(e), env, fuel) == Some(eval(e, env))` | [`CompilerLab.app`](compiler-lemmaswift/scripts/run-app.sh) |
| 9 | [`wire-lemmaswift`](wire-lemmaswift/) | `swiftChecked, opaque` | 410 | Swift 6 typed `throws(WireError)` + `UInt8` binary TLV/packet codec: self-delimiting prefix round-trip, truncation & trailing-byte rejection, **100% single-byte corruption detection** | [`WireInspector.app`](wire-lemmaswift/scripts/run-app.sh) |
| 10 | [`sat-lemmaswift`](sat-lemmaswift/) | `mathematical, opaque` | 184 | DPLL SAT solver with unit propagation & backtracking: **unconditional Soundness & Completeness** over all `map<int, bool>` | [`SATLab.app`](sat-lemmaswift/scripts/run-app.sh) |
| 11 | [`regex-lemmaswift`](regex-lemmaswift/) | `mathematical, opaque` | 227 | Brzozowski derivative regex engine with algebraic simplifiers: `matches(r, s) <==> InLanguage(r, s)` | [`RegexLab.app`](regex-lemmaswift/scripts/run-app.sh) |
| 12 | [`rbtree-lemmaswift`](rbtree-lemmaswift/) | `mathematical, opaque` | 3,496 | Generic persistent Red-Black tree (Okasaki insert + Kahrs delete): strict BST, no red-red, uniform black-height, exact `map<int, V>` refinement | [`RBTreeLab.app`](rbtree-lemmaswift/scripts/run-app.sh) |
| 13 | [`vault-lemmaswift`](vault-lemmaswift/) | `swiftChecked, asciiNoCR` | 183 | `Foundation.Data` slices + `UUID` keyring + `UInt8/16/32/64`/`Int32` + bitwise/LEB128/Adler-32 + typed/untyped `throws` + `UInt32.random(in:)`: permanent UUID revocation, XOR self-inverse, sliced BE32 round-trip, 100% single-byte tamper detection, commutative ASCII fingerprints | [`SealedVault.app`](vault-lemmaswift/scripts/run-app.sh) |
| 14 | [`sheet-lemmaswift`](sheet-lemmaswift/) | `swiftChecked, asciiNoCR` | 196 | Reactive spreadsheet engine (`SUM`/`AVG`/`MIN`/`MAX`/`COUNT`/`IF`, typed `throws(SheetError)` parser, Kahn DAG evaluator, lossless undo/redo): **exact fixed-point soundness & uniqueness**, cycle-detection completeness, exact 64-bit multiplication & overflow completeness, `A1..Z999` bijection | [`CellSheet.app`](sheet-lemmaswift/scripts/run-app.sh) |

## Launching Any macOS SwiftUI App

```bash
./sheet-lemmaswift/scripts/run-app.sh
./vault-lemmaswift/scripts/run-app.sh
./wire-lemmaswift/scripts/run-app.sh
./sat-lemmaswift/scripts/run-app.sh
./regex-lemmaswift/scripts/run-app.sh
./rbtree-lemmaswift/scripts/run-app.sh
./compiler-lemmaswift/scripts/run-app.sh
./rope-lemmaswift/scripts/run-app.sh
./raft-lemmaswift/scripts/run-app.sh
./ledger-lemmaswift/scripts/run-app.sh
./policy-lemmaswift/scripts/run-app.sh
./crdt-lemmaswift/scripts/run-app.sh
./sayings-lemmaswift/scripts/run-app.sh
```

## License

MIT License — Copyright (c) 2026 midspiral. See [LICENSE](LICENSE).
