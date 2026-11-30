# policy-lemmaswift — Verified Capability / Policy Compiler & Zanzibar-Lite ReBAC Engine

A standalone Swift 6 case study proving **Policy AST compiler correctness**, **Deny-Overrides**, **Global Revocation Completeness**, and **Least-Privilege Non-Interference** using [LemmaSwift](../LemmaSwift) (`textProfile = "opaque"`, `integerModel = "mathematical"`) and Dafny 4.11 with **zero axioms** and **zero `dafny audit` findings**.

## Verified Swift Modules (`Sources/PolicyCore/`)

- [`PolicyAST.swift`](Sources/PolicyCore/PolicyAST.swift): Recursive `indirect enum PolicyExpr`, algebraic constant-folder/optimizer (`simplify()`), Deny-Overrides evaluator (`evaluatePolicySet`), and dead-rule-eliminating compiler (`compilePolicySet`).
- [`CapabilityGraph.swift`](Sources/PolicyCore/CapabilityGraph.swift): Zanzibar-lite `RelationTuple` delegation graph with cycle-safe bounded transitive closure (`reachableRoles`), global revocation kill-switch (`revoking`), edge removal (`removingTuple`), and fail-closed `authorize`.

## Machine-Checked Proofs (`Proofs/PolicyCore/SecurityProofs.dfy`)

All **63 proof obligations** verify with 0 errors, 0 warnings, and 0 `dafny audit` findings:

1. **Compiler & Optimizer Soundness** (`SimplifyPreservesSemantics`, `CompiledPolicySetPreservesSemantics`, `AuthorizeCompiledEquivalent`): optimizing & eliminating `.never` rules preserves authorization verdicts for every request and graph.
2. **Deny-Overrides & Fail-Closed** (`DenyAlwaysOverridesAllow`, `PermitCharacterization`, `AuthorizeFailClosed`): any matching `.deny` forces `.forbid`; default is always `.forbid`.
3. **Global Revocation Completeness** (`NoRevokedRoleEverReached`, `RevokedPrincipalGetsNoRoles`, `RevokedPrincipalUnconditionallyForbidden`): revoked entities never appear in derived roles, and revoked principals are unconditionally forbidden.
4. **Least-Privilege Non-Interference** (`RevokingEntityShrinksRoles`, `RemovingTupleShrinksRoles`, `RevocationNonInterference`): revoking an entity or deleting a delegation tuple strictly shrinks reachable roles and can never escalate privilege under monotone allow policies.

## Pain Points Surfaced & Fixed in LemmaSwift

1. **Sequence/Array arguments to `Set.union`/`intersection`/`subtracting`** (`expressions.swift`): Swift's `Set` algebra accepts any `Sequence`, so `s.union([x])` is typed as `[T]`; now lowered directly to `s + {x}` (or `set.fromSeq` for non-literal arrays).
2. **`SeqFilter` completeness postcondition** (`dafny.swift`): upgraded `SeqFilter` in `__LemmaSwiftSupport.dfy` with the converse guarded membership ensures (`x in s && p(x) ==> x in SeqFilter(s, p)`), eliminating boilerplate lambda-extensionality lemmas when reasoning about `.filter`.

## Run Verification, Tests & Live SwiftUI Policy Lab

```bash
./verify.sh                # lemmaswift check + dafny audit + freshness + Swift build + PolicyCoreTests
./scripts/run-app.sh       # build, sign, and launch .build/PolicyLab.app
```
