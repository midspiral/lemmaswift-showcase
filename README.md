# LemmaSwift Formal Verification Showcase

Seventeen self-contained **Swift 6 + Dafny 4.11** case studies formally verified end-to-end with **[LemmaSwift](https://github.com/midspiral/LemmaSwift)** — **8,356 verified proof obligations**, **0 axioms**, **0 `dafny audit` findings**, native Swift 6 test suites, and **16 runnable macOS/iOS SwiftUI apps** — alongside a **15-repository brownfield OSS validation corpus** summarized below.

> **Platform & Preview Scope (`v0.1.0`)**: Validated on **macOS (Apple Silicon / macOS 14+)** with **Swift 6.3+ / 6.4 (Xcode)** and **Dafny 4.11.0** (Linux is not yet validated for LemmaSwift's direct SourceKit/CryptoKit integration). See LemmaSwift's [Verified Swift Subset (`Docs/SUBSET.md`)](https://github.com/midspiral/LemmaSwift/blob/main/Docs/SUBSET.md) for the exact language boundary.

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
   > **Branch note**: All 17 case studies target `LemmaSwift`'s `main` branch (`0.1.0`; pre-redux `baseline-pre-redux` is preserved on `main0` / `lemmaswift0`).
3. **Build LemmaSwift and verify all 17 case studies**:
   ```bash
   cd lemmaswift-showcase
   ./verify-all.sh
   ```

Every case study runs:
1. `lemmaswift check --config lemmaswift.toml` (Swift 6 typecheck + SourceKit semantic extraction + Dafny verification)
2. `dafny audit Proofs/<Module>/dfyconfig.toml` (strictly **0 findings** — zero axioms, zero `assume`)
3. `lemmaswift freshness --config lemmaswift.toml` (reproducible manifest check)
4. Native Swift 6 test suite (`swift build` / `swift test`)
5. Zero-warning macOS or iOS 17 Simulator SwiftUI app build

---

## Greenfield Case Study Matrix (17 Verified Projects · 8,356 Verified Obligations · 16 SwiftUI Apps)

| # | Project | Model | Verified Obligations | Key Proven Theorems | SwiftUI App |
| --- | --- | --- | ---: | --- | --- |
| 1 | [`quota-lemmaswift`](quota-lemmaswift/) | `mathematical, asciiNoCR` | 90 | Token-bucket conservation, nonlinear refill bounds, booking quota invariants | — |
| 2 | [`sayings-lemmaswift`](sayings-lemmaswift/) | `mathematical, opaque` | 160 | Quiet-hours safety, deterministic shuffle permutation, Unicode-safe selection | [`Sayings.app`](sayings-lemmaswift/scripts/run-app.sh) (macOS) |
| 3 | [`crdt-lemmaswift`](crdt-lemmaswift/) | `mathematical, opaque` | 107 | Join-semilattice laws (ACI), Add-Wins OR-Set, 3-Replica Strong Eventual Consistency | [`CRDTSync.app`](crdt-lemmaswift/scripts/run-app.sh) (macOS) |
| 4 | [`rope-lemmaswift`](rope-lemmaswift/) | `mathematical, opaque` | 518 | Generic AVL `Rope<Element>`, Adams/Tarjan join, O(log n) lookup/split/insert/delete refinement, lossless undo/redo | [`RopeStudio.app`](rope-lemmaswift/scripts/run-app.sh) (macOS) |
| 5 | [`policy-lemmaswift`](policy-lemmaswift/) | `mathematical, opaque` | 63 | Recursive `PolicyExpr` AST optimizer equivalence, Deny-Overrides, Zanzibar ReBAC revocation completeness & non-interference | [`PolicyLab.app`](policy-lemmaswift/scripts/run-app.sh) (macOS) |
| 6 | [`raft-lemmaswift`](raft-lemmaswift/) | `mathematical, opaque` | 81 | Quorum intersection, inductive `ClusterInvariant` under drops/dups/reordering, Election Safety, Term Monotonicity, Leader Append-Only | [`RaftLab.app`](raft-lemmaswift/scripts/run-app.sh) (macOS) |
| 7 | [`ledger-lemmaswift`](ledger-lemmaswift/) | `swiftChecked, opaque` | 106 | 64-bit overflow-free Double-Entry Ledger (`TotalSupply` conservation), Price-Time Priority Limit Order Book, order quantity conservation | [`TradingBlotter.app`](ledger-lemmaswift/scripts/run-app.sh) (macOS) |
| 8 | [`compiler-lemmaswift`](compiler-lemmaswift/) | `mathematical, opaque` | 208 | CompCert-style AST → Stack Bytecode compiler with relative jumps & lexical `let` frames: `runVM(compile(e), env, fuel) == Some(eval(e, env))` | [`CompilerLab.app`](compiler-lemmaswift/scripts/run-app.sh) (macOS) |
| 9 | [`wire-lemmaswift`](wire-lemmaswift/) | `swiftChecked, opaque` | 461 | Swift 6 typed `throws(WireError)` + `UInt8` binary TLV/packet codec: self-delimiting prefix round-trip, truncation & trailing-byte rejection, **100% single-byte corruption detection** | [`WireInspector.app`](wire-lemmaswift/scripts/run-app.sh) (macOS) |
| 10 | [`sat-lemmaswift`](sat-lemmaswift/) | `mathematical, opaque` | 179 | DPLL SAT solver with unit propagation & backtracking: **unconditional Soundness & Completeness** over all `map<int, bool>` | [`SATLab.app`](sat-lemmaswift/scripts/run-app.sh) (macOS) |
| 11 | [`regex-lemmaswift`](regex-lemmaswift/) | `mathematical, opaque` | 222 | Brzozowski derivative regex engine with algebraic simplifiers: `matches(r, s) <==> InLanguage(r, s)` | [`RegexLab.app`](regex-lemmaswift/scripts/run-app.sh) (macOS) |
| 12 | [`rbtree-lemmaswift`](rbtree-lemmaswift/) | `mathematical, opaque` | 3,491 | Generic persistent Red-Black tree (Okasaki insert + Kahrs delete): strict BST, no red-red, uniform black-height, exact `map<int, V>` refinement | [`RBTreeLab.app`](rbtree-lemmaswift/scripts/run-app.sh) (macOS) |
| 13 | [`vault-lemmaswift`](vault-lemmaswift/) | `swiftChecked, asciiNoCR` | 174 | `Foundation.Data` slices + `UUID` keyring + fixed-width ints + bitwise/LEB128/Adler-32 + typed/untyped `throws` + `UInt32.random(in:)`: permanent UUID revocation, XOR self-inverse, sliced BE32 round-trip, 100% single-byte tamper detection | [`SealedVault.app`](vault-lemmaswift/scripts/run-app.sh) (macOS) |
| 14 | [`sheet-lemmaswift`](sheet-lemmaswift/) | `swiftChecked, asciiNoCR` | 187 | Reactive spreadsheet engine (`SUM`/`AVG`/`MIN`/`MAX`/`COUNT`/`IF`, typed `throws(SheetError)` parser, Kahn DAG evaluator, lossless undo/redo): **exact fixed-point soundness & uniqueness**, cycle-detection completeness, `A1..Z999` bijection | [`CellSheet.app`](sheet-lemmaswift/scripts/run-app.sh) (macOS) |
| 15 | [`decido-lemmaswift`](decido-lemmaswift/) | `swiftChecked, opaque` | 124 | Five-tier pro/con decision engine: swap symmetry (`balancePercentA + balancePercentB == 100`), lexicographic veto/must dominance, drag-reorder permutation conservation, sound single-factor tipping-point sensitivity, lossless undo/redo | [`DecidoApp`](decido-lemmaswift/project.yml) (iOS 17) |
| 16 | [`talktimer-lemmaswift`](talktimer-lemmaswift/) | `swiftChecked, opaque + asciiNoCR` | 548 | Stage-ready talk timer + tutorial (Chapters 0–7): global time conservation across pause/resume/advance/rewind, monotone rollover pacing, at-most-once alert latches, universal `"M:SS"` / `"Title \| M:SS"` codec round-trip | [`TalkTimerApp`](talktimer-lemmaswift/project.yml) (iOS 17) |
| 17 | [`kitchenscale-lemmaswift`](kitchenscale-lemmaswift/) | `swiftChecked, opaque` | 1,637 | Exact canonical `Rational` (Bézout/Euclid structural equality), FDA unit reversibility, Baker's Math conservation & Mode 1 ↔ Mode 2 bijection, backward DAG single-oven scheduler + live `+Delay` ripple ([Plain Swift 6 vs. LemmaSwift A/B report](kitchenscale-lemmaswift/COMPARISON.md)) | [`KitchenScaleApp`](kitchenscale-lemmaswift/project.yml) (iOS 17) |

---

## Brownfield OSS Validation Corpus (15 Upstream Swift Codebases)

In addition to the 17 standalone showcase projects above, LemmaSwift is validated against **15 real production Swift repositories** annotated **strictly in-place with `//@` comments only** (zero edits to executable upstream Swift code). Upstream forks are not vendored into this repository; see [`validation/manifest.json`](validation/manifest.json) and the local validation harness ([`validation/run-validation.sh`](validation/run-validation.sh)) for the repository list and runner.

| Upstream Project | Modules | Live Verified (`swiftChecked`) | `dafny audit` (Zero-Audit Mods) | Status |
| --- | ---: | ---: | ---: | --- |
| [`signalapp/Signal-iOS`](https://github.com/signalapp/Signal-iOS) | 23 | 1,055 | 41 (9/23) | PASS |
| [`duckduckgo/apple-browsers`](https://github.com/duckduckgo/apple-browsers) | 15 | 595 | 8 (10/15) | PASS |
| [`apple/swift-http-types`](https://github.com/apple/swift-http-types) | 5 | 542 | 2 (3/5) | PASS |
| [`bitwarden/ios`](https://github.com/bitwarden/ios) | 12 | 396 | 2 (10/12) | PASS |
| [`firebase/firebase-ios-sdk`](https://github.com/firebase/firebase-ios-sdk) | 7 | 303 | 0 (7/7) | PASS |
| [`apple/swift-asn1`](https://github.com/apple/swift-asn1) | 2 | 294 | 0 (2/2) | PASS |
| [`apple/swift-certificates`](https://github.com/apple/swift-certificates) | 6 | 233 | 38 (2/6) | PASS |
| [`stripe/stripe-ios`](https://github.com/stripe/stripe-ios) | 7 | 221 | 0 (7/7) | PASS |
| [`apple/container`](https://github.com/apple/container) | 6 | 205 | 2 (4/6) | PASS |
| [`ultralytics/yolo-ios-app`](https://github.com/ultralytics/yolo-ios-app) | 3 | 199 | 0 (3/3) | PASS |
| [`RevenueCat/purchases-ios`](https://github.com/RevenueCat/purchases-ios) | 6 | 178 | 0 (6/6) | PASS |
| [`apple/swift-homomorphic-encryption`](https://github.com/apple/swift-homomorphic-encryption) | 4 | 141 | 0 (4/4) | PASS |
| [`swiftlang/sourcekit-lsp`](https://github.com/swiftlang/sourcekit-lsp) | 3 | 125 | 0 (3/3) | PASS |
| [`keepassium/KeePassium`](https://github.com/keepassium/KeePassium) | 11 (10 live) | 348 | 3 (9/11) | 10/11 PASS on `main` (1 module on deferred Base64 branch) |
| [`FluidInference/FluidAudio`](https://github.com/FluidInference/FluidAudio) | 5 | *(158 recorded)* | *(0 recorded)* | Artifact-only evidence bundle |

---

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

For the three iOS 17 apps (`decido-lemmaswift`, `talktimer-lemmaswift`, `kitchenscale-lemmaswift`), run `./<app>/verify.sh` to generate the Xcode project and build against the iOS 17 Simulator SDK.

## License

MIT License — Copyright (c) 2026 midspiral. See [LICENSE](LICENSE).
