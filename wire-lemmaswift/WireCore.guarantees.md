# Guarantees: WireCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **2** verified contracts: 2 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `encodeUInt16BE` | Encodes an integer in 0...65535 into its 2-byte big-endian UInt16 representation; throws valueOutOfRange for any value outside 0...65535. | ✅ confirmed |
| `decodeUInt16BE` | Decodes a 2-byte big-endian UInt16 starting at a non-negative offset in bytes; throws truncated when fewer than 2 bytes remain. | ✅ confirmed |

## Confirmed Guarantees

**Encodes an integer in 0...65535 into its 2-byte big-endian UInt16 representation; throws valueOutOfRange for any value outside 0...65535.** — `encodeUInt16BE`
```swift
public func encodeUInt16BE(_ value: Int) throws(WireError) -> [UInt8]
  ensures 0 <= value && value <= 65535 ==> \result == .success([UInt8(value / 256), UInt8(value % 256)])
  ensures value < 0 || value > 65535 ==> \result == .failure(.valueOutOfRange(value))
```
- Back-translation: For any integer `value`, with no precondition: if `value` is between 0 and 65535 inclusive, the result is a success holding a two-element byte array, first `UInt8(value / 256)` and then `UInt8(value % 256)` (high byte first). If `value` is below 0 or above 65535, the result is the failure `valueOutOfRange`, carrying that same `value`. The two cases are complementary and cover every integer, so the result is completely determined for every input.

**Decodes a 2-byte big-endian UInt16 starting at a non-negative offset in bytes; throws truncated when fewer than 2 bytes remain.** — `decodeUInt16BE`
```swift
public func decodeUInt16BE(_ bytes: [UInt8], offset: Int) throws(WireError) -> Int
  requires offset >= 0
  ensures offset > bytes.count - 2 ==> \result == .failure(.truncated)
  ensures offset <= bytes.count - 2 ==> \result == .success(Int(bytes[offset]) * 256 + Int(bytes[offset + 1]))
```
- Back-translation: Given a byte array `bytes` and a non-negative `offset`: if `offset` is greater than `bytes.count - 2` (fewer than two bytes remain from `offset`, including when the array has fewer than two elements or `offset` is past the end), the result is the failure `truncated`. Otherwise the result is a success holding `bytes[offset] * 256 + bytes[offset + 1]`, with both bytes converted to Int (the byte at `offset` is the high byte). The two cases are complementary, so the result is completely determined whenever the precondition holds.

