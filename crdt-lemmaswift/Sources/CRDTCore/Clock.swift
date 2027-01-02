// Lamport logical clock with deterministic replica tie-breaking.

public struct Timestamp: Codable, Equatable, Hashable, Sendable {
  public let logical: Int
  public let replicaId: Int

  public init(logical: Int, replicaId: Int) {
    self.logical = logical
    self.replicaId = replicaId
  }

  //@ verify
  //@ pure
  public var isValid: Bool {
    logical >= 0 && replicaId >= 0
  }

  //@ verify
  //@ pure
  public func isBefore(_ other: Timestamp) -> Bool {
    logical < other.logical || (logical == other.logical && replicaId < other.replicaId)
  }

  //@ contract Given a valid timestamp and non-negative replicaId, returns a valid next Lamport timestamp strictly after self with logical == logical + 1 and the given replicaId.
  //@ verify
  //@ pure
  //@ requires isValid && replicaId >= 0
  //@ ensures \result.isValid
  //@ ensures isBefore(\result)
  //@ ensures \result.logical == logical + 1
  //@ ensures \result.replicaId == replicaId
  public func next(for replicaId: Int) -> Timestamp {
    Timestamp(logical: logical + 1, replicaId: replicaId)
  }

  //@ verify
  //@ pure
  public func join(_ other: Timestamp) -> Timestamp {
    if isBefore(other) {
      return other
    }
    return self
  }
}
