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
  //@ contract Returns true if and only if both available and held are in 0...1_000_000_000_000.
  //@ verify
  //@ pure
  //@ ensures \result == (available >= 0 && held >= 0 && available <= 1_000_000_000_000 && held <= 1_000_000_000_000)
  public var isValid: Bool {
    available >= 0
      && held >= 0
      && available <= 1_000_000_000_000
      && held <= 1_000_000_000_000
  }

  //@ contract For a valid account, returns available + held in 0...2_000_000_000_000.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result == available + held && \result >= 0 && \result <= 2_000_000_000_000
  public var totalBalance: Int {
    available + held
  }
}

public struct Ledger: Codable, Equatable, Hashable, Sendable {
  public let accounts: [Account]

  public init(accounts: [Account]) {
    self.accounts = accounts
  }

  //@ contract Returns true if and only if accounts.count <= 10_000 and every account is valid.
  //@ verify
  //@ pure
  //@ ensures \result == (accounts.count <= 10_000 && accounts.allSatisfy { $0.isValid })
  public var isValid: Bool {
    accounts.count <= 10_000 && accounts.allSatisfy { $0.isValid }
  }

  // Atomic transfer between two distinct accounts.
  //@ contract On a valid ledger with valid indices from and to, preserves validity, account count, and pairwise totalBalance: returns self unchanged if from == to, amount <= 0, amount > accounts[from].available, or accounts[to].available + amount > 1_000_000_000_000; otherwise debits accounts[from].available by amount and credits accounts[to].available by amount, leaving held/id/owner and all other accounts unchanged.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ requires 0 <= from && from < accounts.count && 0 <= to && to < accounts.count
  //@ ensures \result.isValid && \result.accounts.count == accounts.count
  //@ ensures (from == to || amount <= 0 || amount > accounts[from].available || amount > 1_000_000_000_000 - accounts[to].available) ==> \result == self
  //@ ensures (from != to && amount > 0 && amount <= accounts[from].available && amount <= 1_000_000_000_000 - accounts[to].available) ==> (\result.accounts[from].id == accounts[from].id && \result.accounts[from].owner == accounts[from].owner && \result.accounts[from].available == accounts[from].available - amount && \result.accounts[from].held == accounts[from].held && \result.accounts[to].id == accounts[to].id && \result.accounts[to].owner == accounts[to].owner && \result.accounts[to].available == accounts[to].available + amount && \result.accounts[to].held == accounts[to].held && \result.accounts[from].totalBalance + \result.accounts[to].totalBalance == accounts[from].totalBalance + accounts[to].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != from && k != to ==> \result.accounts[k] == accounts[k]))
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
  //@ contract On a valid ledger with valid accountIndex, preserves validity, account count, and account totalBalance: returns self unchanged if amount <= 0, amount > available, or held + amount > 1_000_000_000_000; otherwise moves amount from available to held on accounts[accountIndex] leaving id/owner and all other accounts unchanged.
  //@ verify
  //@ pure
  //@ requires isValid && 0 <= accountIndex && accountIndex < accounts.count
  //@ ensures \result.isValid && \result.accounts.count == accounts.count
  //@ ensures (amount <= 0 || amount > accounts[accountIndex].available || amount > 1_000_000_000_000 - accounts[accountIndex].held) ==> \result == self
  //@ ensures (amount > 0 && amount <= accounts[accountIndex].available && amount <= 1_000_000_000_000 - accounts[accountIndex].held) ==> (\result.accounts[accountIndex].id == accounts[accountIndex].id && \result.accounts[accountIndex].owner == accounts[accountIndex].owner && \result.accounts[accountIndex].available == accounts[accountIndex].available - amount && \result.accounts[accountIndex].held == accounts[accountIndex].held + amount && \result.accounts[accountIndex].totalBalance == accounts[accountIndex].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != accountIndex ==> \result.accounts[k] == accounts[k]))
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
  //@ contract On a valid ledger with valid accountIndex, preserves validity, account count, and account totalBalance: returns self unchanged if amount <= 0, amount > held, or available + amount > 1_000_000_000_000; otherwise moves amount from held to available on accounts[accountIndex] leaving id/owner and all other accounts unchanged.
  //@ verify
  //@ pure
  //@ requires isValid && 0 <= accountIndex && accountIndex < accounts.count
  //@ ensures \result.isValid && \result.accounts.count == accounts.count
  //@ ensures (amount <= 0 || amount > accounts[accountIndex].held || amount > 1_000_000_000_000 - accounts[accountIndex].available) ==> \result == self
  //@ ensures (amount > 0 && amount <= accounts[accountIndex].held && amount <= 1_000_000_000_000 - accounts[accountIndex].available) ==> (\result.accounts[accountIndex].id == accounts[accountIndex].id && \result.accounts[accountIndex].owner == accounts[accountIndex].owner && \result.accounts[accountIndex].available == accounts[accountIndex].available + amount && \result.accounts[accountIndex].held == accounts[accountIndex].held - amount && \result.accounts[accountIndex].totalBalance == accounts[accountIndex].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != accountIndex ==> \result.accounts[k] == accounts[k]))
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
  //@ contract On a valid ledger with valid indices from and to, preserves validity, account count, and pairwise totalBalance: returns self unchanged if from == to, amount <= 0, amount > accounts[from].held, or accounts[to].available + amount > 1_000_000_000_000; otherwise moves amount from accounts[from].held to accounts[to].available leaving all other fields and accounts unchanged.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ requires 0 <= from && from < accounts.count && 0 <= to && to < accounts.count
  //@ ensures \result.isValid && \result.accounts.count == accounts.count
  //@ ensures (from == to || amount <= 0 || amount > accounts[from].held || amount > 1_000_000_000_000 - accounts[to].available) ==> \result == self
  //@ ensures (from != to && amount > 0 && amount <= accounts[from].held && amount <= 1_000_000_000_000 - accounts[to].available) ==> (\result.accounts[from].id == accounts[from].id && \result.accounts[from].owner == accounts[from].owner && \result.accounts[from].available == accounts[from].available && \result.accounts[from].held == accounts[from].held - amount && \result.accounts[to].id == accounts[to].id && \result.accounts[to].owner == accounts[to].owner && \result.accounts[to].available == accounts[to].available + amount && \result.accounts[to].held == accounts[to].held && \result.accounts[from].totalBalance + \result.accounts[to].totalBalance == accounts[from].totalBalance + accounts[to].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != from && k != to ==> \result.accounts[k] == accounts[k]))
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
  //@ contract On a valid ledger with valid indices from, toA, toB, preserves validity, account count, and 3-account totalBalance: returns self unchanged if any indices coincide, either amount <= 0, from lacks available funds, or either destination would exceed 1_000_000_000_000; otherwise debits from by amountA + amountB and credits toA by amountA and toB by amountB leaving all other fields and accounts unchanged.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ requires 0 <= from && from < accounts.count
  //@ requires 0 <= toA && toA < accounts.count && 0 <= toB && toB < accounts.count
  //@ ensures \result.isValid && \result.accounts.count == accounts.count
  //@ ensures (from == toA || from == toB || toA == toB || amountA <= 0 || amountB <= 0 || amountA > accounts[from].available || amountB > accounts[from].available - amountA || amountA > 1_000_000_000_000 - accounts[toA].available || amountB > 1_000_000_000_000 - accounts[toB].available) ==> \result == self
  //@ ensures (from != toA && from != toB && toA != toB && amountA > 0 && amountB > 0 && amountA <= accounts[from].available && amountB <= accounts[from].available - amountA && amountA <= 1_000_000_000_000 - accounts[toA].available && amountB <= 1_000_000_000_000 - accounts[toB].available) ==> (\result.accounts[from].id == accounts[from].id && \result.accounts[from].owner == accounts[from].owner && \result.accounts[from].available == accounts[from].available - amountA - amountB && \result.accounts[from].held == accounts[from].held && \result.accounts[toA].id == accounts[toA].id && \result.accounts[toA].owner == accounts[toA].owner && \result.accounts[toA].available == accounts[toA].available + amountA && \result.accounts[toA].held == accounts[toA].held && \result.accounts[toB].id == accounts[toB].id && \result.accounts[toB].owner == accounts[toB].owner && \result.accounts[toB].available == accounts[toB].available + amountB && \result.accounts[toB].held == accounts[toB].held && \result.accounts[from].totalBalance + \result.accounts[toA].totalBalance + \result.accounts[toB].totalBalance == accounts[from].totalBalance + accounts[toA].totalBalance + accounts[toB].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != from && k != toA && k != toB ==> \result.accounts[k] == accounts[k]))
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
