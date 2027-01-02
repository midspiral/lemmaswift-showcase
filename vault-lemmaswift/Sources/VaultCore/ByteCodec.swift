import Foundation

public struct OpenedEnvelope: Equatable, Sendable {
  public let suite: CipherSuite
  public let nonce: UInt32
  public let tag: UInt32
  public let payload: Data

  public init(suite: CipherSuite, nonce: UInt32, tag: UInt32, payload: Data) {
    self.suite = suite
    self.nonce = nonce
    self.tag = tag
    self.payload = payload
  }
}

extension Data {
  //@ contract Packs a UInt32 into 4 zero-based big-endian bytes.
  //@ verify
  //@ ensures \result.count == 4
  //@ ensures \result.startIndex == 0
  //@ ensures \result[0] == UInt8((value >> 24) & 0xFF)
  //@ ensures \result[1] == UInt8((value >> 16) & 0xFF)
  //@ ensures \result[2] == UInt8((value >> 8) & 0xFF)
  //@ ensures \result[3] == UInt8(value & 0xFF)
  public static func packUInt32BE(_ value: UInt32) -> Data {
    let b0 = UInt8((value >> 24) & 0xFF)
    let b1 = UInt8((value >> 16) & 0xFF)
    let b2 = UInt8((value >> 8) & 0xFF)
    let b3 = UInt8(value & 0xFF)
    return Data([b0, b1, b2, b3])
  }

  //@ contract Reads a big-endian UInt32 starting at non-negative offset relative to startIndex, or throws truncated when fewer than 4 bytes remain.
  //@ verify
  //@ requires offset >= 0
  //@ ensures offset + 4 > self.count ==> \result == .failure(.truncated)
  //@ ensures offset + 4 <= self.count ==> \result == .success(UInt32(self[self.startIndex + offset]) * 16_777_216 + UInt32(self[self.startIndex + offset + 1]) * 65_536 + UInt32(self[self.startIndex + offset + 2]) * 256 + UInt32(self[self.startIndex + offset + 3]))
  public func readUInt32BE(at offset: Int) throws(VaultError) -> UInt32 {
    guard offset <= count - 4 else {
      throw .truncated
    }
    let base = startIndex + offset
    let b0 = UInt32(self[base]) * 16_777_216
    let b1 = UInt32(self[base + 1]) * 65_536
    let b2 = UInt32(self[base + 2]) * 256
    let b3 = UInt32(self[base + 3])
    return b0 + b1 + b2 + b3
  }

  //@ contract Framing contract for encodeVarintUInt32: returns a zero-based 1-to-5 byte buffer where every leading byte has its continuation bit set (>= 0x80) and the final byte has its continuation bit clear (< 0x80).
  //@ verify
  //@ ensures 1 <= \result.count && \result.count <= 5
  //@ ensures \result.startIndex == 0
  //@ ensures forall(i, (0 <= i && i < \result.count - 1) ==> \result[\result.startIndex + i] >= 0x80)
  //@ ensures \result[\result.startIndex + \result.count - 1] < 0x80
  public static func encodeVarintUInt32(_ value: UInt32) -> Data {
    var out = Data()
    var remaining = value
    var done = false
    while !done {
      //@ invariant out.startIndex == 0
      //@ invariant !done ==> out.count <= 4
      //@ invariant done ==> (1 <= out.count && out.count <= 5)
      //@ invariant (!done && out.count == 1) ==> remaining < 0x0200_0000
      //@ invariant (!done && out.count == 2) ==> remaining < 0x0004_0000
      //@ invariant (!done && out.count == 3) ==> remaining < 0x0000_0800
      //@ invariant (!done && out.count == 4) ==> remaining < 0x0000_0010
      //@ invariant !done ==> forall(i, (0 <= i && i < out.count) ==> out[out.startIndex + i] >= 0x80)
      //@ invariant done ==> forall(i, (0 <= i && i < out.count - 1) ==> out[out.startIndex + i] >= 0x80)
      //@ invariant done ==> out[out.startIndex + out.count - 1] < 0x80
      //@ decreases done ? 0 : (5 - out.count)
      let low7 = UInt8(remaining & 0x7F)
      let next = remaining >> 7
      //@ assert low7 < 0x80
      if next == 0 {
        out.append(low7)
        done = true
      } else {
        let cont = low7 + 0x80
        //@ assert cont >= 0x80
        out.append(cont)
        remaining = next
      }
    }
    return out
  }

