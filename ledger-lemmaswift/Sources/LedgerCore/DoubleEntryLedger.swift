// Overflow-Checked Double-Entry Financial Ledger (swiftChecked 64-bit Int).
// Every operation preserves exact global value conservation, non-negative balances,
// and 64-bit signed integer overflow freedom.

public struct Account: Codable, Equatable, Hashable, Sendable {
  public let id: Int
  public let owner: String
  public let available: Int
  public let held: Int

  public init(id: Int, owner: String, available: Int, held: Int) {
    self.id = id
    self.owner = owner
    self.available = available
    self.held = held
  }

  // Max per-account balance cap ($10B in cents) guarantees overflow-free arithmetic in Int64.
  //@ verify
  //@ pure
  public var isValid: Bool {
    available >= 0
      && held >= 0
      && available <= 1_000_000_000_000
      && held <= 1_000_000_000_000
  }

  //@ verify
  //@ pure
  //@ requires isValid
  public var totalBalance: Int {
    available + held
  }
}

public struct Ledger: Codable, Equatable, Hashable, Sendable {
  public let accounts: [Account]

  public init(accounts: [Account]) {
    self.accounts = accounts
  }

  //@ verify
  //@ pure
  public var isValid: Bool {
    accounts.count <= 10_000 && accounts.allSatisfy { $0.isValid }
  }

  // Atomic transfer between two distinct accounts.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ requires 0 <= from && from < accounts.count && 0 <= to && to < accounts.count
  public func transfer(from: Int, to: Int, amount: Int) -> Ledger {
    if from == to || amount <= 0 {
      return self
    }
    let src = accounts[from]
    let dst = accounts[to]
    if amount > src.available {
      return self
    }
    if amount > 1_000_000_000_000 - dst.available {
      return self
    }
    var updated = accounts
    updated[from] = Account(id: src.id, owner: src.owner, available: src.available - amount, held: src.held)
    updated[to] = Account(id: dst.id, owner: dst.owner, available: dst.available + amount, held: dst.held)
    return Ledger(accounts: updated)
  }

  // Place an escrow hold (moves funds from available -> held within one account).
  //@ verify
  //@ pure
  //@ requires isValid && 0 <= accountIndex && accountIndex < accounts.count
  public func placeHold(accountIndex: Int, amount: Int) -> Ledger {
    let acc = accounts[accountIndex]
    if amount <= 0 || amount > acc.available || amount > 1_000_000_000_000 - acc.held {
      return self
    }
    var updated = accounts
    updated[accountIndex] = Account(id: acc.id, owner: acc.owner, available: acc.available - amount, held: acc.held + amount)
    return Ledger(accounts: updated)
  }

  // Release an escrow hold (moves funds from held -> available within one account).
  //@ verify
  //@ pure
  //@ requires isValid && 0 <= accountIndex && accountIndex < accounts.count
  public func releaseHold(accountIndex: Int, amount: Int) -> Ledger {
    let acc = accounts[accountIndex]
    if amount <= 0 || amount > acc.held || amount > 1_000_000_000_000 - acc.available {
      return self
    }
    var updated = accounts
    updated[accountIndex] = Account(id: acc.id, owner: acc.owner, available: acc.available + amount, held: acc.held - amount)
    return Ledger(accounts: updated)
  }

  // Settle escrowed funds from buyer's held balance to seller's available balance.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ requires 0 <= from && from < accounts.count && 0 <= to && to < accounts.count
  public func settleHeld(from: Int, to: Int, amount: Int) -> Ledger {
    if from == to || amount <= 0 {
      return self
    }
    let src = accounts[from]
    let dst = accounts[to]
    if amount > src.held || amount > 1_000_000_000_000 - dst.available {
      return self
    }
    var updated = accounts
    updated[from] = Account(id: src.id, owner: src.owner, available: src.available, held: src.held - amount)
    updated[to] = Account(id: dst.id, owner: dst.owner, available: dst.available + amount, held: dst.held)
    return Ledger(accounts: updated)
  }

  // Atomic multi-leg split payment (e.g., buyer -> seller + exchange fee).
  //@ verify
  //@ pure
  //@ requires isValid
  //@ requires 0 <= from && from < accounts.count
  //@ requires 0 <= toA && toA < accounts.count && 0 <= toB && toB < accounts.count
  public func splitPayment(
    from: Int,
    toA: Int,
    amountA: Int,
    toB: Int,
    amountB: Int
  ) -> Ledger {
    if from == toA || from == toB || toA == toB || amountA <= 0 || amountB <= 0 {
      return self
    }
    let src = accounts[from]
    let dstA = accounts[toA]
    let dstB = accounts[toB]
    if amountA > src.available || amountB > src.available - amountA {
      return self
    }
    if amountA > 1_000_000_000_000 - dstA.available || amountB > 1_000_000_000_000 - dstB.available {
      return self
    }
    var updated = accounts
    updated[from] = Account(
      id: src.id,
      owner: src.owner,
      available: src.available - amountA - amountB,
      held: src.held
    )
    updated[toA] = Account(id: dstA.id, owner: dstA.owner, available: dstA.available + amountA, held: dstA.held)
    updated[toB] = Account(id: dstB.id, owner: dstB.owner, available: dstB.available + amountB, held: dstB.held)
    return Ledger(accounts: updated)
  }
}
