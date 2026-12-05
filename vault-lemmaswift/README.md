# SealedVault (`vault-lemmaswift`)

A greenfield **Swift 6 + Dafny 4.11** verified binary envelope codec, UUID keyring, and RBAC policy engine — exercising the full breadth of **[LemmaSwift](https://github.com/midspiral/LemmaSwift)**'s verified Swift 6 subset under `integerModel = "swiftChecked"` and `textProfile = "asciiNoCR"` with **183 verified proof obligations**, **0 axioms**, **0 `dafny audit` findings**, native Swift 6 tests, and a runnable macOS SwiftUI studio (**`SealedVault.app`**).

## Advanced LemmaSwift Features Exercised

| Feature Area | Where Exercised in `VaultCore` |
| --- | --- |
| **`Foundation.Data` + sound slice `startIndex`** | `Data()`, `Data([...])`, `append`, `append(contentsOf:)`, `removeFirst`, `dropFirst`, `Data[range]`, `zip.map`, `for byte in data` with `\index` ([`ByteCodec.swift`](Sources/VaultCore/ByteCodec.swift)) |
| **Built-in zero-audit `Foundation.UUID`** | `Set<UUID>`, `Dictionary<UUID, KeyRecord>`, `KeyRecord.keyId`, `EnvelopeReceipt.vaultId` ([`VaultTypes.swift`](Sources/VaultCore/VaultTypes.swift), [`Keyring.swift`](Sources/VaultCore/Keyring.swift)) |
| **Checked fixed-width integers + overflow + bit-patterns** | `UInt8`, `UInt16`, `UInt32`, `UInt64`, `Int32`, `addingReportingOverflow`, `Int32(bitPattern:)`, `UInt32(bitPattern:)` |
| **Pure-arithmetic bitwise ops & custom operators** | `&`, `|`, `^`, `<<`, `>>`, custom `Comparable.<` + derived `<=`/`>`/`>=` + `min`/`max`, throwing binary `Data.^` |
| **Typed & untyped `throws` + `do`/`catch` + `try?`** | `throws(VaultError)`, untyped `throws` with typed→untyped widening (`openUntyped`), `do`/`catch` (`verifyIntegrity`), `try?` (`tryOpenPayload`) |
| **Verified `init` / `init?` & `mutating` with `\old`** | `VaultTimestamp.init?`, `KeyRecord.init` (default param), `Data.init?(hexString:)`, `VaultKeyring.init?`, `mutating readVarintUInt32() throws(VaultError)`, `mutating enroll throws(VaultError)`, `mutating revoke` |
| **Zero-axiom bounded RNG & `ClosedRange`** | `VaultKeyring.mintNonce()` via `UInt32.random(in: nonceRange)` |
| **`asciiNoCR` `String` & `Character`** | `toHexString()`, `Data(hexString:)` (`String.Index` slicing, `uppercased()`, `UInt8(_:radix: 16)`), lexicographic `<=` in `canonicalPairFingerprint` |
| **Control flow, collections & Swift 6 generics** | Tuple `switch (role, action)` with `fallthrough` + tail `break`, `Set` (`isDisjoint`, `isSubset`, `formUnion`, `subtracting`), `map`, `filter`, `compactMap`, `reduce`, local `func`, `static let`, constrained extension `where Tag: Equatable`, conditional `Sendable`, Swift `assert` |

## Standalone Flagship Theorems (`Proofs/VaultCore/VaultProofs.dfy`)

1. **`VaultTimestampStrictTotalOrder`** & **`EarliestLatestCommutativeAndBounded`** — strict total order on `(UInt64, UInt32)` timestamps and commutativity/bounds of `min`/`max`.
2. **`RolePrivilegeHierarchyMonotone`** — `revoked ⊂ viewer ⊂ editor ⊂ owner` across all `VaultAction` values.
3. **`CanonicalPairFingerprintCommutative`** — `canonicalPairFingerprint(a, b) == canonicalPairFingerprint(b, a)` for all ASCII strings up to 1,024 chars.
4. **`RevocationIsPermanentAcrossReEnroll`** & **`FilterActiveExactMembership`** — once a `Foundation.UUID` is revoked, re-enrollment always fails with `.keyRevoked` without mutating state.
5. **`DataXorSelfInverse`** — throwing `Data.^` is self-inverse (`(a ^ b) ^ b == a`) even across sliced `Data`.
6. **`PackReadUInt32BERoundTrip`** — `packUInt32BE` → `readUInt32BE` recovers the exact `UInt32` inside any sliced `Data` with arbitrary non-zero `startIndex`.
7. **`Adler32SingleByteTamperDetected`** — flipping any single payload byte strictly changes seeded RFC 1950 Adler-32 mod 65521 (100% single-byte tamper detection).
8. **`HexByteEncodeDecodeRoundTrip`** — every `UInt8` encodes to two uppercase hex digits recovered exactly by `ParseAsciiRadixSigned(..., 16)`.

## Quickstart

```bash
# Run formal verification, 0-finding dafny audit, freshness, Swift 6 tests, and SwiftUI build:
./verify.sh

# Build and launch SealedVault.app (macOS 14+):
./scripts/run-app.sh
```