  //@ contract Cursor-advance contract for readVarintUInt32: on success consumes 1 to 5 leading bytes from self (leaving self equal to the remaining suffix and advancing startIndex by the consumed count); on failure throws VaultError leaving self and startIndex unchanged.
  //@ verify
  //@ ensures switch \result { case .success: self.count < \old(self).count && \old(self).count - self.count <= 5 && self.startIndex == \old(self).startIndex + (\old(self).count - self.count) && self == \old(self).dropFirst(\old(self).count - self.count); case .failure: self == \old(self) && self.startIndex == \old(self).startIndex }
  public mutating func readVarintUInt32() throws(VaultError) -> UInt32 {
    var cursor = self
    var result: UInt32 = 0
    var shift: UInt32 = 0
    var consumed = 0

    while true {
      //@ invariant cursor.startIndex == self.startIndex + consumed
      //@ invariant cursor.count == self.count - consumed
      //@ invariant 0 <= consumed && consumed <= 4
      //@ invariant shift == UInt32(consumed) * 7
      //@ invariant cursor == self.dropFirst(consumed)
      //@ decreases 5 - consumed
      guard !cursor.isEmpty else {
        throw .truncated
      }
      let byte = cursor[cursor.startIndex]
      cursor.removeFirst()
      consumed += 1
      let payload = UInt32(byte & 0x7F)
      if shift == 28 {
        guard payload <= 0x0F && (byte & 0x80) == 0 else {
          throw .malformedVarint
        }
        result |= payload << 28
        self = cursor
        return result
      }
      result |= payload << shift
      if (byte & 0x80) == 0 {
        self = cursor
        return result
      }
      shift += 7
    }
  }

  //@ contract Length contract for toHexString: for up to 32768 bytes, returns a string of exact length self.count * 2.
  //@ verify
  //@ requires self.count <= 32768
  //@ ensures \result.count == self.count * 2
  public func toHexString() -> String {
    let digits: [Character] = [
      "0", "1", "2", "3", "4", "5", "6", "7",
      "8", "9", "A", "B", "C", "D", "E", "F",
    ]
    var out = ""
    for byte in self {
      //@ invariant out.count == \index * 2
      let hi = Int((byte >> 4) & 0x0F)
      let lo = Int(byte & 0x0F)
      out.append(digits[hi])
      out.append(digits[lo])
    }
    return out
  }

  //@ contract Shape contract for init?(hexString:): for a string of length <= 65536, returns nil on odd-length inputs, and whenever non-nil returns zero-based Data with count * 2 == hexString.count.
  //@ verify
  //@ requires hexString.count <= 65536
  //@ ensures switch \result { case .some(let d): hexString.count % 2 == 0 && d.startIndex == 0 && d.count * 2 == hexString.count; case .none: true }
  public init?(hexString: String) {
    let normalized = hexString.uppercased()
    guard normalized.count % 2 == 0 else {
      return nil
    }
    var bytes = Data()
    var cursor = normalized.startIndex
    var pairsRead = 0
    let totalPairs = normalized.count / 2

    while pairsRead < totalPairs {
      //@ invariant 0 <= pairsRead && pairsRead <= totalPairs
      //@ invariant bytes.startIndex == 0
      //@ invariant bytes.count == pairsRead
      //@ invariant cursor == normalized.index(normalized.startIndex, offsetBy: pairsRead * 2)
      //@ decreases totalPairs - pairsRead
      let nextCursor = normalized.index(cursor, offsetBy: 2)
      let pair = String(normalized[cursor..<nextCursor])
      if pair.hasPrefix("+") || pair.hasPrefix("-") {
        return nil
      }
      guard let parsed = UInt8(pair, radix: 16) else {
        return nil
      }
      bytes.append(parsed)
      cursor = nextCursor
      pairsRead += 1
    }
    self = bytes
  }

  //@ contract Returns byte-wise XOR of two equal-length Data buffers as zero-based Data, or throws when their lengths differ.
  //@ verify
  //@ ensures switch \result { case .success(let out): lhs.count == rhs.count && out.startIndex == 0 && out.count == lhs.count && forall(i, (0 <= i && i < lhs.count) ==> out[i] == (lhs[lhs.startIndex + i] ^ rhs[rhs.startIndex + i])); case .failure: lhs.count != rhs.count }
  public static func ^ (lhs: Data, rhs: Data) throws -> Data {
    guard lhs.count == rhs.count else {
      throw VaultError.lengthMismatch
    }
    return Data(zip(lhs, rhs).map { $0 ^ $1 })
  }

