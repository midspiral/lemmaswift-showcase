import Foundation

public struct VaultKeyring: Equatable, Sendable {
  public var records: [UUID: KeyRecord] = [:]
  public var activeIds: Set<UUID> = []
  public var revokedIds: Set<UUID> = []
  public let nonceRange: ClosedRange<UInt32>

  //@ contract Returns true if and only if nonceRange is non-empty, activeIds and revokedIds are disjoint, and both are subsets of records.keys.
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

  //@ contract Creates a valid empty VaultKeyring with nonceRange minNonce...maxNonce when minNonce <= maxNonce, or returns nil when minNonce > maxNonce.
  //@ verify
  //@ ensures switch \result { case .some(let kr): kr.isValid && kr.records.isEmpty && kr.activeIds.isEmpty && kr.revokedIds.isEmpty && kr.nonceRange.lowerBound == minNonce && kr.nonceRange.upperBound == maxNonce; case .none: minNonce > maxNonce }
  public init?(minNonce: UInt32, maxNonce: UInt32) {
    guard minNonce <= maxNonce else {
      return nil
    }
    self.nonceRange = minNonce...maxNonce
  }

  //@ contract Enrolls a new key into a valid keyring, preserving validity and revokedIds; on success stores the record with all provided fields and activates id (leaving existing record keys in place); rejects revoked IDs with keyRevoked, duplicate IDs with keyAlreadyExists, and deadline overflow with deadlineOverflow without modifying state.
  //@ verify
  //@ requires isValid
  //@ requires records.count < 1_000_000 && activeIds.count < 1_000_000
  //@ requires createdAt.isNormalized
  //@ requires maxPayloadBytes >= 0 && maxPayloadBytes <= 65536
  //@ ensures isValid
  //@ ensures revokedIds == \old(self).revokedIds
  //@ ensures switch \result { case .success: !\old(self).revokedIds.contains(id) && !\old(self).activeIds.contains(id) && \old(self).records[id] == nil && createdAt.deadlineSeconds(after: ttlSeconds) != nil; case .failure(let err): (\old(self).revokedIds.contains(id) && err == .keyRevoked) || (!\old(self).revokedIds.contains(id) && (\old(self).activeIds.contains(id) || \old(self).records[id] != nil) && err == .keyAlreadyExists) || (!\old(self).revokedIds.contains(id) && !\old(self).activeIds.contains(id) && \old(self).records[id] == nil && createdAt.deadlineSeconds(after: ttlSeconds) == nil && err == .deadlineOverflow) }
  //@ ensures switch \result { case .success: activeIds == \old(self).activeIds.union([id]) && !revokedIds.contains(id) && records[id] != nil && records[id]!.keyId == id && records[id]!.seed == seed && records[id]!.role == role && records[id]!.label == label && records[id]!.createdAt == createdAt && records[id]!.expiresAtSeconds == createdAt.deadlineSeconds(after: ttlSeconds)! && records[id]!.maxPayloadBytes == maxPayloadBytes && Set<UUID>(records.keys) == Set<UUID>(\old(self).records.keys).union([id]); case .failure: self == \old(self) }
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

  //@ contract Permanently revokes exactly the known IDs in ids on a valid keyring, preserving validity, records, and all unrequested keys' active/revoked status while removing specified IDs from activeIds and adding known ones to revokedIds.
  //@ verify
  //@ requires isValid
  //@ requires records.count < 1_000_000 && revokedIds.count < 1_000_000 && ids.count < 1_000_000
  //@ ensures isValid
  //@ ensures records == \old(self).records
  //@ ensures revokedIds == \old(self).revokedIds.union(Set<UUID>(ids).intersection(Set<UUID>(records.keys)))
  //@ ensures activeIds == \old(self).activeIds.subtracting(Set<UUID>(ids))
  //@ ensures \old(self).revokedIds.isSubset(of: revokedIds)
  //@ ensures activeIds.isDisjoint(with: revokedIds)
  //@ ensures forall(i, (0 <= i && i < ids.count) ==> !activeIds.contains(ids[i]))
  //@ ensures forall(i, (0 <= i && i < ids.count) ==> (records[ids[i]] != nil ==> revokedIds.contains(ids[i])))
  public mutating func revoke(ids: [UUID]) {
    var known: [UUID] = []
    for id in ids {
      //@ invariant known.count <= \index
      //@ invariant forall(k, (0 <= k && k < known.count) ==> (records[known[k]] != nil && ids.contains(known[k])))
      //@ invariant forall(k, (0 <= k && k < \index) ==> (records[ids[k]] != nil ==> known.contains(ids[k])))
      if records[id] != nil {
        known.append(id)
      }
    }
    revokedIds.formUnion(known)
    activeIds = activeIds.subtracting(revokedIds)
  }

  //@ contract Range-bound contract for mintNonce: returns a UInt32 nonce within nonceRange for a valid keyring (randomness is not proven formally).
  //@ verify
  //@ requires isValid
  //@ ensures nonceRange.contains(\result)
  public func mintNonce() -> UInt32 {
    return UInt32.random(in: nonceRange)
  }

  //@ contract Bounds contract for totalActiveBudget: on a valid keyring with at most 1024 ids, returns a non-negative integer bounded above by ids.count * 65536.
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
  //@ pure
  //@ decreases budgets.count
  public static func saturatingSum(_ budgets: [UInt16]) -> UInt16 {
    if budgets.isEmpty { return 0 }
    let rest = saturatingSum(Array(budgets.dropFirst()))
    let sum = UInt32(budgets[0]) + UInt32(rest)
    return sum > 65535 ? 65535 : UInt16(sum)
  }

  //@ contract Computes the exact saturating UInt16 sum of budgets capped at 65535, matching saturatingSum(budgets).
  //@ verify
  //@ ensures \result == VaultKeyring.saturatingSum(budgets)
  public static func cappedBudgetSum(_ budgets: [UInt16]) -> UInt16 {
    var acc: UInt16 = 0
    var i = 0
    //@ assert Array(budgets[0..<budgets.count]) == budgets
    while i < budgets.count {
      //@ invariant 0 <= i && i <= budgets.count
      //@ invariant (UInt32(acc) + UInt32(VaultKeyring.saturatingSum(Array(budgets[i..<budgets.count]))) > 65535 ? 65535 : UInt16(UInt32(acc) + UInt32(VaultKeyring.saturatingSum(Array(budgets[i..<budgets.count]))))) == VaultKeyring.saturatingSum(budgets)
      //@ decreases budgets.count - i
      let sum = UInt32(acc) + UInt32(budgets[i])
      acc = sum > 65535 ? 65535 : UInt16(sum)
      i += 1
    }
    return acc
  }

  //@ contract Filters candidates to exactly those elements present in activeIds (matching candidates.filter { activeIds.contains($0) }), with count <= candidates.count.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result == candidates.filter { activeIds.contains($0) }
  //@ ensures \result.count <= candidates.count
  public func filterActive(candidates: [UUID]) -> [UUID] {
    return candidates.filter { activeIds.contains($0) }
  }

  //@ contract Returns an order-independent colon-joined fingerprint of two strings (each length <= 1024), putting the lexicographically smaller string first.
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
