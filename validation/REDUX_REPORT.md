# LemmaSwift Redux Validation Report

This report compares the pre-redux baseline (`baseline-pre-redux`, `db23d27`) against the `lemmaswift-redux` branch — Phase 1 semantic hardening (`08d7d19`), Phase 2 readability & LOC consolidation (`645c762`), review follow-up hardening (`27eca37`), Track A1 conformance & mutation pass (`ed2d106`), Track B latency, name stabilization & diagnostics (`030bae0`), Track A3 evaluation-preserving construction discipline & Core IR invariant validation (`205e50e`), and Track C release polish, tutorials, Dafny keyword escaping & `0.1.0` version bump (`bb029b2`) — across the LemmaSwift test suite, the 17 greenfield showcase applications, and the 14 live brownfield open-source repositories.

## 1. Architecture & Codebase Summary

| Metric | `baseline-pre-redux` (`db23d27`) | Redux Phase 1 (`08d7d19`) | Redux `0.1.0` (`bb029b2`) | Net Delta vs Baseline |
| --- | --- | --- | --- | --- |
| Source files in `tools/src/` | 22 flat files | 23 files across 5 layers | 23 files across 5 dependency layers (`Core/`, `Trust/`, `Compiler/`, `Frontend/`, `CLI/`) | +1 file (`Core/builtins.swift`) |
| Production LOC (`tools/src/`) | 19,400 LOC | 20,416 LOC | **20,084 LOC** | **+684 LOC** (-332 LOC since Phase 1, including `Core/builtins.swift`, soundness hardening, compiler-session caching, rich diagnostics, evaluation-preserving combinators, Core IR invariant validation, and Dafny 4.11 reserved-keyword escaping) |
| Longest non-lexer function | 275 LOC (`SpecificationSource.init`), 205 LOC (`DafnyContext.expression`), 198 LOC (`forStatement`), 196 LOC (`mapType`), 195 LOC (`emitDafny`), 190 LOC (`translateModuleCore`) | 189 LOC max across all 5 layers | **187 LOC** max (`Core/transform.swift:expression`; all 6 original hotspots decomposed) | **-88 LOC peak** |
| Swift compiler warnings (`swift build`) | — | 0 | **0** (Debug & Release) | Clean build |
| `KitchenScaleCore` translation latency | 152.69s (Debug) | — | **18.69s Debug (8.2x) / 15.22s Release (10.0x)** (`signatures` 32.9s→0.52s, `translateFunctions` 93.0s→8.29s, `specBuild` 5.6s→0.16s) | **8.2x–10.0x faster** |
| Open Part I Soundness Issues (`SI-*`) | 4 open (`SI-09`, `SI-18`, `SI-19`, `SI-28`) | 0 open | **0 open** (closed `SI-09`, `SI-18`, `SI-19`, `SI-28`, `SI-29`, `Array.startIndex`, `Set<Data>.insert`/`.remove` returned `startIndex`, `Array.distance`/`index` dropped receiver & reversed args, and `Array` closed-range subscript order) | **-4 open (+7 found & fixed)** |
| Open Small Bugs (`EN-25`) | 1 open | 0 open | **0 open** (unified per-field struct/enum/Data init, `init!`, `SelfInitFinder`, offset-keyed ghosts, `try derivedLogicalBody`, `mathematical`-mode nested `Data` validity, first-order `SeqCompact`) | **-1 open** |
| Soundness regression checks (`test-soundness.sh`) | 174 checks | 226 checks | **244 checks** | +70 checks |
| Differential Swift-vs-Dafny conformance oracle (`test-conformance.sh`) | None | 86 value + 18 opaque NFC + 9 real `SIGTRAP` trap pairs + 2 anti-vacuity mutations | **89 value + 18 opaque NFC + 38 concrete `SIGTRAP` trap pairs + 2 anti-vacuity mutations** (44 executable preconditions mutation-tested, 0 surviving non-redundant mutations) | Independent oracle + mutation audit |
| Hidden axioms in `__LemmaSwiftSupport.dfy` | 0 | 0 | **0** | Maintained |
| Dropped features | — | 0 | **0** | Zero feature regressions |

