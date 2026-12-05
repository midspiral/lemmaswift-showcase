import Foundation

public struct VaultKeyring: Equatable, Sendable {
  public var records: [UUID: KeyRecord] = [:]
  public var activeIds: Set<UUID> = []
  public var revokedIds: Set<UUID> = []
  public let nonceRange: ClosedRange<UInt32>

  //@ verify
  //@ pure
  //@ ensures \result == (nonceRange.lowerBound <= nonceRange.upperBound && activeIds.isDisjoint(with: revokedIds) && activeIds.isSubset(of: Set<UUID>(records.keys)) && revokedIds.isSubset(of: Set<UUID>(records.keys)))
  public var isValid: Bool {
    let allKeys: Set<UUID> = Set(records.keys)
    return nonceRange.lowerBound <= nonceRange.upperBound
      && activeIds.isDisjoint(with: revokedIds)
      && activeIds.isSubset(of: allKeys)
      && revokedIds.isSubset(of: allKeys)
  }

  //@ verify
  //@ ensures switch \result { case .some(let kr): kr.isValid && kr.records.isEmpty && kr.activeIds.isEmpty && kr.revokedIds.isEmpty && kr.nonceRange.lowerBound == minNonce && kr.nonceRange.upperBound == maxNonce; case .none: minNonce > maxNonce }
  public init?(minNonce: UInt32, maxNonce: UInt32) {
    guard minNonce <= maxNonce else {
      return nil
    }
    self.nonceRange = minNonce...maxNonce
  }

  //@ verify
  //@ requires isValid
  //@ requires records.count < 1_000_000 && activeIds.count < 1_000_000
  //@ requires createdAt.isNormalized
  //@ requires maxPayloadBytes >= 0 && maxPayloadBytes <= 65536
  //@ ensures isValid
  //@ ensures revokedIds == \old(self).revokedIds
  //@ ensures switch \result { case .success: !\old(self).revokedIds.contains(id); case .failure(let err): \old(self).revokedIds.contains(id) ==> err == .keyRevoked }
  //@ ensures switch \result { case .success: activeIds.contains(id) && !revokedIds.contains(id) && records[id] != nil; case .failure: self == \old(self) }
  public mutating func enroll(
    id: UUID,
    seed: UInt32,
    role: EnvelopeRole,
    label: String,
    createdAt: VaultTimestamp,
    ttlSeconds: UInt64,
    maxPayloadBytes: Int
  ) throws(VaultError) {
    if revokedIds.contains(id) {
      throw .keyRevoked
    }
    if activeIds.contains(id) || records[id] != nil {
      throw .keyAlreadyExists
    }
    guard let deadline = createdAt.deadlineSeconds(after: ttlSeconds) else {
      throw .deadlineOverflow
    }
    let rec = KeyRecord(
      keyId: id,
      seed: seed,
      role: role,
      label: label,
      createdAt: createdAt,
      expiresAtSeconds: deadline,
      maxPayloadBytes: maxPayloadBytes
    )
    records[id] = rec
    activeIds.insert(id)
  }

  //@ verify
  //@ requires isValid
  //@ requires records.count < 1_000_000 && revokedIds.count < 1_000_000 && ids.count < 1_000_000
  //@ ensures isValid
  //@ ensures records == \old(self).records
  //@ ensures \old(self).revokedIds.isSubset(of: revokedIds)
  //@ ensures activeIds.isDisjoint(with: revokedIds)
  //@ ensures forall(i, (0 <= i && i < ids.count) ==> !activeIds.contains(ids[i]))
  //@ ensures forall(i, (0 <= i && i < ids.count) ==> (records[ids[i]] != nil ==> revokedIds.contains(ids[i])))
  public mutating func revoke(ids: [UUID]) {
    var known: [UUID] = []
    for id in ids {
      //@ invariant known.count <= \index
      //@ invariant forall(k, (0 <= k && k < known.count) ==> records[known[k]] != nil)
      //@ invariant forall(k, (0 <= k && k < \index) ==> (records[ids[k]] != nil ==> known.contains(ids[k])))
      if records[id] != nil {
        known.append(id)
      }
    }
    revokedIds.formUnion(known)
    activeIds = activeIds.subtracting(revokedIds)
  }

  //@ verify
  //@ requires isValid
  //@ ensures nonceRange.contains(\result)
  public func mintNonce() -> UInt32 {
    return UInt32.random(in: nonceRange)
  }

  //@ verify
  //@ requires isValid
  //@ requires ids.count <= 1024
  //@ ensures \result >= 0
  //@ ensures \result <= ids.count * 65536
  public func totalActiveBudget(ids: [UUID], now: VaultTimestamp) -> Int {
    func clampBytes(_ n: Int) -> Int {
      if n < 0 {
        return 0
      }
      if n > 65536 {
        return 65536
      }
      return n
    }

    let activeRecords: [KeyRecord] = ids.compactMap { id in
      activeIds.contains(id) ? records[id] : nil
    }
    var total = 0
    for rec in activeRecords {
      //@ invariant 0 <= total && total <= \index * 65536
      if rec.isUnexpired(at: now) {
        let clamped = clampBytes(rec.maxPayloadBytes)
        total += clamped
      }
    }
    return total
  }

  //@ verify
  //@ ensures \result <= 65535
  public static func cappedBudgetSum(_ budgets: [UInt16]) -> UInt16 {
    let initial: UInt16 = 0
    let maxCap: UInt16 = 65535
    return budgets.reduce(initial) { acc, item in
      let sum = UInt32(acc) + UInt32(item)
      return sum > 65535 ? maxCap : UInt16(sum)
    }
  }

  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result.count <= candidates.count
  public func filterActive(candidates: [UUID]) -> [UUID] {
    return candidates.filter { activeIds.contains($0) }
  }

  //@ verify
  //@ pure
  //@ requires a.count <= 1024 && b.count <= 1024
  //@ ensures \result.count == a.count + b.count + 1
  //@ ensures a <= b ==> \result == a + ":" + b
  //@ ensures b < a ==> \result == b + ":" + a
  public static func canonicalPairFingerprint(_ a: String, _ b: String) -> String {
    if a <= b {
      return a + ":" + b
    }
    return b + ":" + a
  }
}