  //@ contract Length contract for deriveKeystream: for count in 0...65536, returns zero-based Data of exact length count.
  //@ verify
  //@ requires count >= 0 && count <= 65536
  //@ ensures \result.startIndex == 0
  //@ ensures \result.count == count
  public static func deriveKeystream(seed: UInt32, nonce: UInt32, count: Int) -> Data {
    // Mix seed and nonce using bit-pattern reinterpretation + bitwise shifts
    let signedMix = Int32(bitPattern: seed ^ nonce)
    var state = UInt32(bitPattern: signedMix) ^ 0x9E37_79B9
    if state == 0 {
      state = 0xA5A5_5A5A
    }
    var out = Data()
    var i = 0
    while i < count {
      //@ invariant 0 <= i && i <= count
      //@ invariant out.startIndex == 0
      //@ invariant out.count == i
      //@ decreases count - i
      state ^= (state << 13) & 0xFFFF_FFFF
      state ^= state >> 17
      state ^= (state << 5) & 0xFFFF_FFFF
      out.append(UInt8(state & 0xFF))
      i += 1
    }
    return out
  }

  //@ verify
  //@ requires payload.count <= 65536
  public static func computeIntegrityTag(suite: CipherSuite, nonce: UInt32, payload: Data) -> UInt32 {
    // Seeded Adler-32 (RFC 1950 modulus 65521) over suite, nonce, and payload bytes.
    let mod: UInt32 = 65521
    var s1: UInt32 = (1 + UInt32(suite.rawValue) + (nonce % mod)) % mod
    var s2: UInt32 = ((nonce / mod) % mod + s1) % mod
    for byte in payload {
      //@ invariant s1 < 65521 && s2 < 65521
      s1 = (s1 + UInt32(byte)) % mod
      s2 = (s2 + s1) % mod
    }
    return (s2 << 16) | s1
  }
}

public struct SealedEnvelope: Equatable, Sendable {
  public static let magic0: UInt8 = 0x56
  public static let magic1: UInt8 = 0x4C
  public static let magic2: UInt8 = 0x54
  public static let magic3: UInt8 = 0x31
  public static let maxPayloadBytes: Int = 65536

  //@ contract Header and capacity contract for seal: succeeds iff payload.count <= 65536, returning zero-based wire Data of length >= 14 + payload.count starting with magic bytes 0x56 0x4C 0x54 0x31 and suite.rawValue at byte 4; throws payloadTooLarge iff payload.count > 65536.
  //@ verify
  //@ ensures switch \result { case .success(let wire): payload.count <= 65536 && wire.startIndex == 0 && wire.count >= 14 + payload.count && wire[0] == 0x56 && wire[1] == 0x4C && wire[2] == 0x54 && wire[3] == 0x31 && wire[4] == suite.rawValue; case .failure(let err): payload.count > 65536 && err == .payloadTooLarge }
  public static func seal(
    payload: Data,
    suite: CipherSuite,
    seed: UInt32,
    nonce: UInt32
  ) throws(VaultError) -> Data {
    guard payload.count <= SealedEnvelope.maxPayloadBytes else {
      throw .payloadTooLarge
    }
    let tag = Data.computeIntegrityTag(suite: suite, nonce: nonce, payload: payload)
    let keystream = Data.deriveKeystream(seed: seed, nonce: nonce, count: payload.count)
    assert(keystream.count == payload.count)
    let lenVarint = Data.encodeVarintUInt32(UInt32(payload.count))

    var cipher = Data()
    var idx = 0
    while idx < payload.count {
      //@ invariant 0 <= idx && idx <= payload.count
      //@ invariant cipher.startIndex == 0
      //@ invariant cipher.count == idx
      //@ invariant forall(k, (0 <= k && k < idx) ==> cipher[k] == (payload[payload.startIndex + k] ^ keystream[k]))
      //@ decreases payload.count - idx
      let p = payload[payload.startIndex + idx]
      let k = keystream[idx]
      cipher.append(p ^ k)
      idx += 1
    }

    var wire = Data([
      SealedEnvelope.magic0,
      SealedEnvelope.magic1,
      SealedEnvelope.magic2,
      SealedEnvelope.magic3,
      suite.rawValue,
    ])
    wire.append(contentsOf: Data.packUInt32BE(nonce))
    wire.append(contentsOf: Data.packUInt32BE(tag))
    wire.append(contentsOf: lenVarint)
    wire.append(contentsOf: cipher)
    assert(wire.count == 13 + lenVarint.count + payload.count)
    return wire
  }

