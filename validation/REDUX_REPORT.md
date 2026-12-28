# LemmaSwift Redux Validation Report

This report compares the pre-redux baseline (`baseline-pre-redux`, `db23d27`) against the `lemmaswift-redux` branch — Phase 1 semantic hardening (`08d7d19`) and Phase 2 readability & LOC consolidation (`645c762`) — across the LemmaSwift test suite, the 17 greenfield showcase applications, and the 14 live brownfield open-source repositories.

## 1. Architecture & Codebase Summary

| Metric | `baseline-pre-redux` (`db23d27`) | Redux Phase 1 (`08d7d19`) | Redux Phase 2 (`645c762`) | Net Delta vs Baseline |
| --- | --- | --- | --- | --- |
| Source files in `tools/src/` | 22 flat files | 23 files across 5 layers | 23 files across 5 dependency layers (`Core/`, `Trust/`, `Compiler/`, `Frontend/`, `CLI/`) | +1 file (`Core/builtins.swift`) |
| Production LOC (`tools/src/`) | 19,400 LOC | 20,416 LOC | **19,258 LOC** | **-142 LOC** (-1,158 LOC in Phase 2, even with +391 LOC `Core/builtins.swift` & full soundness hardening) |
| Longest non-lexer function | 275 LOC (`SpecificationSource.init`), 205 LOC (`DafnyContext.expression`), 198 LOC (`forStatement`), 196 LOC (`mapType`), 195 LOC (`emitDafny`), 190 LOC (`translateModuleCore`) | 189 LOC max across all 5 layers | **187 LOC** max (`Core/transform.swift:expression`; all 6 original hotspots decomposed) | **-88 LOC peak** |
| Swift compiler warnings (`swift build`) | — | 0 | **0** | Clean build |
| Open Part I Soundness Issues (`SI-*`) | 4 open (`SI-09`, `SI-18`, `SI-19`, `SI-28`) | 0 open | **0 open** (closed `SI-09`, `SI-18`, `SI-19`, `SI-28`, plus newly discovered `SI-29`) | **-4 open (+1 found & fixed)** |
| Open Small Bugs (`EN-25`) | 1 open | 0 open | **0 open** (unified per-field struct/enum/Data init, `init!`, `SelfInitFinder`, offset-keyed ghosts, `try derivedLogicalBody`, `mathematical`-mode nested `Data` validity, first-order `SeqCompact`) | **-1 open** |
| Soundness regression checks (`test-soundness.sh`) | 174 checks | 226 checks | **226 checks** | +52 checks |
| Differential Swift-vs-Dafny conformance oracle (`test-conformance.sh`) | None | 86 value + 18 opaque NFC + 9 real `SIGTRAP` trap pairs + 2 anti-vacuity mutations | **86 value + 18 opaque NFC + 9 real `SIGTRAP` trap pairs + 2 anti-vacuity mutations** | New independent oracle |
| Hidden axioms in `__LemmaSwiftSupport.dfy` | 0 | 0 | **0** | Maintained |
| Dropped features | — | 0 | **0** | Zero feature regressions |

### Layer Breakdown (`tools/src/`: Phase 1 `08d7d19` -> Phase 2 `645c762`)

| Layer | Files | Phase 1 (`08d7d19`) | Phase 2 (`645c762`) | Phase 2 Delta | Responsibility |
| --- | ---: | ---: | ---: | ---: | --- |
| `Core/` | 6 | 4,485 | 4,318 | -167 | Verification IR + unified `forEachDirectPart` walker, exhaustive `BuiltinOp` contracts (`Core/builtins.swift`), Dafny codegen + `runDafnyProcess`, axiom-free support prelude, executable lowering, text profiles |
| `Trust/` | 2 | 1,893 | 1,854 | -39 | Full Dafny lexer + additions-only structural proof gate (`ProofAdditions`), `dafny audit` reconciliation, atomic manifest staging |
| `Compiler/` | 4 | 2,757 | 2,586 | -171 | Toolchain-paired `swiftc` + `sourcekitdInProc`, SILGen witness-table oracle, spec dialect rewriter, annotation attachment, compiler-checked spec helper synthesis |
| `Frontend/` | 8 | 10,352 | 9,679 | -673 | Swift-to-IR translation (selection, nominal catalog, type mapping, expressions, stdlib/Foundation/extern allowlist, statements, switches, unified initializers) |
| `CLI/` | 3 | 929 | 821 | -108 | Command dispatch, workspace config, and JSON extract export |
| **Total** | **23** | **20,416** | **19,258** | **-1,158** | Authoritative spec in `LemmaSwift/Docs/SEMANTICS.md`; architecture map in `LemmaSwift/Docs/CODEBASE_MAP.md` |

