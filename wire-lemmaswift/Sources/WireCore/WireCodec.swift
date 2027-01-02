//@ contract Encodes an integer in 0...65535 into its 2-byte big-endian UInt16 representation; throws valueOutOfRange for any value outside 0...65535.
//@ verify
//@ pure
//@ ensures 0 <= value && value <= 65535 ==> \result == .success([UInt8(value / 256), UInt8(value % 256)])
//@ ensures value < 0 || value > 65535 ==> \result == .failure(.valueOutOfRange(value))
public func encodeUInt16BE(_ value: Int) throws(WireError) -> [UInt8] {
  if value < 0 || value > 65535 {
    throw .valueOutOfRange(value)
  }
  let hi: UInt8 = UInt8(value / 256)
  let lo: UInt8 = UInt8(value % 256)
  return [hi, lo]
}

//@ contract Decodes a 2-byte big-endian UInt16 starting at a non-negative offset in bytes; throws truncated when fewer than 2 bytes remain.
//@ verify
//@ pure
//@ requires offset >= 0
//@ ensures offset > bytes.count - 2 ==> \result == .failure(.truncated)
//@ ensures offset <= bytes.count - 2 ==> \result == .success(Int(bytes[offset]) * 256 + Int(bytes[offset + 1]))
public func decodeUInt16BE(_ bytes: [UInt8], offset: Int) throws(WireError) -> Int {
  if offset > bytes.count - 2 {
    throw .truncated
  }
  return Int(bytes[offset]) * 256 + Int(bytes[offset + 1])
}

//@ verify
//@ pure
//@ requires 0 <= index && index <= bytes.count
//@ decreases bytes.count - index
public func checksumFrom(_ bytes: [UInt8], index: Int) -> UInt8 {
  if index == bytes.count {
    return 0
  }
  let rest = checksumFrom(bytes, index: index + 1)
  return UInt8((Int(bytes[index]) + Int(rest)) % 256)
}

//@ verify
//@ pure
public func packetChecksum(_ payload: [UInt8]) -> UInt8 {
  checksumFrom(payload, index: 0)
}

//@ verify
//@ pure
//@ requires fuel >= 0
//@ decreases fuel
public func encodeFrame(_ frame: WireFrame, fuel: Int) throws(WireError) -> [UInt8] {
  if fuel <= 0 {
    throw .nestingTooDeep
  }
  switch frame {
  case .flag(let b):
    let byte: UInt8 = b ? 0x01 : 0x00
    return [tagFlag(), byte]
  case .uint16(let n):
    let be = try encodeUInt16BE(n)
    return [tagUInt16()] + be
  case .bytes(let data):
    if data.count > maxBytesFieldLength() {
      throw .payloadTooLarge(data.count)
    }
    let lenBE = try encodeUInt16BE(data.count)
    return [tagBytes()] + lenBE + data
  case .pair(let left, let right):
    let leftBytes = try encodeFrame(left, fuel: fuel - 1)
    let rightBytes = try encodeFrame(right, fuel: fuel - 1)
    if leftBytes.count > maxPacketPayloadBytes() || rightBytes.count > maxPacketPayloadBytes() {
      throw .payloadTooLarge(maxPacketPayloadBytes() + 1)
    }
    if leftBytes.count + rightBytes.count >= maxPacketPayloadBytes() {
      throw .payloadTooLarge(leftBytes.count + rightBytes.count + 1)
    }
    return [tagPair()] + leftBytes + rightBytes
  }
}

//@ verify
//@ pure
//@ requires 0 <= offset && offset <= bytes.count
//@ requires fuel >= 0
//@ decreases fuel
public func decodeFrameAt(_ bytes: [UInt8], offset: Int, fuel: Int) throws(WireError) -> (WireFrame, Int) {
  if fuel <= 0 {
    throw .nestingTooDeep
  }
  if offset >= bytes.count {
    throw .truncated
  }
  let tag = bytes[offset]
  let bodyStart = offset + 1
  if tag == tagFlag() {
    if bodyStart >= bytes.count {
      throw .truncated
    }
    let raw = bytes[bodyStart]
    if raw == 0x00 {
      return (.flag(false), bodyStart + 1)
    }
    if raw == 0x01 {
      return (.flag(true), bodyStart + 1)
    }
    throw .invalidBoolByte(raw)
  }
  if tag == tagUInt16() {
    let value = try decodeUInt16BE(bytes, offset: bodyStart)
    return (.uint16(value), bodyStart + 2)
  }
  if tag == tagBytes() {
    let length = try decodeUInt16BE(bytes, offset: bodyStart)
    if length > maxBytesFieldLength() {
      throw .payloadTooLarge(length)
    }
    let dataStart = bodyStart + 2
    if dataStart > bytes.count - length {
      throw .truncated
    }
    let slice = Array(bytes[dataStart..<(dataStart + length)])
    return (.bytes(slice), dataStart + length)
  }
  if tag == tagPair() {
    let (left, afterLeft) = try decodeFrameAt(bytes, offset: bodyStart, fuel: fuel - 1)
    if afterLeft < 0 || afterLeft > bytes.count {
      throw .truncated
    }
    let (right, afterRight) = try decodeFrameAt(bytes, offset: afterLeft, fuel: fuel - 1)
    return (.pair(left, right), afterRight)
  }
  throw .invalidTag(tag)
}

//@ verify
//@ pure
//@ requires fuel >= 0
public func decodeFrame(_ bytes: [UInt8], fuel: Int) throws(WireError) -> WireFrame {
  let (frame, next) = try decodeFrameAt(bytes, offset: 0, fuel: fuel)
  if next != bytes.count {
    let trailing = (next >= 0 && bytes.count >= next) ? bytes.count - next : 0
    throw .trailingBytes(trailing)
  }
  return frame
}

//@ verify
//@ pure
//@ requires fuel >= 0
public func encodePacket(_ frame: WireFrame, fuel: Int) throws(WireError) -> [UInt8] {
  let payload = try encodeFrame(frame, fuel: fuel)
  if payload.count > maxPacketPayloadBytes() {
    throw .payloadTooLarge(payload.count)
  }
  let lenBE = try encodeUInt16BE(payload.count)
  let sum = packetChecksum(payload)
  return [wireMagic0(), wireMagic1(), wireProtocolVersion()] + lenBE + [sum] + payload
}

//@ verify
//@ pure
//@ requires fuel >= 0
public func decodePacket(_ bytes: [UInt8], fuel: Int) throws(WireError) -> WirePacket {
  if bytes.count < 6 {
    throw .truncated
  }
  if bytes[0] != wireMagic0() || bytes[1] != wireMagic1() {
    throw .invalidMagic
  }
  if bytes[2] != wireProtocolVersion() {
    throw .unsupportedVersion(bytes[2])
  }
  let declaredLen = try decodeUInt16BE(bytes, offset: 3)
  if declaredLen > maxPacketPayloadBytes() {
    throw .payloadTooLarge(declaredLen)
  }
  let expectedSum = bytes[5]
  if bytes.count - 6 < declaredLen {
    throw .truncated
  }
  if bytes.count - 6 > declaredLen {
    throw .trailingBytes((bytes.count - 6) - declaredLen)
  }
  let payload = Array(bytes[6..<(6 + declaredLen)])
  let actualSum = packetChecksum(payload)
  if actualSum != expectedSum {
    throw .checksumMismatch(expected: expectedSum, actual: actualSum)
  }
  let frame = try decodeFrame(payload, fuel: fuel)
  return WirePacket(version: bytes[2], frame: frame)
}