### Layer Breakdown (`tools/src/`: Phase 1 `08d7d19` -> `0.1.0` `bb029b2`)

| Layer | Files | Phase 1 (`08d7d19`) | `0.1.0` (`bb029b2`) | Delta vs Phase 1 | Responsibility |
| --- | ---: | ---: | ---: | ---: | --- |
| `Core/` | 6 | 4,485 | 4,608 | +123 | Verification IR + `isPureAtomic` + unified `forEachDirectPart` walker, exhaustive 120-op `BuiltinDescriptor` enforcement + `validateVerificationFunctions` (`Core/builtins.swift`), stabilized Dafny codegen + Dafny 4.11 reserved-identifier escaping + `runDafnyProcess`, axiom-free support prelude, executable lowering, text profiles |
| `Trust/` | 2 | 1,893 | 1,892 | -1 | Full Dafny lexer + additions-only structural proof gate (`ProofAdditions`), `dafny audit` reconciliation, atomic manifest staging, enriched failed-proof & conflict diagnostics |
| `Compiler/` | 4 | 2,757 | 2,862 | +105 | Toolchain-paired `swiftc` + `sourcekitdInProc` with cached snapshot/range-index queries, SILGen witness-table oracle, spec dialect rewriter, annotation attachment, single-parse compiler-checked spec helper synthesis |
| `Frontend/` | 8 | 10,352 | 9,900 | -452 | Swift-to-IR translation (selection, nominal catalog, type mapping, expressions, encapsulated `MatchedMemberCall`/`evalInOrder`/`emitBuiltin`/`withOrderedClosedRange` stdlib combinators, Foundation/extern allowlist, statements, switches, unified initializers) |
| `CLI/` | 3 | 929 | 822 | -107 | Command dispatch (`0.1.0`), workspace config, and JSON extract export |
| **Total** | **23** | **20,416** | **20,084** | **-332** | Authoritative spec in `LemmaSwift/Docs/SEMANTICS.md`; architecture map in `LemmaSwift/Docs/CODEBASE_MAP.md` |

