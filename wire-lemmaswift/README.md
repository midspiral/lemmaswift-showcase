# `wire-lemmaswift` — Formally Verified Binary Wire Format (`swiftChecked` + Typed `throws` + `UInt8`)

A formally verified recursive TLV/packet binary wire codec written in Swift 6 using **typed `throws(WireError)`** and **`UInt8`** under LemmaSwift's **`swiftChecked`** 64-bit overflow-checked model, with **0 axioms** and **0 `dafny audit` findings**.

## Packet Framing

| Bytes | Field | Format |
| --- | --- | --- |
| `0..1` | Magic | `0x4C 0x53` (`"LS"`) |
| `2` | Version | `0x01` |
| `3..4` | Payload length | Big-endian `UInt16` (`<= 4096`) |
| `5` | Checksum | Additive mod-256 checksum over payload |
| `6..` | Payload | Self-delimiting recursive `WireFrame` (`0x01` bool, `0x02` uint16, `0x03` len+bytes, `0x04` pair) |

## Proven Theorems ([`RoundTripProofs.dfy`](Proofs/WireCore/RoundTripProofs.dfy))

1. **`UInt16BERoundTrip`** — Big-endian `UInt16` encode/decode exact inverse over `[0, 65535]`.
2. **`EncodeDecodePrefixRoundTrip`** — Inductive self-delimiting prefix-free framing theorem: for any `prefix` and `suffix`, `decodeFrameAt(prefix + encodeFrame(f) + suffix, |prefix|, fuel) == Ok((f, |prefix| + |encodeFrame(f)|))`.
3. **`EncodeDecodeFrameExactRoundTrip`** — `decodeFrame(encodeFrame(f, fuel), fuel) == Ok(f)`.
4. **`PacketRoundTrip`** — `decodePacket(encodePacket(f, fuel), fuel) == Ok(WirePacket(version: 0x01, frame: f))`.
5. **`TruncatedPacketRejected`** — Every strict prefix `pkt[..<k]` (`0 <= k < pkt.count`) is rejected with `Err(...)`.
6. **`TrailingBytesRejected`** — Any trailing bytes after a valid packet are rejected with `Err(trailingBytes(n))`.
7. **`SingleByteCorruptionRejected`** — Mutating **any single byte** at any index `0 <= pos < pkt.count` (magic, version, length, checksum, or any payload byte) is guaranteed to be rejected with `Err(...)`.
8. **64-bit & `UInt8` Safety (`swiftChecked`)** — Every array index, slice, arithmetic op, and `UInt8(_:)` conversion is proven free of runtime traps and overflows.

## Run

```bash
./verify.sh
./scripts/run-app.sh
```
