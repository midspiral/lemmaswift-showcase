# Guarantees: VaultCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **35** verified contracts: 35 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `Data.packUInt32BE` | Packs a UInt32 into 4 zero-based big-endian bytes. | ✅ confirmed |
| `Data.readUInt32BE` | Reads a big-endian UInt32 starting at non-negative offset relative to startIndex, or throws truncated when fewer than 4 bytes remain. | ✅ confirmed |
| `Data.encodeVarintUInt32` | Framing contract for encodeVarintUInt32: returns a zero-based 1-to-5 byte buffer where every leading byte has its continuation bit set (>= 0x80) and the final byte has its continuation bit clear (< 0x80). | ✅ confirmed |
| `Data.readVarintUInt32` | Cursor-advance contract for readVarintUInt32: on success consumes 1 to 5 leading bytes from self (leaving self equal to the remaining suffix and advancing startIndex by the consumed count); on failure throws VaultError leaving self and startIndex unchanged. | ✅ confirmed |
| `Data.toHexString` | Length contract for toHexString: for up to 32768 bytes, returns a string of exact length self.count * 2. | ✅ confirmed |
| `Data.init?` | Shape contract for init?(hexString:): for a string of length <= 65536, returns nil on odd-length inputs, and whenever non-nil returns zero-based Data with count * 2 == hexString.count. | ✅ confirmed |
| `Data.^` | Returns byte-wise XOR of two equal-length Data buffers as zero-based Data, or throws when their lengths differ. | ✅ confirmed |
| `Data.deriveKeystream` | Length contract for deriveKeystream: for count in 0...65536, returns zero-based Data of exact length count. | ✅ confirmed |
| `SealedEnvelope.seal` | Header and capacity contract for seal: succeeds iff payload.count <= 65536, returning zero-based wire Data of length >= 14 + payload.count starting with magic bytes 0x56 0x4C 0x54 0x31 and suite.rawValue at byte 4; throws payloadTooLarge iff payload.count > 65536. | ✅ confirmed |
| `SealedEnvelope.open` | Bounds and header-rejection contract for open: wires shorter than 14 bytes always throw .truncated; on success wire has at least 14 bytes and the returned payload is zero-based with count <= 65536 (may throw VaultError for other failures). | ✅ confirmed |
| `SealedEnvelope.openUntyped` | Bounds contract for openUntyped: if opening succeeds, wire has at least 14 bytes and the returned payload is zero-based with count <= 65536 (may throw on failure). | ✅ confirmed |
| `SealedEnvelope.tryOpenPayload` | Bounds contract for tryOpenPayload: whenever a non-nil payload is returned, it is zero-based with count <= 65536 (may return nil on failure). | ✅ confirmed |
| `SealedEnvelope.verifyIntegrity` | Short-wire rejection contract for verifyIntegrity: always returns false when wire.count < 14. | ✅ confirmed |
| `VaultKeyring.isValid` | Returns true if and only if nonceRange is non-empty, activeIds and revokedIds are disjoint, and both are subsets of records.keys. | ✅ confirmed |
| `VaultKeyring.init?` | Creates a valid empty VaultKeyring with nonceRange minNonce...maxNonce when minNonce <= maxNonce, or returns nil when minNonce > maxNonce. | ✅ confirmed |
| `VaultKeyring.enroll` | Enrolls a new key into a valid keyring, preserving validity and revokedIds; on success stores the record with all provided fields and activates id (leaving existing record keys in place); rejects revoked IDs with keyRevoked, duplicate IDs with keyAlreadyExists, and deadline overflow with deadlineOverflow without modifying state. | ✅ confirmed |
| `VaultKeyring.revoke` | Permanently revokes exactly the known IDs in ids on a valid keyring, preserving validity, records, and all unrequested keys' active/revoked status while removing specified IDs from activeIds and adding known ones to revokedIds. | ✅ confirmed |
| `VaultKeyring.mintNonce` | Range-bound contract for mintNonce: returns a UInt32 nonce within nonceRange for a valid keyring (randomness is not proven formally). | ✅ confirmed |
| `VaultKeyring.totalActiveBudget` | Bounds contract for totalActiveBudget: on a valid keyring with at most 1024 ids, returns a non-negative integer bounded above by ids.count * 65536. | ✅ confirmed |
| `VaultKeyring.cappedBudgetSum` | Computes the exact saturating UInt16 sum of budgets capped at 65535, matching saturatingSum(budgets). | ✅ confirmed |
| `VaultKeyring.filterActive` | Filters candidates to exactly those elements present in activeIds (matching candidates.filter { activeIds.contains($0) }), with count <= candidates.count. | ✅ confirmed |
| `VaultKeyring.canonicalPairFingerprint` | Returns an order-independent colon-joined fingerprint of two strings (each length <= 1024), putting the lexicographically smaller string first. | ✅ confirmed |
| `CipherSuite.fixedHeaderBytes` | Returns the fixed envelope header size of 13 bytes. | ✅ confirmed |
| `CipherSuite.requiresStrictTag` | Returns true if and only if this cipher suite is .authenticated. | ✅ confirmed |
| `VaultTimestamp.isNormalized` | Returns true if and only if nanos is strictly less than 1,000,000,000. | ✅ confirmed |
| `VaultTimestamp.init?` | Constructs a normalized VaultTimestamp with the given seconds and nanos when nanos < 1,000,000,000, or returns nil otherwise. | ✅ confirmed |
| `VaultTimestamp.<` | Orders VaultTimestamps chronologically by seconds first, then by nanos. | ✅ confirmed |
| `VaultTimestamp.earliest` | Returns the earlier of two normalized VaultTimestamps. | ✅ confirmed |
| `VaultTimestamp.latest` | Returns the later of two normalized VaultTimestamps. | ✅ confirmed |
| `VaultTimestamp.deadlineSeconds` | Returns seconds + ttlSeconds when the sum fits in UInt64, or nil on UInt64 overflow. | ✅ confirmed |
| `KeyRecord.init` | Initializes a KeyRecord with normalized createdAt, expiresAtSeconds >= createdAt.seconds, and maxPayloadBytes in 0...65536, storing all provided fields. | ✅ confirmed |
| `KeyRecord.isUnexpired` | Returns true if and only if now.seconds is at most expiresAtSeconds. | ✅ confirmed |
| `EnvelopeReceipt.matchesTag` | Returns true if and only if this receipt's tag equals expected. | ✅ confirmed |
| `isActionAllowed` | Authorizes VaultAction by role: revoked roles are always denied, owners are always allowed, editors can read and seal only, and viewers can only read. | ✅ confirmed |
| `batchAuthorize` | Evaluates isActionAllowed for each role in roles against action, returning an array of matching length with element-wise authorization results. | ✅ confirmed |