### Consolidation, Conformance & Performance Commits (`b24128b..bb029b2`)
1. **`b24128b` (`Core/` + `CLI/`, `-286` LOC):** Unified `VerificationStatement.forEachDirectPart` walker across `DafnyContext.bind`, `DafnySupportNeeds`, and text-origin analysis; parametric signed/ASCII/byte-swap support emission; shared `ScopeSnapshot` and `ExtractedCallable` factories.
2. **`e8f04d7` (`Compiler/`, `-171` LOC):** Unified `GhostClause` marker emission, `clone`/`cloneInit` ghost helpers, `HelperBuilder.appendClauses`, `SwiftCompiler.runSwiftc`, and `CompilerSession.decodeSymbol`.
3. **`81d6dcb` (`Frontend/expressions*.swift`, `-222` LOC):** Shared `matchMemberCall`, `optionalCountArg`, unified `integerConversionCall`, declarative `setOps`, `invokeVerifiedSignature`, `memberwiseStructConstruction`, `rawValueInitExpression`, and `stdlibDataInitExpression`.
4. **`009f301` (`Frontend/statements*.swift`, `resolve.swift`, `extract.swift`, `nominals.swift`, `types.swift`, `-389` LOC):** Unified `delegatingVerifiedInit` across Data/Struct/Enum, `resolveCallableOwner` (preserving caseless namespace enum static methods), `probeResultType`, `resolveMutatingCall`/`emitMutatingCall`, `CollectionMutationTarget.directOrPath`, `lowerForBody`, and `supportsStructuralTrait`.
5. **`645c762` (`Frontend/`, `Core/`, `Trust/`, `-90` LOC):** Unified `lowerDirectEffectfulBinding`, `iterableSequence`, `decodeCharacterLiteral`, `flushNestedArms`, `qualifyModulePrefix`, shared `runDafnyProcess` + `StagedModuleSpec`, declarative `disallowedAttributePairs` in `ProofAdditions.trustsFact`, and synced `Docs/CODEBASE_MAP.md`.
6. **`c31c9c9` (Docs & Site CI):** Repaired all 310 moved relative documentation links across 33 files (0 remaining non-archive broken links; `CI=1 node site/scripts/sync-docs.mjs` passing), removed stale `===`/`!==`/`undefined` alias documentation, and tempered `Docs/SEMANTICS.md` to state the `Core/`/`Trust/` vs `Frontend/`/`Compiler/` TCB split accurately.
7. **`27eca37` (`Core/` + `Frontend/` soundness & descriptor enforcement, `+24` LOC):** Fixed the discarded-receiver `Array.startIndex` (`rows[0].startIndex`) soundness bug via `.arrayStartIndex`, actively enforced `BuiltinDescriptor.arity`, `.evaluation`, and `.dataIndex` in `Core/transform.swift` and `Core/dafny.swift`, and added a compiled-Swift `SIGTRAP` conformance trap pair (`array_start_index_oob_receiver`) plus 3 soundness regression checks (`229` total).
8. **`ed2d106` (Track A1 — Conformance & Mutation Pass):** Fixed a real `Set<Data>.insert`/`.remove` returned-element `startIndex` soundness bug via `BuiltinOp.dataUnknownStartIndex`; upgraded `tools/test-conformance.sh` to **34 concrete-input `SIGTRAP` trap pairs** (covering evaluation order, discarded operands, representation identity, slices, fixed-width arithmetic, and overflow guards), 8 value suites, 18 opaque NFC tests, and 2 anti-vacuity checks; expanded `tools/test-soundness.sh` to **236 checks**; and mutation-tested 44 executable preconditions (0 surviving non-redundant mutations).
9. **`030bae0` (Track B — Latency, Name Stabilization & Diagnostics):** Eliminated redundant SourceKit snapshot reads, linear type lookups, and repeated spec-helper reparsing, cutting `KitchenScaleCore` translation from **152.69s → 18.69s Debug (8.2x) / 15.22s Release (10.0x)**; stabilized generated Dafny identifiers via per-base `DafnyNameAllocator` counters (`res0` allocated before body binding, `tmp` starting at `1`) and canonical `(name, id)` sorting of `datatypes` & `opaqueTypes`; and enriched failed-proof diagnostics (`[staged, not written to disk; Swift: <owner>]`, resolved macOS `/private/var` paths, inlined failing Dafny line, `--emit-only`/`regen` hint, and proof filename in `ProofMerge` conflicts).
10. **`205e50e` (Track A3 — Evaluation-Preserving Construction Discipline & Core IR Validation):** Encapsulated `MatchedMemberCall` (`private` receiver/argument syntax) and added `evalInOrder`, `emitBuiltin`, and unified `withOrderedClosedRange` combinators in `Frontend/expressions-stdlib.swift`; fixed 4 real evaluation-preservation bugs caught by construction (`Array.distance(from:to:)` dropped receiver + reversed `from`/`to`, `Array.index(_:offsetBy:)` and `Array.index(after:)` dropped receiver, and `Array` closed-range subscripts evaluated `lo...hi` before `base`); added pre-emission `validateVerificationFunctions` in `Core/builtins.swift`; expanded `tools/test-conformance.sh` to **38 concrete `SIGTRAP` trap pairs** and `tools/test-soundness.sh` to **244 checks**; and confirmed **31 / 31 live projects 100% byte-identically fresh** with zero proof churn.
11. **`bb029b2` (Track C — Pre-`0.1.0` Docs/CLI Polish, Tutorial Suite & Dafny Keyword Escaping):** Published `Docs/SEMANTICS.md` on the docs site (`/semantics/`), authored the end-to-end *Proving Binary Search* tutorial (`/tutorials/binary-search/`) with Markdown-extracting `tools/test-tutorial.sh` wired into `tools/check.sh` and `tools/Package.swift`, fixed missing Dafny 4.11 reserved-identifier escaping (`array`, `array<N>`, `bv<N>`, `expect`, `imap`, `iset`, etc. in `Core/dafny.swift`), synced CLI `--help` / READMEs, bumped `lemmaSwiftVersion` to `0.1.0`, and re-verified **22 / 22 offline test suites** + **31 / 31 live projects 100% byte-identically fresh**.

