public enum WireError: Error, Equatable, Hashable, Sendable {
  case truncated
  case invalidTag(UInt8)
  case invalidBoolByte(UInt8)
  case invalidMagic
  case unsupportedVersion(UInt8)
  case checksumMismatch(expected: UInt8, actual: UInt8)
  case trailingBytes(Int)
  case payloadTooLarge(Int)
  case valueOutOfRange(Int)
  case nestingTooDeep
}

public indirect enum WireFrame: Equatable, Hashable, Sendable {
  case flag(Bool)
  case uint16(Int)
  case bytes([UInt8])
  case pair(WireFrame, WireFrame)
}

public struct WirePacket: Equatable, Hashable, Sendable {
  public let version: UInt8
  public let frame: WireFrame

  public init(version: UInt8, frame: WireFrame) {
    self.version = version
    self.frame = frame
  }
}

//@ verify
//@ pure
public func wireMagic0() -> UInt8 { 0x4C }

//@ verify
//@ pure
public func wireMagic1() -> UInt8 { 0x53 }

//@ verify
//@ pure
public func wireProtocolVersion() -> UInt8 { 0x01 }

//@ verify
//@ pure
public func tagFlag() -> UInt8 { 0x01 }

//@ verify
//@ pure
public func tagUInt16() -> UInt8 { 0x02 }

//@ verify
//@ pure
public func tagBytes() -> UInt8 { 0x03 }

//@ verify
//@ pure
public func tagPair() -> UInt8 { 0x04 }

//@ verify
//@ pure
public func maxPacketPayloadBytes() -> Int { 4096 }

//@ verify
//@ pure
public func maxBytesFieldLength() -> Int { 1024 }
