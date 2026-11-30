import Foundation
import WireCore

func runTests() {
  var passed = 0
  var failed = 0

  func expect(_ condition: Bool, _ label: String) {
    if condition {
      passed += 1
    } else {
      failed += 1
      fputs("FAIL: \(label)\n", stderr)
    }
  }
  // 1. UInt16BE edge cases
  for v in [0, 1, 255, 256, 1024, 4096, 32767, 65535] {
    do {
      let encoded = try encodeUInt16BE(v)
      expect(encoded.count == 2, "encodeUInt16BE(\(v)) length == 2")
      let decoded = try decodeUInt16BE(encoded, offset: 0)
      expect(decoded == v, "decodeUInt16BE(encodeUInt16BE(\(v))) == \(v)")
    } catch {
      expect(false, "UInt16BE(\(v)) threw \(error)")
    }
  }
  do {
    _ = try encodeUInt16BE(-1)
    expect(false, "encodeUInt16BE(-1) should throw")
  } catch WireError.valueOutOfRange(-1) {
    passed += 1
  } catch {
    expect(false, "wrong error for -1: \(error)")
  }
  do {
    _ = try encodeUInt16BE(65536)
    expect(false, "encodeUInt16BE(65536) should throw")
  } catch WireError.valueOutOfRange(65536) {
    passed += 1
  } catch {
    expect(false, "wrong error for 65536: \(error)")
  }

  // 2. Round-trip across diverse nested frames
  let samples: [WireFrame] = [
    .flag(false),
    .flag(true),
    .uint16(0),
    .uint16(65535),
    .bytes([]),
    .bytes([0xDE, 0xAD, 0xBE, 0xEF]),
    .pair(.flag(true), .uint16(4242)),
    .pair(
      .pair(.bytes([1, 2, 3]), .flag(false)),
      .pair(.uint16(512), .bytes([0x4C, 0x53, 0x00, 0xFF]))
    ),
  ]

  for (idx, frame) in samples.enumerated() {
    do {
      let pkt = try encodePacket(frame, fuel: 16)
      let decoded = try decodePacket(pkt, fuel: 16)
      expect(decoded == WirePacket(version: 0x01, frame: frame), "packet roundtrip sample \(idx)")

      // Every strict prefix must be rejected!
      for k in 0..<pkt.count {
        let prefix = Array(pkt[0..<k])
        do {
          _ = try decodePacket(prefix, fuel: 16)
          expect(false, "truncated prefix \(k)/\(pkt.count) of sample \(idx) unexpectedly succeeded")
        } catch {
          passed += 1
        }
      }

      // Appending trailing byte must be rejected!
      do {
        _ = try decodePacket(pkt + [0x99], fuel: 16)
        expect(false, "trailing byte on sample \(idx) unexpectedly succeeded")
      } catch WireError.trailingBytes(1) {
        passed += 1
      } catch {
        expect(false, "wrong error for trailing byte: \(error)")
      }

      // Single-byte mutation anywhere in packet must be rejected!
      for i in 0..<pkt.count {
        var corrupted = pkt
        corrupted[i] = UInt8((Int(corrupted[i]) + 1) % 256)
        do {
          _ = try decodePacket(corrupted, fuel: 16)
          expect(false, "corrupted byte \(i) of sample \(idx) unexpectedly succeeded")
        } catch {
          passed += 1
        }
      }
    } catch {
      expect(false, "sample \(idx) threw \(error)")
    }
  }

  // 3. Explicit negative error checks
  do {
    _ = try decodeFrame([0x01, 0x02], fuel: 4)
    expect(false, "invalid bool byte should fail")
  } catch WireError.invalidBoolByte(0x02) {
    passed += 1
  } catch {
    expect(false, "wrong error for invalid bool byte: \(error)")
  }

  do {
    _ = try decodeFrame([0xFE], fuel: 4)
    expect(false, "invalid tag should fail")
  } catch WireError.invalidTag(0xFE) {
    passed += 1
  } catch {
    expect(false, "wrong error for invalid tag: \(error)")
  }

  print("WireCoreTests: \(passed) passed, \(failed) failed")
  if failed > 0 { exit(1) }
}

runTests()