## Confirmed Guarantees

**Packs a UInt32 into 4 zero-based big-endian bytes.** — `Data.packUInt32BE`
```swift
public static func packUInt32BE(_ value: UInt32) -> Data
  ensures \result.count == 4
  ensures \result.startIndex == 0
  ensures \result[0] == UInt8((value >> 24) & 0xFF)
  ensures \result[1] == UInt8((value >> 16) & 0xFF)
  ensures \result[2] == UInt8((value >> 8) & 0xFF)
  ensures \result[3] == UInt8(value & 0xFF)
```
- Back-translation: For any UInt32 value, the returned Data is exactly 4 bytes, starts at index 0, and holds the value's bytes in big-endian order.

**Reads a big-endian UInt32 starting at non-negative offset relative to startIndex, or throws truncated when fewer than 4 bytes remain.** — `Data.readUInt32BE`
```swift
public func readUInt32BE(at offset: Int) throws(VaultError) -> UInt32
  requires offset >= 0
  ensures offset + 4 > self.count ==> \result == .failure(.truncated)
  ensures offset + 4 <= self.count ==> \result == .success(UInt32(self[self.startIndex + offset]) * 16_777_216 + UInt32(self[self.startIndex + offset + 1]) * 65_536 + UInt32(self[self.startIndex + offset + 2]) * 256 + UInt32(self[self.startIndex + offset + 3]))
```
- Back-translation: For a non-negative offset, reading fails with .truncated if fewer than 4 bytes are available from that offset. Otherwise it succeeds with the big-endian value of the 4 bytes at positions offset to offset+3, counted from startIndex.