  //@ contract Bounds and header-rejection contract for open: wires shorter than 14 bytes always throw .truncated; on success wire has at least 14 bytes and the returned payload is zero-based with count <= 65536 (may throw VaultError for other failures).
  //@ verify
  //@ ensures switch \result { case .success(let opened): wire.count >= 14 && opened.payload.startIndex == 0 && opened.payload.count <= 65536; case .failure(let err): wire.count < 14 ==> err == .truncated }
  public static func open(_ wire: Data, seed: UInt32) throws(VaultError) -> OpenedEnvelope {
    guard wire.count >= 14 else {
      throw .truncated
    }
    let s = wire.startIndex
    guard wire[s] == SealedEnvelope.magic0
      && wire[s + 1] == SealedEnvelope.magic1
      && wire[s + 2] == SealedEnvelope.magic2
      && wire[s + 3] == SealedEnvelope.magic3 else {
      throw .badMagic
    }
    guard let suite = CipherSuite(rawValue: wire[s + 4]) else {
      throw .unsupportedSuite
    }
    let nonce = try wire.readUInt32BE(at: 5)
    let expectedTag = try wire.readUInt32BE(at: 9)

    var remainder = wire.dropFirst(13)
    let declaredLenU32 = try remainder.readVarintUInt32()
    guard declaredLenU32 <= UInt32(SealedEnvelope.maxPayloadBytes) else {
      throw .payloadTooLarge
    }
    let declaredLen = Int(declaredLenU32)
    guard remainder.count == declaredLen else {
      throw .lengthMismatch
    }

    let payloadRange: Range<Int> = remainder.startIndex..<(remainder.startIndex + declaredLen)
    let cipherSlice = remainder[payloadRange]
    let keystream = Data.deriveKeystream(seed: seed, nonce: nonce, count: declaredLen)
    assert(cipherSlice.count == keystream.count)

    var plain = Data()
    var idx = 0
    while idx < declaredLen {
      //@ invariant 0 <= idx && idx <= declaredLen
      //@ invariant plain.startIndex == 0
      //@ invariant plain.count == idx
      //@ decreases declaredLen - idx
      let c = cipherSlice[cipherSlice.startIndex + idx]
      let k = keystream[idx]
      plain.append(c ^ k)
      idx += 1
    }

    let actualTag = Data.computeIntegrityTag(suite: suite, nonce: nonce, payload: plain)
    guard actualTag == expectedTag else {
      throw .tagMismatch
    }
    return OpenedEnvelope(suite: suite, nonce: nonce, tag: actualTag, payload: plain)
  }

  //@ contract Bounds contract for openUntyped: if opening succeeds, wire has at least 14 bytes and the returned payload is zero-based with count <= 65536 (may throw on failure).
  //@ verify
  //@ ensures switch \result { case .success(let opened): wire.count >= 14 && opened.payload.startIndex == 0 && opened.payload.count <= 65536; case .failure: true }
  public static func openUntyped(_ wire: Data, seed: UInt32) throws -> OpenedEnvelope {
    let opened = try SealedEnvelope.open(wire, seed: seed)
    // Cross-check XOR self-inverse using throwing `^` operator (untyped throws)
    let keystream = Data.deriveKeystream(seed: seed, nonce: opened.nonce, count: opened.payload.count)
    let reMasked = try opened.payload ^ keystream
    assert(reMasked.count == opened.payload.count)
    return opened
  }

  //@ contract Bounds contract for tryOpenPayload: whenever a non-nil payload is returned, it is zero-based with count <= 65536 (may return nil on failure).
  //@ verify
  //@ ensures switch \result { case .some(let p): p.startIndex == 0 && p.count <= 65536; case .none: true }
  public static func tryOpenPayload(_ wire: Data, seed: UInt32) -> Data? {
    guard let opened = try? SealedEnvelope.open(wire, seed: seed) else {
      return nil
    }
    return opened.payload
  }

  //@ contract Short-wire rejection contract for verifyIntegrity: always returns false when wire.count < 14.
  //@ verify
  //@ ensures wire.count < 14 ==> !\result
  public static func verifyIntegrity(_ wire: Data, seed: UInt32) -> Bool {
    do {
      let _ = try SealedEnvelope.openUntyped(wire, seed: seed)
      return true
    } catch {
      return false
    }
  }
}
