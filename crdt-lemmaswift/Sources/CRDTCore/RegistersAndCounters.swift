// State-based CRDT registers and counters:
// - LWWRegister<Value>: generic Last-Write-Wins Register
// - LWWBool: unconditionally-commutative Last-Write-Wins Boolean (true breaks ties)
// - GCounter & PNCounter: distributed grow-only and positive-negative counters

public struct LWWRegister<Value: Equatable>: Equatable {
  public let value: Value
  public let timestamp: Timestamp

  public init(value: Value, timestamp: Timestamp) {
    self.value = value
    self.timestamp = timestamp
  }

  //@ verify
  //@ pure
  public func updated(to newValue: Value, at newTimestamp: Timestamp) -> LWWRegister<Value> {
    if timestamp.isBefore(newTimestamp) {
      return LWWRegister(value: newValue, timestamp: newTimestamp)
    }
    return self
  }

  //@ verify
  //@ pure
  public func merge(with other: LWWRegister<Value>) -> LWWRegister<Value> {
    if timestamp.isBefore(other.timestamp) {
      return other
    }
    return self
  }
}

extension LWWRegister: Codable where Value: Codable {}
extension LWWRegister: Hashable where Value: Hashable {}
extension LWWRegister: Sendable where Value: Sendable {}

public struct LWWBool: Codable, Equatable, Hashable, Sendable {
  public let value: Bool
  public let timestamp: Timestamp

  public init(value: Bool, timestamp: Timestamp) {
    self.value = value
    self.timestamp = timestamp
  }

  // Deterministic tie-break (true wins on equal timestamps) makes merge
  // unconditionally commutative, associative, and idempotent.
  //@ verify
  //@ pure
  public func merge(with other: LWWBool) -> LWWBool {
    if timestamp.isBefore(other.timestamp) {
      return other
    } else if other.timestamp.isBefore(timestamp) {
      return self
    } else {
      return LWWBool(value: value || other.value, timestamp: timestamp)
    }
  }
}

public struct GCounter: Codable, Equatable, Hashable, Sendable {
  public let counts: Dictionary<Int, Int>

  public init(counts: Dictionary<Int, Int>) {
    self.counts = counts
  }

  //@ verify
  //@ pure
  public static var zero: GCounter {
    GCounter(counts: [:])
  }

  //@ verify
  //@ pure
  public func count(for replicaId: Int) -> Int {
    counts[replicaId] ?? 0
  }

  //@ contract Increments the counter for replicaId by a non-negative delta, leaving all other replicas' counts unchanged.
  //@ verify
  //@ pure
  //@ requires delta >= 0
  //@ ensures \result.count(for: replicaId) == count(for: replicaId) + delta
  //@ ensures forall(r: int, r != replicaId ==> \result.count(for: r) == count(for: r))
  public func increment(replicaId: Int, by delta: Int) -> GCounter {
    var updated = counts
    let current = counts[replicaId] ?? 0
    updated[replicaId] = current + delta
    return GCounter(counts: updated)
  }

  //@ verify
  //@ pure
  public func merge(with other: GCounter) -> GCounter {
    GCounter(counts: counts.merging(other.counts) { a, b in a >= b ? a : b })
  }
}

public struct PNCounter: Codable, Equatable, Hashable, Sendable {
  public let positive: GCounter
  public let negative: GCounter

  public init(positive: GCounter, negative: GCounter) {
    self.positive = positive
    self.negative = negative
  }

  //@ verify
  //@ pure
  public static var zero: PNCounter {
    PNCounter(positive: GCounter.zero, negative: GCounter.zero)
  }

  //@ verify
  //@ pure
  //@ requires delta >= 0
  public func increment(replicaId: Int, by delta: Int) -> PNCounter {
    PNCounter(positive: positive.increment(replicaId: replicaId, by: delta), negative: negative)
  }

  //@ verify
  //@ pure
  //@ requires delta >= 0
  public func decrement(replicaId: Int, by delta: Int) -> PNCounter {
    PNCounter(positive: positive, negative: negative.increment(replicaId: replicaId, by: delta))
  }

  //@ verify
  //@ pure
  public func merge(with other: PNCounter) -> PNCounter {
    PNCounter(
      positive: positive.merge(with: other.positive),
      negative: negative.merge(with: other.negative)
    )
  }
}