**Framing contract for encodeVarintUInt32: returns a zero-based 1-to-5 byte buffer where every leading byte has its continuation bit set (>= 0x80) and the final byte has its continuation bit clear (< 0x80).** — `Data.encodeVarintUInt32`
```swift
public static func encodeVarintUInt32(_ value: UInt32) -> Data
  ensures 1 <= \result.count && \result.count <= 5
  ensures \result.startIndex == 0
  ensures forall(i, (0 <= i && i < \result.count - 1) ==> \result[\result.startIndex + i] >= 0x80)
  ensures \result[\result.startIndex + \result.count - 1] < 0x80
```
- Back-translation: The encoding of any UInt32 is 1 to 5 bytes starting at index 0. Every byte except the last is at least 0x80, and the last byte is below 0x80. Flag: nothing says the bytes encode the input value, so the output need not depend on it.

**Cursor-advance contract for readVarintUInt32: on success consumes 1 to 5 leading bytes from self (leaving self equal to the remaining suffix and advancing startIndex by the consumed count); on failure throws VaultError leaving self and startIndex unchanged.** — `Data.readVarintUInt32`
```swift
public mutating func readVarintUInt32() throws(VaultError) -> UInt32
  ensures switch \result { case .success: self.count < \old(self).count && \old(self).count - self.count <= 5 && self.startIndex == \old(self).startIndex + (\old(self).count - self.count) && self == \old(self).dropFirst(\old(self).count - self.count); case .failure: self == \old(self) && self.startIndex == \old(self).startIndex }
```
- Back-translation: A successful read consumes between 1 and 5 bytes from the front: the new data is the old data with those bytes dropped, and startIndex advances by the same amount. A failed read leaves the data and its startIndex unchanged. Flag: nothing constrains the returned integer or says when success or failure happens, so always failing would satisfy the contract.

**Length contract for toHexString: for up to 32768 bytes, returns a string of exact length self.count * 2.** — `Data.toHexString`
```swift
public func toHexString() -> String
  requires self.count <= 32768
  ensures \result.count == self.count * 2
```
- Back-translation: For data of at most 32768 bytes, the returned string has twice as many characters as there are bytes. Flag: nothing says the characters are hexadecimal digits or relate to the byte values.

**Shape contract for init?(hexString:): for a string of length <= 65536, returns nil on odd-length inputs, and whenever non-nil returns zero-based Data with count * 2 == hexString.count.** — `Data.init?`
```swift
public init?(hexString: String)
  requires hexString.count <= 65536
  ensures switch \result { case .some(let d): hexString.count % 2 == 0 && d.startIndex == 0 && d.count * 2 == hexString.count; case .none: true }
```

**Returns byte-wise XOR of two equal-length Data buffers as zero-based Data, or throws when their lengths differ.** — `Data.^`
```swift
public static func ^ (lhs: Data, rhs: Data) throws -> Data
  ensures switch \result { case .success(let out): lhs.count == rhs.count && out.startIndex == 0 && out.count == lhs.count && forall(i, (0 <= i && i < lhs.count) ==> out[i] == (lhs[lhs.startIndex + i] ^ rhs[rhs.startIndex + i])); case .failure: lhs.count != rhs.count }
```
- Back-translation: XOR succeeds only when both inputs have equal length, producing data of that length, starting at index 0, whose i-th byte is the XOR of the i-th bytes of the inputs (each counted from its own startIndex). It fails only when the lengths differ.

