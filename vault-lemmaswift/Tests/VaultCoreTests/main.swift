import Foundation
import VaultCore

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
  if !condition() {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
  }
}

func runAllTests() {
  // 1. VaultTimestamp: init?, Comparable, min/max, addingReportingOverflow
  check(VaultTimestamp(seconds: 100, nanos: 1_000_000_000) == nil, "nanos >= 1e9 must fail")
  guard let t1 = VaultTimestamp(seconds: 100, nanos: 250),
        let t2 = VaultTimestamp(seconds: 100, nanos: 500),
        let t3 = VaultTimestamp(seconds: 200, nanos: 0) else {
    check(false, "valid timestamps must succeed")
    return
  }
  check(t1 < t2 && t2 < t3 && t1 <= t2 && t3 >= t2, "VaultTimestamp ordering")
  check(VaultTimestamp.earliest(t2, t1) == t1, "earliest commutative")
  check(VaultTimestamp.latest(t1, t3) == t3, "latest commutative")
  check(t1.deadlineSeconds(after: 50) == 150, "deadline normal")
  check(t1.deadlineSeconds(after: UInt64.max) == nil, "deadline overflow returns nil")

  // 2. Role x Action lattice + batchAuthorize + EnvelopeReceipt
  for action in [VaultAction.read, .seal, .rotate, .revoke] {
    check(!isActionAllowed(role: .revoked, action: action), "revoked never allowed")
    check(isActionAllowed(role: .owner, action: action), "owner always allowed")
  }
  check(isActionAllowed(role: .editor, action: .read), "editor can read (fallthrough)")
  check(isActionAllowed(role: .editor, action: .seal), "editor can seal")
  check(!isActionAllowed(role: .editor, action: .rotate), "editor cannot rotate")
  check(isActionAllowed(role: .viewer, action: .read), "viewer can read")
  check(!isActionAllowed(role: .viewer, action: .seal), "viewer cannot seal")
  let batch = batchAuthorize(roles: [.owner, .editor, .viewer, .revoked], action: .seal)
  check(batch == [true, true, false, false], "batchAuthorize")

  let receipt = EnvelopeReceipt(
    vaultId: UUID(),
    suite: .authenticated,
    nonce: 42,
    payloadCount: 11,
    tag: UInt32(0x1234_5678)
  )
  check(receipt.matchesTag(0x1234_5678) && !receipt.matchesTag(0), "EnvelopeReceipt.matchesTag")

  // 3. Big-endian UInt32 pack/read on sliced Data
  let sampleValues: [UInt32] = [0, 1, 0x0000_00FF, 0x1234_5678, 0xDEAD_BEEF, UInt32.max]
  for v in sampleValues {
    let packed = Data.packUInt32BE(v)
    check(packed.count == 4, "packUInt32BE count")
    var framed = Data([0xAA, 0xBB, 0xCC])
    framed.append(contentsOf: packed)
    framed.append(contentsOf: Data([0xDD]))
    let sliced = framed.dropFirst(2) // startIndex == 2
    check(sliced.startIndex == 2, "sliced startIndex")
    do {
      let decoded = try sliced.readUInt32BE(at: 1)
      check(decoded == v, "readUInt32BE on slice matches \(v)")
    } catch {
      check(false, "readUInt32BE threw unexpectedly: \(error)")
    }
  }

  // 4. LEB128 varint encode/decode round-trip + malformed/truncated errors
  let varintSamples: [UInt32] = [0, 1, 127, 128, 255, 16_383, 16_384, 2_097_151, 268_435_455, UInt32.max]
  for v in varintSamples {
    var encoded = Data.encodeVarintUInt32(v)
    encoded.append(0xEE) // trailing sentinel
    let origStart = encoded.startIndex
    let origCount = encoded.count
    do {
      let decoded = try encoded.readVarintUInt32()
      check(decoded == v, "varint round-trip \(v)")
      check(encoded.startIndex == origStart + (origCount - encoded.count), "varint startIndex advances by bytes consumed")
      check(encoded == Data([0xEE]), "varint consumes exact bytes")
    } catch {
      check(false, "varint decode failed for \(v): \(error)")
    }
  }
  var emptyData = Data()
  do {
    _ = try emptyData.readVarintUInt32()
    check(false, "empty varint must throw")
  } catch let err {
    check(err == .truncated, "empty varint throws .truncated")
  }
  var badVarint = Data([0x80, 0x80, 0x80, 0x80, 0x10]) // 5th byte > 0x0F
  do {
    _ = try badVarint.readVarintUInt32()
    check(false, "overflow varint must throw")
  } catch let err {
    check(err == .malformedVarint && badVarint.count == 5, "malformed varint preserves self")
  }

  // 5. Hex encode/decode + sign rejection
  let rawSample = Data([0x00, 0x0F, 0x56, 0x4C, 0x54, 0x31, 0xAB, 0xFF])
  let hex = rawSample.toHexString()
  check(hex == "000F564C5431ABFF", "toHexString uppercase")
  check(Data(hexString: hex) == rawSample, "Data(hexString:) round-trip")
  check(Data(hexString: hex.lowercased()) == rawSample, "Data(hexString:) lowercase")
  check(Data(hexString: "ABC") == nil, "odd-length hex rejected")
  check(Data(hexString: "+1") == nil && Data(hexString: "-1") == nil, "signed hex rejected")
  check(Data(hexString: "ZZ") == nil, "non-hex rejected")

  // 6. XOR operator `^` self-inverse including non-zero startIndex slices
  let plainA = Data([0xDE, 0xAD, 0xBE, 0xEF, 0x01, 0x23])
  let paddedMask = Data([0x99, 0x88, 0x11, 0x22, 0x33, 0x44, 0x55, 0x66]).dropFirst(2)
  do {
    let masked = try plainA ^ paddedMask
    let unmasked = try masked ^ paddedMask
    check(unmasked == plainA, "XOR self-inverse on sliced Data")
  } catch {
    check(false, "XOR failed: \(error)")
  }
  do {
    _ = try Data([1, 2]) ^ Data([1])
    check(false, "mismatched XOR must throw")
  } catch let err as VaultError {
    check(err == .lengthMismatch, "mismatched XOR throws .lengthMismatch")
  } catch {
    check(false, "unexpected error type")
  }

  // 7. SealedEnvelope seal / open / openUntyped / tryOpenPayload / verifyIntegrity + sliced Data + tamper
  let secretMsg = Data("LemmaSwift 6 verified sealed vault payload!".utf8)
  let seed: UInt32 = 0xCAFE_BABE
  let nonce: UInt32 = 0x0001_2345
  do {
    let wire = try SealedEnvelope.seal(payload: secretMsg, suite: .authenticated, seed: seed, nonce: nonce)
    check(SealedEnvelope.verifyIntegrity(wire, seed: seed), "verifyIntegrity true on clean wire")

    // Test direct open
    let opened = try SealedEnvelope.open(wire, seed: seed)
    check(opened.suite == .authenticated && opened.nonce == nonce && opened.payload == secretMsg, "open round-trip")

    // Test open on a Data slice with non-zero startIndex (prefix junk dropped!)
    var prefixed = Data([0xFF, 0xEE, 0xDD])
    prefixed.append(contentsOf: wire)
    let slicedWire = prefixed.dropFirst(3)
    check(slicedWire.startIndex == 3, "slicedWire startIndex == 3")
    let openedFromSlice = try SealedEnvelope.openUntyped(slicedWire, seed: seed)
    check(openedFromSlice.payload == secretMsg, "openUntyped on sliced Data")
    check(SealedEnvelope.tryOpenPayload(slicedWire, seed: seed) == secretMsg, "tryOpenPayload on sliced Data")

    // Flip EVERY single byte one by one and confirm 100% tamper detection!
    for idx in 0..<wire.count {
      var tampered = wire
      tampered[idx] ^= 0x01
      check(!SealedEnvelope.verifyIntegrity(tampered, seed: seed), "tamper at byte \(idx) rejected")
      check(SealedEnvelope.tryOpenPayload(tampered, seed: seed) == nil, "tryOpenPayload rejects tamper at \(idx)")
    }

    // Wrong seed must fail integrity tag check
    check(!SealedEnvelope.verifyIntegrity(wire, seed: seed ^ 1), "wrong seed rejected")
  } catch {
    check(false, "SealedEnvelope threw unexpectedly: \(error)")
  }

  // 8. VaultKeyring: UUID enrollment, permanent revocation, mintNonce, budget, filterActive, fingerprint
  check(VaultKeyring(minNonce: 100, maxNonce: 50) == nil, "inverted nonce range fails")
  guard var keyring = VaultKeyring(minNonce: 1000, maxNonce: 9999) else {
    check(false, "valid keyring init")
    return
  }
  check(keyring.isValid, "empty keyring valid")
  let id1 = UUID()
  let id2 = UUID()
  let id3 = UUID()
  do {
    try keyring.enroll(id: id1, seed: 111, role: .owner, label: "primary", createdAt: t1, ttlSeconds: 500, maxPayloadBytes: 4096)
    try keyring.enroll(id: id2, seed: 222, role: .editor, label: "worker", createdAt: t1, ttlSeconds: 50, maxPayloadBytes: 2048)
  } catch {
    check(false, "enroll failed: \(error)")
  }
  check(keyring.isValid && keyring.activeIds.count == 2, "2 active keys")
  check(keyring.filterActive(candidates: [id1, id3, id2]) == [id1, id2], "filterActive preserves order & membership")
  check(keyring.totalActiveBudget(ids: [id1, id2, id3], now: t1) == 6144, "totalActiveBudget at t1")
  check(keyring.totalActiveBudget(ids: [id1, id2, id3], now: t3) == 4096, "expired key excluded at t3")
  check(VaultKeyring.cappedBudgetSum([40_000, 30_000]) == 65_535, "cappedBudgetSum saturates at UInt16.max")

  // Mint nonces within range
  for _ in 0..<20 {
    let n = keyring.mintNonce()
    check(keyring.nonceRange.contains(n), "mintNonce within range")
  }

  // Permanent revocation
  keyring.revoke(ids: [id2, id3])
  check(keyring.isValid, "valid after revoke")
  check(!keyring.activeIds.contains(id2) && keyring.revokedIds.contains(id2), "id2 revoked")
  check(!keyring.revokedIds.contains(id3), "unknown id3 not added to revokedIds")
  do {
    try keyring.enroll(id: id2, seed: 999, role: .owner, label: "resurrect", createdAt: t1, ttlSeconds: 100, maxPayloadBytes: 1024)
    check(false, "re-enrolling revoked UUID must fail")
  } catch let err {
    check(err == .keyRevoked, "re-enrolling revoked UUID throws .keyRevoked")
  }

  // Commutative fingerprint pairing
  let fpAB = VaultKeyring.canonicalPairFingerprint("alice-8F1A", "bob-2C9E")
  let fpBA = VaultKeyring.canonicalPairFingerprint("bob-2C9E", "alice-8F1A")
  check(fpAB == fpBA && fpAB == "alice-8F1A:bob-2C9E", "canonicalPairFingerprint commutative")

  print("ALL VAULTCORE SWIFT 6 TESTS PASSED!")
}

runAllTests()