### Phase 2 Readability & LOC Consolidation Commits (`b24128b..645c762`)
1. **`b24128b` (`Core/` + `CLI/`, `-286` LOC):** Unified `VerificationStatement.forEachDirectPart` walker across `DafnyContext.bind`, `DafnySupportNeeds`, and text-origin analysis; parametric signed/ASCII/byte-swap support emission; shared `ScopeSnapshot` and `ExtractedCallable` factories.
2. **`e8f04d7` (`Compiler/`, `-171` LOC):** Unified `GhostClause` marker emission, `clone`/`cloneInit` ghost helpers, `HelperBuilder.appendClauses`, `SwiftCompiler.runSwiftc`, and `CompilerSession.decodeSymbol`.
3. **`81d6dcb` (`Frontend/expressions*.swift`, `-222` LOC):** Shared `matchMemberCall`, `optionalCountArg`, unified `integerConversionCall`, declarative `setOps`, `invokeVerifiedSignature`, `memberwiseStructConstruction`, `rawValueInitExpression`, and `stdlibDataInitExpression`.
4. **`009f301` (`Frontend/statements*.swift`, `resolve.swift`, `extract.swift`, `nominals.swift`, `types.swift`, `-389` LOC):** Unified `delegatingVerifiedInit` across Data/Struct/Enum, `resolveCallableOwner` (preserving caseless namespace enum static methods), `probeResultType`, `resolveMutatingCall`/`emitMutatingCall`, `CollectionMutationTarget.directOrPath`, `lowerForBody`, and `supportsStructuralTrait`.
5. **`645c762` (`Frontend/`, `Core/`, `Trust/`, `-90` LOC):** Unified `lowerDirectEffectfulBinding`, `iterableSequence`, `decodeCharacterLiteral`, `flushNestedArms`, `qualifyModulePrefix`, shared `runDafnyProcess` + `StagedModuleSpec`, declarative `disallowedAttributePairs` in `ProofAdditions.trustsFact`, and synced `Docs/CODEBASE_MAP.md`.

Every Phase 2 commit produced **zero generated `.dfy` / `.dfy.gen` artifact diffs** across all 31 live projects (`100%` byte-identical freshness).

## 2. Key Semantic Hardening Highlights

1. **Differential Conformance Oracle (`EN-17`, `fd1cff3`):** Executes compiled Swift 6 binaries alongside `lemmaswift check` and Dafny verification across integer arithmetic, fixed-width/bitwise operations, `Foundation.Data` slices, ASCII parsing, optionals, `mutating throws`, initializer default evaluation order, collections/closures, and `opaque` Unicode NFC. Immediately exposed and fixed **`SI-29`** (`UInt8("-0")` returning `Optional(0)` in Apple Swift 6.4).
2. **Exhaustive Builtin Contracts & Stdlib Identity (`EN-18` + `SI-28`, `336dee8`):** Consolidated all 118 `BuiltinOp` contracts into `Core/builtins.swift` (no `default:` fallback) and closed all residual `moduleName` shadowing gaps (including `[Int]()` / `[K: V]()` sugar constructors via SourceKit `indexsource` constructor references).
3. **Closed All Remaining Part I Soundness Issues (`SI-09`, `SI-18`, `SI-19`, `49334ad`):**
   - `SI-09`: Added per-binding and per-mutation monotonic `origin: int` provenance to `SwiftTextIndex`, blocking cross-string, `Substring`-vs-`String(sub)`, and post-mutation index aliasing.
   - `SI-18`: Removed legacy JS-style `undefined -> nil` and `===`/`!==` spec rewrites, rejected declaration annotations on nested local `func`s fail-closed, and fixed local-function body `//@ assert` USR alias chaining.
   - `SI-19`: Replaced the syntactic blocklist for ignored `//@ extern` arguments with a strict compiler-checked allowlist rejecting unverified `CustomStringConvertible.description`, custom string interpolations, postfix operators, unverified computed properties, and IUO coercions. On production `Signal-iOS`, this caught two real unverified `CustomStringConvertible.description` getters (`GroupV2Access.description`, now `//@ verify`; and `ValidatedMessageBodyAttachmentProtos.description`, now explicitly audited `//@ extern`).