**Length contract for deriveKeystream: for count in 0...65536, returns zero-based Data of exact length count.** — `Data.deriveKeystream`
```swift
public static func deriveKeystream(seed: UInt32, nonce: UInt32, count: Int) -> Data
  requires count >= 0 && count <= 65536
  ensures \result.startIndex == 0
  ensures \result.count == count
```
- Back-translation: For a count between 0 and 65536, the result starts at index 0 and has exactly count bytes. Flag: nothing constrains the byte contents or their dependence on seed or nonce, so all zeros would satisfy it.

**Header and capacity contract for seal: succeeds iff payload.count <= 65536, returning zero-based wire Data of length >= 14 + payload.count starting with magic bytes 0x56 0x4C 0x54 0x31 and suite.rawValue at byte 4; throws payloadTooLarge iff payload.count > 65536.** — `SealedEnvelope.seal`
```swift
public static func seal(
    payload: Data,
    suite: CipherSuite,
    seed: UInt32,
    nonce: UInt32
  ) throws(VaultError) -> Data
  ensures switch \result { case .success(let wire): payload.count <= 65536 && wire.startIndex == 0 && wire.count >= 14 + payload.count && wire[0] == 0x56 && wire[1] == 0x4C && wire[2] == 0x54 && wire[3] == 0x31 && wire[4] == suite.rawValue; case .failure(let err): payload.count > 65536 && err == .payloadTooLarge }
```
- Back-translation: Sealing succeeds only for payloads of at most 65536 bytes, giving output that starts at index 0, is at least 14 bytes longer than the payload, begins with 0x56 0x4C 0x54 0x31 (ASCII 'VLT1'), and has the suite's raw value as byte 4. It fails only for payloads over 65536 bytes, with .payloadTooLarge. Flag: nothing says how the payload, seed or nonce affect the rest of the output, and there is no upper bound on its length.

**Bounds and header-rejection contract for open: wires shorter than 14 bytes always throw .truncated; on success wire has at least 14 bytes and the returned payload is zero-based with count <= 65536 (may throw VaultError for other failures).** — `SealedEnvelope.open`
```swift
public static func open(_ wire: Data, seed: UInt32) throws(VaultError) -> OpenedEnvelope
  ensures switch \result { case .success(let opened): wire.count >= 14 && opened.payload.startIndex == 0 && opened.payload.count <= 65536; case .failure(let err): wire.count < 14 ==> err == .truncated }
```
- Back-translation: If opening succeeds, the input was at least 14 bytes and the opened payload starts at index 0 and is at most 65536 bytes. If it fails on an input shorter than 14 bytes, the error is .truncated. Flag: no condition ever requires success, there is no round-trip with seal, no integrity or seed check is stated, and errors for inputs of 14 bytes or more are unconstrained.

**Bounds contract for openUntyped: if opening succeeds, wire has at least 14 bytes and the returned payload is zero-based with count <= 65536 (may throw on failure).** — `SealedEnvelope.openUntyped`
```swift
public static func openUntyped(_ wire: Data, seed: UInt32) throws -> OpenedEnvelope
  ensures switch \result { case .success(let opened): wire.count >= 14 && opened.payload.startIndex == 0 && opened.payload.count <= 65536; case .failure: true }
```
- Back-translation: If opening succeeds, the input was at least 14 bytes and the payload starts at index 0 and is at most 65536 bytes. Failure is unconstrained. Flag: always failing would satisfy the contract, and nothing links this function's behavior to open.

**Bounds contract for tryOpenPayload: whenever a non-nil payload is returned, it is zero-based with count <= 65536 (may return nil on failure).** — `SealedEnvelope.tryOpenPayload`
```swift
public static func tryOpenPayload(_ wire: Data, seed: UInt32) -> Data?
  ensures switch \result { case .some(let p): p.startIndex == 0 && p.count <= 65536; case .none: true }
```
- Back-translation: If a payload is returned, it starts at index 0 and is at most 65536 bytes. Returning nil is always allowed. Flag: always returning nil would satisfy it, and unlike open, success does not even imply that the input was at least 14 bytes.