## 2. Key Semantic Hardening Highlights

1. **Differential Conformance Oracle (`EN-17`, `fd1cff3`):** Executes compiled Swift 6 binaries alongside `lemmaswift check` and Dafny verification across integer arithmetic, fixed-width/bitwise operations, `Foundation.Data` slices, ASCII parsing, optionals, `mutating throws`, initializer default evaluation order, collections/closures, and `opaque` Unicode NFC. Immediately exposed and fixed **`SI-29`** (`UInt8("-0")` returning `Optional(0)` in Apple Swift 6.4).
2. **Exhaustive Builtin Contracts & Stdlib Identity (`EN-18` + `SI-28`, `336dee8`):** Consolidated all 118 `BuiltinOp` contracts into `Core/builtins.swift` (no `default:` fallback) and closed all residual `moduleName` shadowing gaps (including `[Int]()` / `[K: V]()` sugar constructors via SourceKit `indexsource` constructor references).
3. **Closed All Remaining Part I Soundness Issues (`SI-09`, `SI-18`, `SI-19`, `49334ad`):**
   - `SI-09`: Added per-binding and per-mutation monotonic `origin: int` provenance to `SwiftTextIndex`, blocking cross-string, `Substring`-vs-`String(sub)`, and post-mutation index aliasing.
   - `SI-18`: Removed legacy JS-style `undefined -> nil` and `===`/`!==` spec rewrites, rejected declaration annotations on nested local `func`s fail-closed, and fixed local-function body `//@ assert` USR alias chaining.
   - `SI-19`: Replaced the syntactic blocklist for ignored `//@ extern` arguments with a strict compiler-checked allowlist rejecting unverified `CustomStringConvertible.description`, custom string interpolations, postfix operators, unverified computed properties, and IUO coercions. On production `Signal-iOS`, this caught two real unverified `CustomStringConvertible.description` getters (`GroupV2Access.description`, now `//@ verify`; and `ValidatedMessageBodyAttachmentProtos.description`, now explicitly audited `//@ extern`).
4. **Unified Initializers, `EN-25`, & First-Order `SeqCompact` (`40a732d`, `08d7d19`):** Replaced the 4-way struct initializer lowering with one per-field pipeline emitting readable `self_<field>` locals, wired `init!` into `implicitUnwraps`, keyed ghost variables by declaration offset, unified `mathematical`-mode nested `Data`/`Set<Data>`/`Dictionary<Data, V>` validity, surfaced `try derivedLogicalBody` errors, and replaced higher-order `SeqCompactMap` with first-order `SeqCompact`.

## 3. LemmaSwift Tool Test Gate (`bb029b2`, `0.1.0`)

- **22 / 22 offline suites** in `tools/check.sh` passed with **0 compiler warnings** in both Debug and Release builds (`test-verification.sh`, `test-soundness.sh` 244 checks, `test-conformance.sh` 38 concrete trap pairs, `test-tutorial.sh` end-to-end Markdown-extracted tutorials, `test-optionals.sh`, `test-root-proof.sh`, `test-all-satisfy.sh`, `test-compiler-context.sh`, `test-enums.sh`, `test-contains.sh`, `test-opaque-types.sh`, `test-structs.sh`, `test-untyped-throws.sh`, `test-annotations.sh`, `test-radix-closures.sh`, `test-workspace-proof.sh`, `test-text.sh`, `test-ls-b18.sh`, `test-naming.sh`, `test-nominals.sh`, `test-fixtures.sh`, `test-workspace.sh`).
- `CI=1 node site/scripts/sync-docs.mjs` passed with 0 broken links across all 7 synced docs and all 13 Starlight routes, and `./scripts/swift-examples-build.sh` passed.
- `test-pairs.sh`'s Swift fixture (`tools/fixtures/paired.swift`) verified independently (`24 verified, 0 errors`; the npmjs.org fetch of `lemmascript@0.6.1` requires network access outside the offline sandbox).

## 4. Greenfield Showcase Suite (17 / 17 Passed · 100% Byte-Identical Freshness on `bb029b2`)