4. **Unified Initializers, `EN-25`, & First-Order `SeqCompact` (`40a732d`, `08d7d19`):** Replaced the 4-way struct initializer lowering with one per-field pipeline emitting readable `self_<field>` locals, wired `init!` into `implicitUnwraps`, keyed ghost variables by declaration offset, unified `mathematical`-mode nested `Data`/`Set<Data>`/`Dictionary<Data, V>` validity, surfaced `try derivedLogicalBody` errors, and replaced higher-order `SeqCompactMap` with first-order `SeqCompact`.

## 3. LemmaSwift Tool Test Gate (`645c762`)

- **21 / 21 offline suites** in `tools/check.sh` passed with **0 compiler warnings** (`test-verification.sh`, `test-soundness.sh` 226 checks, `test-conformance.sh`, `test-optionals.sh`, `test-root-proof.sh`, `test-all-satisfy.sh`, `test-compiler-context.sh`, `test-enums.sh`, `test-contains.sh`, `test-opaque-types.sh`, `test-structs.sh`, `test-untyped-throws.sh`, `test-annotations.sh`, `test-radix-closures.sh`, `test-workspace-proof.sh`, `test-text.sh`, `test-ls-b18.sh`, `test-naming.sh`, `test-nominals.sh`, `test-fixtures.sh`, `test-workspace.sh`).
- `test-pairs.sh`'s Swift fixture (`tools/fixtures/paired.swift`) verified independently (`24 verified, 0 errors`; the npmjs.org fetch of `lemmascript@0.6.1` requires network access outside the offline sandbox).

## 4. Greenfield Showcase Suite (17 / 17 Passed · 100% Byte-Identical Freshness on `645c762`)

All 17 showcase apps passed full `./verify.sh` on `08d7d19` (LemmaSwift formal verification, strict 0-finding `dafny audit`, proof freshness, and native Swift 6 test suites) and re-validated **17 / 17 byte-identically fresh** (`lemmaswift freshness`) against `645c762` with zero artifact changes:

| # | App | Status | Verified Obligations | Audit Findings | Proof Diff vs `main` (`dac0b2f`) |
| --- | --- | --- | ---: | ---: | --- |
| 1 | `quota-lemmaswift` | PASS | 90 | 0 | Clean (0 diff) |
| 2 | `sayings-lemmaswift` | PASS | 160 | 0 | Clean (0 diff) |
| 3 | `crdt-lemmaswift` | PASS | 107 | 0 | Clean (0 diff) |
| 4 | `rope-lemmaswift` | PASS | 518 | 0 | Clean (0 diff) |
| 5 | `policy-lemmaswift` | PASS | 63 | 0 | Clean (0 diff) |
| 6 | `raft-lemmaswift` | PASS | 81 | 0 | Clean (0 diff) |
| 7 | `ledger-lemmaswift` | PASS | 106 | 0 | Clean (0 diff) |
| 8 | `compiler-lemmaswift` | PASS | 208 | 0 | Clean (0 diff) |
| 9 | `wire-lemmaswift` | PASS | 403 | 0 | Clean (0 diff) |
| 10 | `sat-lemmaswift` | PASS | 179 | 0 | Clean (0 diff) |
| 11 | `regex-lemmaswift` | PASS | 222 | 0 | Clean (0 diff) |
| 12 | `rbtree-lemmaswift` | PASS | 3,491 | 0 | Clean (0 diff) |
| 13 | `vault-lemmaswift` | PASS | 173 | 0 | Generated proofs refreshed (`SwiftTextIndex`, `SeqCompact`, `self_<field>`) |
| 14 | `sheet-lemmaswift` | PASS | 186 | 0 | Generated proofs refreshed (`SwiftTextIndex`, `self_<field>`) |
| 15 | `decido-lemmaswift` | PASS | 124 | 0 | Clean (0 diff) |
| 16 | `talktimer-lemmaswift` | PASS | 548 | 0 | Generated proofs refreshed (`self_<field>`) |
| 17 | `kitchenscale-lemmaswift` | PASS | 1,637 | 0 | Generated proofs refreshed (`self_<field>`) |
| **Total** | **17 / 17 Showcase Apps** | **PASS** | **8,296** | **0** | Committed on `lemmaswift-redux` (`main` untouched) |

## 5. Brownfield Open-Source Validation Suite (14 / 14 Live Repos Passed · Re-Validated on `645c762`)