**Short-wire rejection contract for verifyIntegrity: always returns false when wire.count < 14.** — `SealedEnvelope.verifyIntegrity`
```swift
public static func verifyIntegrity(_ wire: Data, seed: UInt32) -> Bool
  ensures wire.count < 14 ==> !\result
```
- Back-translation: Integrity verification returns false for any input shorter than 14 bytes. Flag: nothing is said about inputs of 14 bytes or more, so always returning false would satisfy it, and tampering detection is not specified.

**Returns true if and only if nonceRange is non-empty, activeIds and revokedIds are disjoint, and both are subsets of records.keys.** — `VaultKeyring.isValid`
```swift
public var isValid: Bool
  ensures \result == (nonceRange.lowerBound <= nonceRange.upperBound && activeIds.isDisjoint(with: revokedIds) && activeIds.isSubset(of: Set<UUID>(records.keys)) && revokedIds.isSubset(of: Set<UUID>(records.keys)))
```
- Back-translation: isValid is true exactly when the nonce range's lower bound is at most its upper bound, no ID is both active and revoked, every active ID has a record, and every revoked ID has a record. Flag: this is a definition, and the first condition is always true for a Swift ClosedRange.

**Creates a valid empty VaultKeyring with nonceRange minNonce...maxNonce when minNonce <= maxNonce, or returns nil when minNonce > maxNonce.** — `VaultKeyring.init?`
```swift
public init?(minNonce: UInt32, maxNonce: UInt32)
  ensures switch \result { case .some(let kr): kr.isValid && kr.records.isEmpty && kr.activeIds.isEmpty && kr.revokedIds.isEmpty && kr.nonceRange.lowerBound == minNonce && kr.nonceRange.upperBound == maxNonce; case .none: minNonce > maxNonce }
```
- Back-translation: A successfully created keyring is valid, has no records, active IDs or revoked IDs, and has nonce bounds minNonce and maxNonce. Nil is returned only if minNonce > maxNonce.

**Enrolls a new key into a valid keyring, preserving validity and revokedIds; on success stores the record with all provided fields and activates id (leaving existing record keys in place); rejects revoked IDs with keyRevoked, duplicate IDs with keyAlreadyExists, and deadline overflow with deadlineOverflow without modifying state.** — `VaultKeyring.enroll`
```swift
public mutating func enroll(
    id: UUID,
    seed: UInt32,
    role: EnvelopeRole,
    label: String,
    createdAt: VaultTimestamp,
    ttlSeconds: UInt64,
    maxPayloadBytes: Int
  ) throws(VaultError)
  requires isValid
  requires records.count < 1_000_000 && activeIds.count < 1_000_000
  requires createdAt.isNormalized
  requires maxPayloadBytes >= 0 && maxPayloadBytes <= 65536
  ensures isValid
  ensures revokedIds == \old(self).revokedIds
  ensures switch \result { case .success: !\old(self).revokedIds.contains(id) && !\old(self).activeIds.contains(id) && \old(self).records[id] == nil && createdAt.deadlineSeconds(after: ttlSeconds) != nil; case .failure(let err): (\old(self).revokedIds.contains(id) && err == .keyRevoked) || (!\old(self).revokedIds.contains(id) && (\old(self).activeIds.contains(id) || \old(self).records[id] != nil) && err == .keyAlreadyExists) || (!\old(self).revokedIds.contains(id) && !\old(self).activeIds.contains(id) && \old(self).records[id] == nil && createdAt.deadlineSeconds(after: ttlSeconds) == nil && err == .deadlineOverflow) }
  ensures switch \result { case .success: activeIds == \old(self).activeIds.union([id]) && !revokedIds.contains(id) && records[id] != nil && records[id]!.keyId == id && records[id]!.seed == seed && records[id]!.role == role && records[id]!.label == label && records[id]!.createdAt == createdAt && records[id]!.expiresAtSeconds == createdAt.deadlineSeconds(after: ttlSeconds)! && records[id]!.maxPayloadBytes == maxPayloadBytes && Set<UUID>(records.keys) == Set<UUID>(\old(self).records.keys).union([id]); case .failure: self == \old(self) }
```
- Back-translation: Starting from a valid keyring within size limits, enroll keeps it valid and leaves the revoked set unchanged. It succeeds only if the ID was not revoked, not active and had no record, and the deadline does not overflow. Success adds the ID to the active set and creates a record with the given fields and computed expiry. Failure changes nothing and reports .keyRevoked, then .keyAlreadyExists, then .deadlineOverflow in that priority. Flag: on success, nothing says other IDs' records keep their contents (only the key set is constrained) or that nonceRange is unchanged.