All 17 showcase apps passed full `lemmaswift check`, strict 0-finding `dafny audit`, and `lemmaswift freshness` on `030bae0` (with zero Swift source changes; one-time stabilized constructor/local name ports in `compiler-lemmaswift`, `sheet-lemmaswift`, and `kitchenscale-lemmaswift` also passed their full `./verify.sh` suites including native Swift 6 tests and iOS/macOS app builds), and re-validated **17 / 17 byte-identically fresh** against `bb029b2` (passing `validateVerificationFunctions` and Dafny reserved-keyword escaping with zero proof churn):

| # | App | Status | Verified Obligations | Audit Findings | Proof Notes on `030bae0` |
| --- | --- | --- | ---: | ---: | --- |
| 1 | `quota-lemmaswift` | PASS | 90 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 2 | `sayings-lemmaswift` | PASS | 160 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 3 | `crdt-lemmaswift` | PASS | 107 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 4 | `rope-lemmaswift` | PASS | 518 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 5 | `policy-lemmaswift` | PASS | 63 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 6 | `raft-lemmaswift` | PASS | 81 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 7 | `ledger-lemmaswift` | PASS | 106 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 8 | `compiler-lemmaswift` | PASS | 208 | 0 | Ported `OpCode` constructors (`sub0..lt0`) in `CompilerCorrectnessProofs.dfy`; full `./verify.sh` passed |
| 9 | `wire-lemmaswift` | PASS | 403 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 10 | `sat-lemmaswift` | PASS | 179 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 11 | `regex-lemmaswift` | PASS | 222 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 12 | `rbtree-lemmaswift` | PASS | 3,491 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 13 | `vault-lemmaswift` | PASS | 173 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 14 | `sheet-lemmaswift` | PASS | 186 | 0 | Ported `CellContent`/`CellValue` constructors in `SheetProofs.dfy`; full `./verify.sh` passed |
| 15 | `decido-lemmaswift` | PASS | 124 | 0 | Generated proofs refreshed for stabilized names (0 Swift changes) |
| 16 | `talktimer-lemmaswift` | PASS | 548 | 0 | Generated proofs refreshed; full `./verify.sh` + Swift 6 tests + iOS Simulator build passed |
| 17 | `kitchenscale-lemmaswift` | PASS | 1,637 | 0 | Ported stabilized local/temp names in `KitchenScaleCore/*.dfy`; full 6-gate `./verify.sh` passed (15.2s translation) |
| **Total** | **17 / 17 Showcase Apps** | **PASS** | **8,296** | **0** | Committed on `lemmaswift-redux` (`main` untouched; 0 Swift changes) |

## 5. Brownfield Open-Source Validation Suite (14 / 14 Live Repos Passed · 100% Byte-Identical Freshness on `bb029b2`)

All baseline branches (`lemmaswift0` / `main0`) preserve the pinned `BASELINE.md` SHAs. All 14 live brownfield repositories passed full verification (`lemmaswift check`, `lemmaswift freshness`, `dafny audit` allowlists, comments-only diff gates, and live runtime witnesses where present) on `030bae0` with **zero executable Swift edits**, and re-validated **14 / 14 byte-identically fresh** against `bb029b2` (passing `validateVerificationFunctions` and Dafny reserved-keyword escaping with zero proof churn):

