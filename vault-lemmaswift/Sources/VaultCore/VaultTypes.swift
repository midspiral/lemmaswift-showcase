import Foundation

public enum VaultError: Error, Equatable, Sendable {
  case truncated
  case malformedVarint
  case badMagic
  case unsupportedSuite
  case lengthMismatch
  case tagMismatch
  case keyRevoked
  case keyAlreadyExists
  case keyNotFound
  case deadlineOverflow
  case payloadTooLarge
  case invalidTimestamp
}

public enum CipherSuite: UInt8, Equatable, Sendable {
  case xorStream = 1
  case keyedMask = 2
  case authenticated = 3

  //@ verify
  //@ pure
  //@ ensures \result == 13
  public var fixedHeaderBytes: Int {
    return 13
  }

  //@ verify
  //@ pure
  //@ ensures \result == (self == .authenticated)
  public var requiresStrictTag: Bool {
    switch self {
    case .authenticated:
      return true
    case .xorStream, .keyedMask:
      return false
    }
  }
}

public enum EnvelopeRole: UInt8, Equatable, Sendable {
  case owner = 1
  case editor = 2
  case viewer = 3
  case revoked = 4
}

public enum VaultAction: Equatable, Sendable {
  case read
  case seal
  case rotate
  case revoke
}

public struct VaultTimestamp: Equatable, Comparable, Sendable {
  public static let nanosPerSecond: UInt32 = 1_000_000_000

  public let seconds: UInt64
  public let nanos: UInt32

  //@ verify
  //@ pure
  //@ ensures \result == (nanos < 1_000_000_000)
  public var isNormalized: Bool {
    return nanos < VaultTimestamp.nanosPerSecond
  }

  //@ verify
  //@ ensures switch \result { case .some(let ts): ts.seconds == seconds && ts.nanos == nanos && ts.isNormalized; case .none: nanos >= 1_000_000_000 }
  public init?(seconds: UInt64, nanos: UInt32) {
    guard nanos < VaultTimestamp.nanosPerSecond else {
      return nil
    }
    self.seconds = seconds
    self.nanos = nanos
  }

  //@ verify
  //@ pure
  //@ ensures \result == (lhs.seconds < rhs.seconds || (lhs.seconds == rhs.seconds && lhs.nanos < rhs.nanos))
  public static func < (lhs: VaultTimestamp, rhs: VaultTimestamp) -> Bool {
    if lhs.seconds != rhs.seconds {
      return lhs.seconds < rhs.seconds
    }
    return lhs.nanos < rhs.nanos
  }

  //@ verify
  //@ pure
  //@ requires lhs.isNormalized && rhs.isNormalized
  //@ ensures \result == (lhs <= rhs ? lhs : rhs)
  //@ ensures \result <= lhs && \result <= rhs
  public static func earliest(_ lhs: VaultTimestamp, _ rhs: VaultTimestamp) -> VaultTimestamp {
    return min(lhs, rhs)
  }

  //@ verify
  //@ pure
  //@ requires lhs.isNormalized && rhs.isNormalized
  //@ ensures \result == (lhs >= rhs ? lhs : rhs)
  //@ ensures lhs <= \result && rhs <= \result
  public static func latest(_ lhs: VaultTimestamp, _ rhs: VaultTimestamp) -> VaultTimestamp {
    return max(lhs, rhs)
  }

  //@ verify
  //@ pure
  //@ ensures switch \result { case .some(let d): d == seconds + ttlSeconds; case .none: seconds + ttlSeconds > 18_446_744_073_709_551_615 }
  public func deadlineSeconds(after ttlSeconds: UInt64) -> UInt64? {
    let sum = seconds.addingReportingOverflow(ttlSeconds)
    if sum.overflow {
      return nil
    }
    return sum.partialValue
  }
}

public struct KeyRecord: Equatable, Sendable {
  public let keyId: UUID
  public let seed: UInt32
  public let role: EnvelopeRole
  public let label: String
  public let createdAt: VaultTimestamp
  public let expiresAtSeconds: UInt64
  public let maxPayloadBytes: Int

  //@ verify
  //@ requires createdAt.isNormalized
  //@ requires expiresAtSeconds >= createdAt.seconds
  //@ requires maxPayloadBytes >= 0 && maxPayloadBytes <= 65536
  //@ ensures \result.keyId == keyId
  //@ ensures \result.seed == seed
  //@ ensures \result.role == role
  //@ ensures \result.maxPayloadBytes == maxPayloadBytes
  public init(
    keyId: UUID,
    seed: UInt32,
    role: EnvelopeRole,
    label: String,
    createdAt: VaultTimestamp,
    expiresAtSeconds: UInt64,
    maxPayloadBytes: Int = 4096
  ) {
    self.keyId = keyId
    self.seed = seed
    self.role = role
    self.label = label
    self.createdAt = createdAt
    self.expiresAtSeconds = expiresAtSeconds
    self.maxPayloadBytes = maxPayloadBytes
  }

  //@ verify
  //@ pure
  //@ ensures \result == (now.seconds <= expiresAtSeconds)
  public func isUnexpired(at now: VaultTimestamp) -> Bool {
    return now.seconds <= expiresAtSeconds
  }
}

public struct EnvelopeReceipt<Tag: Equatable>: Equatable {
  public let vaultId: UUID
  public let suite: CipherSuite
  public let nonce: UInt32
  public let payloadCount: Int
  public let tag: Tag

  public init(vaultId: UUID, suite: CipherSuite, nonce: UInt32, payloadCount: Int, tag: Tag) {
    self.vaultId = vaultId
    self.suite = suite
    self.nonce = nonce
    self.payloadCount = payloadCount
    self.tag = tag
  }
}

extension EnvelopeReceipt: Sendable where Tag: Sendable {}

extension EnvelopeReceipt where Tag: Equatable {
  //@ verify
  //@ pure
  //@ ensures \result == (self.tag == expected)
  public func matchesTag(_ expected: Tag) -> Bool {
    return self.tag == expected
  }
}

//@ verify
//@ pure
//@ ensures role == .revoked ==> !\result
//@ ensures role == .owner ==> \result
//@ ensures (role == .viewer && action != .read) ==> !\result
public func isActionAllowed(role: EnvelopeRole, action: VaultAction) -> Bool {
  var allowed = false
  switch (role, action) {
  case (.owner, .read), (.owner, .seal), (.owner, .rotate), (.owner, .revoke):
    allowed = true
  case (.editor, .read):
    fallthrough
  case (.editor, .seal):
    allowed = true
  case (.viewer, .read):
    allowed = true
  default:
    break
  }
  return allowed
}

//@ verify
//@ pure
//@ ensures \result.count == roles.count
//@ ensures forall(i, (0 <= i && i < roles.count) ==> \result[i] == isActionAllowed(role: roles[i], action: action))
public func batchAuthorize(roles: [EnvelopeRole], action: VaultAction) -> [Bool] {
  return roles.map { isActionAllowed(role: $0, action: action) }
}