**Permanently revokes exactly the known IDs in ids on a valid keyring, preserving validity, records, and all unrequested keys' active/revoked status while removing specified IDs from activeIds and adding known ones to revokedIds.** — `VaultKeyring.revoke`
```swift
public mutating func revoke(ids: [UUID])
  requires isValid
  requires records.count < 1_000_000 && revokedIds.count < 1_000_000 && ids.count < 1_000_000
  ensures isValid
  ensures records == \old(self).records
  ensures revokedIds == \old(self).revokedIds.union(Set<UUID>(ids).intersection(Set<UUID>(records.keys)))
  ensures activeIds == \old(self).activeIds.subtracting(Set<UUID>(ids))
  ensures \old(self).revokedIds.isSubset(of: revokedIds)
  ensures activeIds.isDisjoint(with: revokedIds)
  ensures forall(i, (0 <= i && i < ids.count) ==> !activeIds.contains(ids[i]))
  ensures forall(i, (0 <= i && i < ids.count) ==> (records[ids[i]] != nil ==> revokedIds.contains(ids[i])))
```
- Back-translation: Revoking a list of IDs in a valid keyring keeps it valid and leaves records unchanged. Listed IDs that have records are added to the revoked set, all listed IDs are removed from the active set, and previously revoked IDs stay revoked. IDs without records are not added to the revoked set. The remaining clauses restate consequences of these. nonceRange is not mentioned.

**Range-bound contract for mintNonce: returns a UInt32 nonce within nonceRange for a valid keyring (randomness is not proven formally).** — `VaultKeyring.mintNonce`
```swift
public func mintNonce() -> UInt32
  requires isValid
  ensures nonceRange.contains(\result)
```
- Back-translation: On a valid keyring, the returned nonce lies within the keyring's nonce range. Flag: no uniqueness, freshness or randomness is claimed, so always returning the lower bound would satisfy it.

**Bounds contract for totalActiveBudget: on a valid keyring with at most 1024 ids, returns a non-negative integer bounded above by ids.count * 65536.** — `VaultKeyring.totalActiveBudget`
```swift
public func totalActiveBudget(ids: [UUID], now: VaultTimestamp) -> Int
  requires isValid
  requires ids.count <= 1024
  ensures \result >= 0
  ensures \result <= ids.count * 65536
```
- Back-translation: For a valid keyring and at most 1024 IDs, the total is between 0 and 65536 times the number of IDs listed. Flag: nothing says it sums the budgets of active or unexpired keys; 'active', 'now' and the records do not appear in the guarantee, and returning 0 would satisfy it.

**Computes the exact saturating UInt16 sum of budgets capped at 65535, matching saturatingSum(budgets).** — `VaultKeyring.cappedBudgetSum`
```swift
public static func cappedBudgetSum(_ budgets: [UInt16]) -> UInt16
  ensures \result == VaultKeyring.saturatingSum(budgets)
```
- Back-translation: The result equals VaultKeyring.saturatingSum applied to the same budgets. The actual saturation or cap behavior depends on saturatingSum, whose contract is not shown.

