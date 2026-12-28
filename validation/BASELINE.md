# LemmaSwift Pre-Redux Validation Baseline (`baseline-pre-redux`)

> **Recorded:** 2026-12-27
> **Verifier:** `LemmaSwift` `main` @ [`db23d27`](https://github.com/midspiral/LemmaSwift) (tagged locally as `baseline-pre-redux`)
> **Toolchain:** Apple Swift `6.4.4` (`arm64-apple-macosx26.0`, Xcode 27.3), Dafny `4.11.0`
> **Repro commands:** `./verify-all.sh` (17 showcase apps) and `./validation/run-validation.sh --mode check` (brownfield repos in gitignored `validation/repos/`)

This file freezes the verified pre-redux baseline across all **32 case studies** (17 greenfield showcase apps + 15 brownfield OSS repos) before starting the `lemmaswift-redux` reduction branch in `LemmaSwift/`.

### Bookkeeping & Branch Policy
- **Baseline branches** (`main` for `lemmaswift-showcase` and the 5 `main`-only brownfield repos; `lemmaswift` for the 10 `lemmaswift`-branch brownfield repos): strictly mechanical refreshes against `LemmaSwift` `baseline-pre-redux` (`db23d27`).
- **`lemmaswift-redux` branches** (created lazily per repo only when `LemmaSwift`'s `lemmaswift-redux` branch requires an adaptation): branched directly from the pinned baseline SHA below so `git diff <baseline>..lemmaswift-redux` isolates the exact impact of reducing `LemmaSwift`.

---

## 1. Greenfield Showcase Baseline (17 / 17 PASS · 8,296 Verified · 0 Audit Findings)

Every project below passed its full `./verify.sh` gate (`lemmaswift check`, `dafny audit` = 0 findings, `lemmaswift freshness`, native Swift 6 test suite, and macOS/iOS SwiftUI app build/link):

| # | Project | Integer Model | Text Profile | Verified Obligations | `dafny audit` | Status |
| --- | --- | --- | --- | ---: | ---: | --- |
| 1 | `quota-lemmaswift` | `mathematical` | `asciiNoCR` | 90 | 0 | PASS |
| 2 | `sayings-lemmaswift` | `mathematical` | `opaque` | 160 | 0 | PASS |
| 3 | `crdt-lemmaswift` | `mathematical` | `opaque` | 107 | 0 | PASS |
| 4 | `rope-lemmaswift` | `mathematical` | `opaque` | 518 | 0 | PASS |
| 5 | `policy-lemmaswift` | `mathematical` | `opaque` | 63 | 0 | PASS |
| 6 | `raft-lemmaswift` | `mathematical` | `opaque` | 81 | 0 | PASS |
| 7 | `ledger-lemmaswift` | `swiftChecked` | `opaque` | 106 | 0 | PASS |
| 8 | `compiler-lemmaswift` | `mathematical` | `opaque` | 208 | 0 | PASS |
| 9 | `wire-lemmaswift` | `swiftChecked` | `opaque` | 403 | 0 | PASS |
| 10 | `sat-lemmaswift` | `mathematical` | `opaque` | 179 | 0 | PASS |
| 11 | `regex-lemmaswift` | `mathematical` | `opaque` | 222 | 0 | PASS |
| 12 | `rbtree-lemmaswift` | `mathematical` | `opaque` | 3,491 | 0 | PASS |
| 13 | `vault-lemmaswift` | `swiftChecked` | `asciiNoCR` | 173 | 0 | PASS |
| 14 | `sheet-lemmaswift` | `swiftChecked` | `asciiNoCR` | 186 | 0 | PASS |
| 15 | `decido-lemmaswift` | `swiftChecked` | `opaque` | 124 | 0 | PASS |
| 16 | `talktimer-lemmaswift` | `swiftChecked` | `opaque`, `asciiNoCR` | 548 | 0 | PASS |
| 17 | `kitchenscale-lemmaswift` | `swiftChecked` | `opaque` | 1,637 | 0 | PASS |
| **Total** | **17 apps (18 modules)** | — | — | **8,296** | **0** | **17 / 17 PASS** |

---

## 2. Brownfield OSS Validation Set (13 / 15 Full PASS · 1 Partial 10/11 · 1 Artifact-Only)

All 15 brownfield repos live in gitignored `validation/repos/` (7 symlinked to sibling checkouts + 8 cloned). Every full-pass repo verified cleanly under `lemmaswift check` (which includes `ProofAdditions` + line-by-line `dafny audit` reconciliation against Swift-emitted `{:axiom}` declarations):

| # | Repo | Upstream | Baseline Branch | Pinned Baseline SHA | Modules | Verified | `dafny audit` (Zero-Audit Mods) | Status & Baseline Notes |
| --- | --- | --- | --- | --- | ---: | ---: | ---: | --- |
| 1 | `Signal-iOS` | `signalapp/Signal-iOS` | `lemmaswift` | `620391a6e3` | 23 | 1,053 | 40 (9/23) | **PASS** — ported 1-line `v` → `checksum` proof anchor in `PaymentDetailsValidity.dfy` |
| 2 | `duckduckgo-apple-browsers` | `duckduckgo/apple-browsers` | `lemmaswift` | `fef6e67f16` | 15 | 595 | 8 (10/15) | **PASS** — added 1 comments-only `SI-25` `Data.insert` `startIndex + count < Int.max` precondition in `RSAKeyUtilities.swift` (comments-only gate: 24 files OK) |
| 3 | `swift-http-types` | `apple/swift-http-types` | `lemmaswift` | `2f9e026` | 5 | 542 | 2 (3/5) | **PASS** — mechanical proof/manifest refresh only |
| 4 | `bitwarden-ios` | `bitwarden/ios` | `lemmaswift` | `d760bd9b1` | 12 | 395 | 2 (10/12) | **PASS** — mechanical proof/manifest refresh only |
| 5 | `firebase-ios-sdk` | `firebase/firebase-ios-sdk` | `main` | `90e94cc` | 7 | 303 | 0 (7/7) | **PASS** — updated `iPhoneSimulator26.5.sdk` → `iPhoneSimulator.sdk` |
| 6 | `swift-asn1` | `apple/swift-asn1` | `lemmaswift` | `ca9969f` | 2 | 294 | 0 (2/2) | **PASS** — mechanical proof/manifest refresh only |
| 7 | `swift-certificates` | `apple/swift-certificates` | `lemmaswift` | `44abb3b` | 6 | 233 | 38 (2/6) | **PASS** — manifest refresh only |
| 8 | `stripe-ios` | `stripe/stripe-ios` | `main` | `1de73e9` | 7 | 221 | 0 (7/7) | **PASS** — updated `iPhoneSimulator26.5.sdk` → `iPhoneSimulator.sdk` |
| 9 | `apple-container` | `apple/container` | `lemmaswift` | `ca49f38` | 6 | 205 | 2 (4/6) | **PASS** — mechanical proof/manifest refresh only |
| 10 | `ultralytics-yolo-ios-app` | `ultralytics/yolo-ios-app` | `main` | `ec7b560` | 3 | 199 | 0 (3/3) | **PASS** — updated `iPhoneSimulator26.5.sdk` → `iPhoneSimulator.sdk` |
| 11 | `purchases-ios` | `RevenueCat/purchases-ios` | `main` | `8575056` | 6 | 178 | 0 (6/6) | **PASS** — updated `iPhoneSimulator26.5.sdk` → `iPhoneSimulator.sdk` |
| 12 | `apple-swift-homomorphic-encryption` | `apple/swift-homomorphic-encryption` | `lemmaswift` | `d17a728` | 4 | 141 | 0 (4/4) | **PASS** — mechanical proof/manifest refresh only |
| 13 | `swiftlang-sourcekit-lsp` | `swiftlang/sourcekit-lsp` | `lemmaswift` | `adffa8de` | 3 | 125 | 0 (3/3) | **PASS** — manifest refresh only |
| 14 | `KeePassium` | `keepassium/KeePassium` | `lemmaswift` | `25f003a8` | 11 (10 live) | 348 | 3 (9/11) | **PARTIAL (10/11 PASS)** — 10 modules pass on `main`; `KPPasskeyBase64URL` depends on deferred `wip/keepassium-broad-models` branch (kept off `main` to preserve zero-hidden-axioms) |
| 15 | `FluidAudio` | `FluidInference/FluidAudio` | `main` | `a93032f` | 5 | *(158 recorded)* | *(0 recorded)* | **ARTIFACT-ONLY** — evidence bundle missing 2 unannotated upstream dependency files (`Shared/AppLogger.swift`, `Shared/ASRConstants.swift`) and targeting an unmerged `6ccbecc` local patch (`for ... where` / literal `String` `switch`) |
| **Live Total** | **14 live repos** | — | — | — | **109 live mods** | **4,832** | **79/110 mods at 0** | **13 full PASS + 1 partial (10/11)** |

**Combined Live Verified Baseline on `db23d27`:** **13,128 verified Dafny obligations** across **31 live codebases** (`127` modules, `0` errors).

---

## 3. Feature Footprint Across All 32 Projects (Input for `lemmaswift-redux`)

Generated by [`validation/footprint.py`](footprint.py) across selected verified Swift sources and `lemmaswift.toml` configs in all 32 projects:

| Feature / Mechanism | Showcase (17) | Brownfield (15) | Total (32) | Signal for `lemmaswift-redux` |
| --- | ---: | ---: | ---: | --- |
| `//@ assume` | **0** | **0** | **0** | Unused across the entire 32-project corpus |
| `//@ assume_final` | **0** | **1** | **1** | Only `Signal-iOS` (`SignalCallStatus`) |
| `//@ extern` (callables/consts) | 0 | 5 | 5 | Brownfield-only boundary |
| `//@ extern opaque(...)` | 0 | 4 | 4 | Brownfield-only boundary |
| `stubModules` | 0 | 8 | 8 | Brownfield Xcode target isolation |
| `class` (stateless methods) | 0 | 6 | 6 | Brownfield-only |
| `ArraySlice` | 0 | 4 | 4 | Brownfield-only (currently fail-closed) |
| `Foundation.Data` | 1 | 10 | 11 | Heavy brownfield driver (`SI-02`, `SI-25`, `SI-28`) |
| `String.Index` / `Substring` / radix | 2 | 7 | 9 | `asciiNoCR`-only (`SI-09`) |
| `Character` | 3 | 6 | 9 | `asciiNoCR`-only |
| `UInt8` / Fixed-width ints | 3 | 12 | 15 | Core systems/binary verification |
| Bitwise / shifts / `bigEndian` | 9 | 12 | 21 | Broadly load-bearing |
| `Range` / `ClosedRange` | 10 | 14 | 24 | Broadly load-bearing |
| `Dictionary` / `Set` | 10 / 7 | 12 / 5 | 22 / 12 | Broadly load-bearing |
| `typed throws(E)` / `untyped throws` | 6 / 1 | 4 / 11 | 10 / 12 | Both heavily used across greenfield + brownfield |
| `mutating` / `\old(...)` | 6 / 5 | 9 / 7 | 15 / 12 | Core value-semantics mutation |
| `//@ pure` / `proofFiles` | 17 / 17 | 14 / 6 | 31 / 23 | Universal foundation |
| `//@ decreases` | 14 | 6 | 20 | Heavily driven by `while true` lowering (`KS-06`) |
| `swiftChecked` / `mathematical` | 7 / 10 | **15 / 0** | 22 / 10 | 100% of brownfield + all newer showcase apps use `swiftChecked` |
| `opaque` / `asciiNoCR` text | 14 / 4 | 12 / 10 | 26 / 14 | Both text profiles actively exercised |