| # | Repository | Baseline Branch / SHA | Redux Branch / SHA | Status | Verified Obligations | Notes |
| --- | --- | --- | --- | --- | ---: | --- |
| 1 | `bitwarden-ios` | `lemmaswift` (`d760bd9b1`) | `lemmaswift-redux` (`f4d8481f7`) | PASS | 396 | Ported `SessionTimeoutValue` constructors + midpoint `{:split_here}` in `GeneratorState+PasswordState.dfy` (4.8s vs 120s+ under parallel load; 0 Swift changes) |
| 2 | `duckduckgo-apple-browsers` | `lemmaswift` (`fef6e67f16`) | `lemmaswift-redux` (`5865eb67c8`) | PASS | 595 | Ported `DDGAIChatAccess` enum constructors (`unknown`/`free0`/`plus0`/`pro0`/`none0`); all 15 modules audited & fresh (0 Swift changes) |
| 3 | `swift-asn1` | `lemmaswift` (`ca9969f`) | `lemmaswift-redux` (`58dc644`) | PASS | 294 | Generated proofs refreshed only; full `./verify-all.sh` passed (0 Swift changes) |
| 4 | `swift-certificates` | `lemmaswift` (`44abb3b`) | `lemmaswift-redux` (`bac3424`) | PASS | 233 | Ported `VerificationResult_PolicyFailure_init0` in `Verifier.dfy`; all 6 modules verified, fresh & audited (0 Swift changes) |
| 5 | `swift-http-types` | `lemmaswift` (`2f9e026`) | `lemmaswift-redux` (`6854fb8`) | PASS | 542 | Generated proofs refreshed only; full `./verify-all.sh` passed (0 Swift changes) |
| 6 | `swiftlang-sourcekit-lsp` | `lemmaswift` (`adffa8de`) | `lemmaswift-redux` (`0af64711`) | PASS | 125 | Generated proofs refreshed only; all 6 gates + standalone bug proofs + live witnesses passed (0 Swift changes) |
| 7 | `apple-container` | `lemmaswift` (`ca49f38`) | `lemmaswift-redux` (`bddeffa`) | PASS | 205 | Ported `ClusterState`/`RuntimeStatus` constructors in `ClusterStatusCore/Theorems.dfy`; all 6 gates + live witnesses passed (0 Swift changes) |
| 8 | `apple-swift-homomorphic-encryption` | `lemmaswift` (`d17a728`) | `lemmaswift-redux` (`f60f211`) | PASS | 141 | Generated proofs refreshed only; full `./verify-all.sh` passed (0 Swift changes) |
| 9 | `purchases-ios` | `main` (`8575056`) | `lemmaswift-redux` (`d16b176`) | PASS | 178 | Generated proofs refreshed only; full `./verify-all.sh` + 217 standalone bug proofs + live witnesses passed (0 Swift changes) |
| 10 | `stripe-ios` | `main` (`1de73e9`) | `lemmaswift-redux` (`5724542`) | PASS | 221 | Generated proofs refreshed only; full `./verify-all.sh` + 136 standalone bug proofs + live witnesses passed (0 Swift changes) |
| 11 | `firebase-ios-sdk` | `main` (`90e94cc`) | `lemmaswift-redux` (`4cf0f5b`) | PASS | 303 | Generated proofs refreshed only; full `./verify-all.sh` + 28 standalone bug proofs + live witnesses passed (0 Swift changes) |
| 12 | `ultralytics-yolo-ios-app` | `main` (`ec7b560`) | `lemmaswift-redux` (`38adbfd`) | PASS | 199 | Generated proofs refreshed on new `lemmaswift-redux` branch (`main` untouched); full `./verify-all.sh` + live witnesses passed (0 Swift changes) |
| 13 | `Signal-iOS` (23 / 23 modules) | `lemmaswift` (`620391a6e3`) | `lemmaswift-redux` (`7b61ef749e`) | PASS | 1,054 | Ported stabilized local/constructor names across 20 authored `.dfy` files; all 23 modules verified, fresh, comments-only (vs `private/main`), exact `dafny audit` allowlist passed (0 Swift changes vs prior redux commit) |
| 14 | `KeePassium` (10 / 10 non-Base64 modules) | `lemmaswift` (`25f003a8`) | `lemmaswift-redux` (`eeea38c2`) | PASS | 348 | Ported `DatabaseLockTimeout.never1` in `Settings+locks.dfy`; all 10 non-Base64 modules verified, fresh, comments-only, exact `dafny audit` allowlist passed (local-only; upstream untouched; 0 Swift changes) |
| — | `FluidAudio` | `main` (`a93032f`) | *(unchanged on `main`)* | ARCHIVED | — | Same missing source (`Shared/AppLogger.swift`) as in baseline |
| **Total** | **14 / 14 Live Brownfield Repos** | — | — | **PASS** | **4,834** | **0 executable Swift modifications** |

**Combined Validation Total:** **31 / 31 live projects passing — 13,130 verified Dafny proof obligations, 0 errors, 0 dropped features, 0 open Part I soundness issues.**