**Filters candidates to exactly those elements present in activeIds (matching candidates.filter { activeIds.contains($0) }), with count <= candidates.count.** — `VaultKeyring.filterActive`
```swift
public func filterActive(candidates: [UUID]) -> [UUID]
  requires isValid
  ensures \result == candidates.filter { activeIds.contains($0) }
  ensures \result.count <= candidates.count
```
- Back-translation: On a valid keyring, the result is exactly the candidates that are in the active set, keeping their order and duplicates, so it is no longer than the input. The length bound follows from the first clause.

**Returns an order-independent colon-joined fingerprint of two strings (each length <= 1024), putting the lexicographically smaller string first.** — `VaultKeyring.canonicalPairFingerprint`
```swift
public static func canonicalPairFingerprint(_ a: String, _ b: String) -> String
  requires a.count <= 1024 && b.count <= 1024
  ensures \result.count == a.count + b.count + 1
  ensures a <= b ==> \result == a + ":" + b
  ensures b < a ==> \result == b + ":" + a
```
- Back-translation: For two strings of at most 1024 characters each, the result joins them with ':' with the smaller (or, if a <= b, a) first, and its length is the sum of their lengths plus 1. Flag: under real Swift grapheme counting, the length clause can fail, for example when the second string starts with a combining mark that merges with ':'.

**Returns the fixed envelope header size of 13 bytes.** — `CipherSuite.fixedHeaderBytes`
```swift
public var fixedHeaderBytes: Int
  ensures \result == 13
```
- Back-translation: Every cipher suite reports 13 fixed header bytes. This only pins a constant; nothing here ties it to the format produced by seal.

**Returns true if and only if this cipher suite is .authenticated.** — `CipherSuite.requiresStrictTag`
```swift
public var requiresStrictTag: Bool
  ensures \result == (self == .authenticated)
```
- Back-translation: A suite requires a strict tag exactly when it is the .authenticated suite. This is a definitional property and does not say that any operation enforces it.

**Returns true if and only if nanos is strictly less than 1,000,000,000.** — `VaultTimestamp.isNormalized`
```swift
public var isNormalized: Bool
  ensures \result == (nanos < 1_000_000_000)
```
- Back-translation: A timestamp is normalized exactly when its nanos field is below 1,000,000,000. This is a definition.

**Constructs a normalized VaultTimestamp with the given seconds and nanos when nanos < 1,000,000,000, or returns nil otherwise.** — `VaultTimestamp.init?`
```swift
public init?(seconds: UInt64, nanos: UInt32)
  ensures switch \result { case .some(let ts): ts.seconds == seconds && ts.nanos == nanos && ts.isNormalized; case .none: nanos >= 1_000_000_000 }
```
- Back-translation: Construction returns a normalized timestamp holding the given seconds and nanos, and returns nil only if nanos is 1,000,000,000 or more. So it succeeds exactly when nanos is below that bound.

**Orders VaultTimestamps chronologically by seconds first, then by nanos.** — `VaultTimestamp.<`
```swift
public static func < (lhs: VaultTimestamp, rhs: VaultTimestamp) -> Bool
  ensures \result == (lhs.seconds < rhs.seconds || (lhs.seconds == rhs.seconds && lhs.nanos < rhs.nanos))
```
- Back-translation: lhs is less than rhs exactly when its seconds are smaller, or the seconds are equal and its nanos are smaller (lexicographic order). This defines the operator.

**Returns the earlier of two normalized VaultTimestamps.** — `VaultTimestamp.earliest`
```swift
public static func earliest(_ lhs: VaultTimestamp, _ rhs: VaultTimestamp) -> VaultTimestamp
  requires lhs.isNormalized && rhs.isNormalized
  ensures \result == (lhs <= rhs ? lhs : rhs)
  ensures \result <= lhs && \result <= rhs
```
- Back-translation: For two normalized timestamps, the result is lhs if lhs <= rhs and otherwise rhs, and it is less than or equal to both. The second clause follows from the first given a total order.