All baseline branches (`lemmaswift` / `main`) remain untouched at their pinned `BASELINE.md` SHAs. On `645c762`, all 13 full brownfield repos confirmed **100% byte-identical freshness** (`lemmaswift freshness`), and `KeePassium`'s 10 non-Base64 modules confirmed **0 generated `.dfy.gen` diffs** plus full `lemmaswift check` verification (348 obligations, 0 errors, with a symmetric 3-line proof hint added to `KPURLReferenceCategory` for deterministic Z3 convergence):

| # | Repository | Baseline Branch / SHA | Redux Branch / SHA | Status | Verified Obligations | Notes |
| --- | --- | --- | --- | --- | ---: | --- |
| 1 | `bitwarden-ios` | `lemmaswift` (`d760bd9b1`) | `lemmaswift-redux` (`c6d83a8d2`) | PASS | 395 | Generated proofs refreshed only (0 Swift changes) |
| 2 | `duckduckgo-apple-browsers` | `lemmaswift` (`fef6e67f16`) | `lemmaswift-redux` (`e8212f742b`) | PASS | 595 | Generated proofs refreshed only (0 Swift changes) |
| 3 | `swift-asn1` | `lemmaswift` (`ca9969f`) | `lemmaswift-redux` (`6ce6576`) | PASS | 294 | Generated proofs refreshed only (0 Swift changes) |
| 4 | `swift-certificates` | `lemmaswift` (`44abb3b`) | `lemmaswift-redux` (`a414062`) | PASS | 233 | Generated proofs refreshed only (0 Swift changes) |
| 5 | `swift-http-types` | `lemmaswift` (`2f9e026`) | `lemmaswift-redux` (`76a2b3a`) | PASS | 542 | Generated proofs refreshed only (0 Swift changes) |
| 6 | `swiftlang-sourcekit-lsp` | `lemmaswift` (`adffa8de`) | `lemmaswift-redux` (`ec80f969`) | PASS | 125 | Generated proofs refreshed only (0 Swift changes) |
| 7 | `apple-container` | `lemmaswift` (`ca49f38`) | `lemmaswift-redux` (`d311820`) | PASS | 205 | Generated proofs refreshed only (0 Swift changes) |
| 8 | `apple-swift-homomorphic-encryption` | `lemmaswift` (`d17a728`) | `lemmaswift-redux` (`41ed2ae`) | PASS | 141 | Generated proofs refreshed only (0 Swift changes) |
| 9 | `purchases-ios` | `main` (`8575056`) | `lemmaswift-redux` (`0320b39`) | PASS | 178 | Generated proofs refreshed only (0 Swift changes) |
| 10 | `stripe-ios` | `main` (`1de73e9`) | `lemmaswift-redux` (`7cfe7fa`) | PASS | 221 | Generated proofs refreshed only (0 Swift changes) |
| 11 | `firebase-ios-sdk` | `main` (`90e94cc`) | `lemmaswift-redux` (`7bbfdc8`) | PASS | 303 | Generated proofs refreshed only (0 Swift changes; `String.Index` passed out of the box) |
| 12 | `ultralytics-yolo-ios-app` | `main` (`ec7b560`) | *(unchanged on `main`)* | PASS | 199 | Clean (0 diff) |
| 13 | `Signal-iOS` (23 / 23 modules) | `lemmaswift` (`620391a6e3`) | `lemmaswift-redux` (`79bba02905`) | PASS | 1,054 | Strictly comments-only Swift diff (+`//@ verify` on `GroupV2Access.description`, +`//@ extern` on `ValidatedMessageBodyAttachmentProtos.description`); ported `SignalVarintPrefix` (`SI-09`) and `SignalPaymentValidity` (`SeqCompact`) proof hints; exact `dafny audit` allowlist passed |
| 14 | `KeePassium` (10 / 10 non-Base64 modules) | `lemmaswift` (`25f003a8`) | `lemmaswift-redux` (`67878953`) | PASS | 348 | Updated `BitwardenImporter.dfy` proof hint from `SeqCompactMap` to `SeqCompact` and stabilized symmetric `KPURLReferenceCategory` prepaid prefix hint (0 Swift changes; off-main `KPPasskeyBase64URL` skipped as in baseline) |
| — | `FluidAudio` | `main` (`a93032f`) | *(unchanged on `main`)* | ARCHIVED | — | Same missing source (`Shared/AppLogger.swift`) as in baseline |
| **Total** | **14 / 14 Live Brownfield Repos** | — | — | **PASS** | **4,833** | **0 executable Swift modifications** |

**Combined Validation Total:** **31 / 31 live projects passing — 13,129 verified Dafny proof obligations, 0 errors, 0 dropped features, 0 open Part I soundness issues.**