**Returns the later of two normalized VaultTimestamps.** — `VaultTimestamp.latest`
```swift
public static func latest(_ lhs: VaultTimestamp, _ rhs: VaultTimestamp) -> VaultTimestamp
  requires lhs.isNormalized && rhs.isNormalized
  ensures \result == (lhs >= rhs ? lhs : rhs)
  ensures lhs <= \result && rhs <= \result
```
- Back-translation: For two normalized timestamps, the result is lhs if lhs >= rhs and otherwise rhs, and both inputs are less than or equal to it. The second clause follows from the first given a total order.

**Returns seconds + ttlSeconds when the sum fits in UInt64, or nil on UInt64 overflow.** — `VaultTimestamp.deadlineSeconds`
```swift
public func deadlineSeconds(after ttlSeconds: UInt64) -> UInt64?
  ensures switch \result { case .some(let d): d == seconds + ttlSeconds; case .none: seconds + ttlSeconds > 18_446_744_073_709_551_615 }
```
- Back-translation: If a deadline is returned, it is exactly seconds plus ttlSeconds. Nil is returned only if that sum exceeds the maximum UInt64. The nanos field is not considered.

**Initializes a KeyRecord with normalized createdAt, expiresAtSeconds >= createdAt.seconds, and maxPayloadBytes in 0...65536, storing all provided fields.** — `KeyRecord.init`
```swift
public init(
    keyId: UUID,
    seed: UInt32,
    role: EnvelopeRole,
    label: String,
    createdAt: VaultTimestamp,
    expiresAtSeconds: UInt64,
    maxPayloadBytes: Int = 4096
  )
  requires createdAt.isNormalized
  requires expiresAtSeconds >= createdAt.seconds
  requires maxPayloadBytes >= 0 && maxPayloadBytes <= 65536
  ensures \result.keyId == keyId
  ensures \result.seed == seed
  ensures \result.role == role
  ensures \result.label == label
  ensures \result.createdAt == createdAt
  ensures \result.expiresAtSeconds == expiresAtSeconds
  ensures \result.maxPayloadBytes == maxPayloadBytes
```
- Back-translation: Given a normalized creation time, an expiry not before the creation seconds, and a payload limit from 0 to 65536, every field of the new record equals the corresponding argument. The preconditions are not restated as record invariants.

**Returns true if and only if now.seconds is at most expiresAtSeconds.** — `KeyRecord.isUnexpired`
```swift
public func isUnexpired(at now: VaultTimestamp) -> Bool
  ensures \result == (now.seconds <= expiresAtSeconds)
```
- Back-translation: A record is unexpired exactly when the current time's seconds are at most expiresAtSeconds. The expiry second itself counts as unexpired, nanos are ignored, and revocation is not considered.

**Returns true if and only if this receipt's tag equals expected.** — `EnvelopeReceipt.matchesTag`
```swift
public func matchesTag(_ expected: Tag) -> Bool
  ensures \result == (self.tag == expected)
```
- Back-translation: The result is true exactly when the receipt's tag equals the expected tag. This is definitional and claims nothing about constant-time comparison or authenticity.

**Authorizes VaultAction by role: revoked roles are always denied, owners are always allowed, editors can read and seal only, and viewers can only read.** — `isActionAllowed`
```swift
public func isActionAllowed(role: EnvelopeRole, action: VaultAction) -> Bool
  ensures role == .revoked ==> !\result
  ensures role == .owner ==> \result
  ensures role == .editor ==> (\result == (action == .read || action == .seal))
  ensures role == .viewer ==> (\result == (action == .read))
```
- Back-translation: The revoked role is allowed nothing, the owner role everything, the editor role exactly read and seal, and the viewer role exactly read.

**Evaluates isActionAllowed for each role in roles against action, returning an array of matching length with element-wise authorization results.** — `batchAuthorize`
```swift
public func batchAuthorize(roles: [EnvelopeRole], action: VaultAction) -> [Bool]
  ensures \result.count == roles.count
  ensures forall(i, (0 <= i && i < roles.count) ==> \result[i] == isActionAllowed(role: roles[i], action: action))
```
- Back-translation: The result has one Boolean per input role, in order, each equal to isActionAllowed for that role and the given action.

