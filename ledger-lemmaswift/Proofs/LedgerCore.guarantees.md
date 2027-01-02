# Guarantees: LedgerCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **13** verified contracts: 13 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `Account.isValid` | Returns true if and only if both available and held are in 0...1_000_000_000_000. | ✅ confirmed |
| `Account.totalBalance` | For a valid account, returns available + held in 0...2_000_000_000_000. | ✅ confirmed |
| `Ledger.isValid` | Returns true if and only if accounts.count <= 10_000 and every account is valid. | ✅ confirmed |
| `Ledger.transfer` | On a valid ledger with valid indices from and to, preserves validity, account count, and pairwise totalBalance: returns self unchanged if from == to, amount <= 0, amount > accounts[from].available, or accounts[to].available + amount > 1_000_000_000_000; otherwise debits accounts[from].available by amount and credits accounts[to].available by amount, leaving held/id/owner and all other accounts unchanged. | ✅ confirmed |
| `Ledger.placeHold` | On a valid ledger with valid accountIndex, preserves validity, account count, and account totalBalance: returns self unchanged if amount <= 0, amount > available, or held + amount > 1_000_000_000_000; otherwise moves amount from available to held on accounts[accountIndex] leaving id/owner and all other accounts unchanged. | ✅ confirmed |
| `Ledger.releaseHold` | On a valid ledger with valid accountIndex, preserves validity, account count, and account totalBalance: returns self unchanged if amount <= 0, amount > held, or available + amount > 1_000_000_000_000; otherwise moves amount from held to available on accounts[accountIndex] leaving id/owner and all other accounts unchanged. | ✅ confirmed |
| `Ledger.settleHeld` | On a valid ledger with valid indices from and to, preserves validity, account count, and pairwise totalBalance: returns self unchanged if from == to, amount <= 0, amount > accounts[from].held, or accounts[to].available + amount > 1_000_000_000_000; otherwise moves amount from accounts[from].held to accounts[to].available leaving all other fields and accounts unchanged. | ✅ confirmed |
| `Ledger.splitPayment` | On a valid ledger with valid indices from, toA, toB, preserves validity, account count, and 3-account totalBalance: returns self unchanged if any indices coincide, either amount <= 0, from lacks available funds, or either destination would exceed 1_000_000_000_000; otherwise debits from by amountA + amountB and credits toA by amountA and toB by amountB leaving all other fields and accounts unchanged. | ✅ confirmed |
| `LimitOrder.isValid` | Returns true if and only if price and quantity are in 1...1_000_000 and timestamp >= 0. | ✅ confirmed |
| `LimitOrder.notional` | For a valid order with price * quantity <= 1_000_000_000_000, returns price * quantity in 1...1_000_000_000_000. | ✅ confirmed |
| `bidPrecedes` | Returns true if and only if bid a has strictly higher price than b, or equal price with earlier-or-equal timestamp. | ✅ confirmed |
| `askPrecedes` | Returns true if and only if ask a has strictly lower price than b, or equal price with earlier-or-equal timestamp. | ✅ confirmed |
| `OrderBook.empty` | Returns an empty OrderBook with no bids, asks, or trades. | ✅ confirmed |

## Confirmed Guarantees

**Returns true if and only if both available and held are in 0...1_000_000_000_000.** — `Account.isValid`
```swift
public var isValid: Bool
  ensures \result == (available >= 0 && held >= 0 && available <= 1_000_000_000_000 && held <= 1_000_000_000_000)
```
- Back-translation: isValid is true exactly when the account's available and held amounts are each between 0 and 1,000,000,000,000 inclusive. Each field is bounded separately. The contract does not bound their sum by 1,000,000,000,000 and says nothing about id or owner.

**For a valid account, returns available + held in 0...2_000_000_000_000.** — `Account.totalBalance`
```swift
public var totalBalance: Int
  requires isValid
  ensures \result == available + held && \result >= 0 && \result <= 2_000_000_000_000
```
- Back-translation: For a valid account, totalBalance equals available plus held, and lies between 0 and 2,000,000,000,000 inclusive. The two bounds follow arithmetically from the validity precondition once the result equals available + held.

**Returns true if and only if accounts.count <= 10_000 and every account is valid.** — `Ledger.isValid`
```swift
public var isValid: Bool
  ensures \result == (accounts.count <= 10_000 && accounts.allSatisfy { $0.isValid })
```
- Back-translation: isValid is true exactly when the ledger has at most 10,000 accounts and every account is individually valid. An empty ledger is therefore valid. The definition does not require account ids to be unique and puts no bound on the sum of balances across accounts.

**On a valid ledger with valid indices from and to, preserves validity, account count, and pairwise totalBalance: returns self unchanged if from == to, amount <= 0, amount > accounts[from].available, or accounts[to].available + amount > 1_000_000_000_000; otherwise debits accounts[from].available by amount and credits accounts[to].available by amount, leaving held/id/owner and all other accounts unchanged.** — `Ledger.transfer`
```swift
public func transfer(from: Int, to: Int, amount: Int) -> Ledger
  requires isValid
  requires 0 <= from && from < accounts.count && 0 <= to && to < accounts.count
  ensures \result.isValid && \result.accounts.count == accounts.count
  ensures (from == to || amount <= 0 || amount > accounts[from].available || amount > 1_000_000_000_000 - accounts[to].available) ==> \result == self
  ensures (from != to && amount > 0 && amount <= accounts[from].available && amount <= 1_000_000_000_000 - accounts[to].available) ==> (\result.accounts[from].id == accounts[from].id && \result.accounts[from].owner == accounts[from].owner && \result.accounts[from].available == accounts[from].available - amount && \result.accounts[from].held == accounts[from].held && \result.accounts[to].id == accounts[to].id && \result.accounts[to].owner == accounts[to].owner && \result.accounts[to].available == accounts[to].available + amount && \result.accounts[to].held == accounts[to].held && \result.accounts[from].totalBalance + \result.accounts[to].totalBalance == accounts[from].totalBalance + accounts[to].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != from && k != to ==> \result.accounts[k] == accounts[k]))
```
- Back-translation: Given a valid ledger and two in-range indices, transfer returns a valid ledger with the same number of accounts. If from equals to, or amount is not positive, or amount exceeds the source's available balance, or amount exceeds the destination's remaining room under 10^12 available, the returned ledger equals the original. Otherwise the source's available balance drops by amount and the destination's rises by amount. Both accounts keep their id, owner and held amount, the sum of their total balances is unchanged, and every other account is identical. The two cases are complementary, so every allowed input is covered. The contract reports no separate success or failure indicator.

**On a valid ledger with valid accountIndex, preserves validity, account count, and account totalBalance: returns self unchanged if amount <= 0, amount > available, or held + amount > 1_000_000_000_000; otherwise moves amount from available to held on accounts[accountIndex] leaving id/owner and all other accounts unchanged.** — `Ledger.placeHold`
```swift
public func placeHold(accountIndex: Int, amount: Int) -> Ledger
  requires isValid && 0 <= accountIndex && accountIndex < accounts.count
  ensures \result.isValid && \result.accounts.count == accounts.count
  ensures (amount <= 0 || amount > accounts[accountIndex].available || amount > 1_000_000_000_000 - accounts[accountIndex].held) ==> \result == self
  ensures (amount > 0 && amount <= accounts[accountIndex].available && amount <= 1_000_000_000_000 - accounts[accountIndex].held) ==> (\result.accounts[accountIndex].id == accounts[accountIndex].id && \result.accounts[accountIndex].owner == accounts[accountIndex].owner && \result.accounts[accountIndex].available == accounts[accountIndex].available - amount && \result.accounts[accountIndex].held == accounts[accountIndex].held + amount && \result.accounts[accountIndex].totalBalance == accounts[accountIndex].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != accountIndex ==> \result.accounts[k] == accounts[k]))
```
- Back-translation: Given a valid ledger and an in-range index, placeHold returns a valid ledger with the same number of accounts. If amount is not positive, exceeds the account's available balance, or would push held above 10^12, the ledger is returned unchanged. Otherwise amount moves from that account's available to its held. Its id, owner and total balance are unchanged, and all other accounts are identical.

**On a valid ledger with valid accountIndex, preserves validity, account count, and account totalBalance: returns self unchanged if amount <= 0, amount > held, or available + amount > 1_000_000_000_000; otherwise moves amount from held to available on accounts[accountIndex] leaving id/owner and all other accounts unchanged.** — `Ledger.releaseHold`
```swift
public func releaseHold(accountIndex: Int, amount: Int) -> Ledger
  requires isValid && 0 <= accountIndex && accountIndex < accounts.count
  ensures \result.isValid && \result.accounts.count == accounts.count
  ensures (amount <= 0 || amount > accounts[accountIndex].held || amount > 1_000_000_000_000 - accounts[accountIndex].available) ==> \result == self
  ensures (amount > 0 && amount <= accounts[accountIndex].held && amount <= 1_000_000_000_000 - accounts[accountIndex].available) ==> (\result.accounts[accountIndex].id == accounts[accountIndex].id && \result.accounts[accountIndex].owner == accounts[accountIndex].owner && \result.accounts[accountIndex].available == accounts[accountIndex].available + amount && \result.accounts[accountIndex].held == accounts[accountIndex].held - amount && \result.accounts[accountIndex].totalBalance == accounts[accountIndex].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != accountIndex ==> \result.accounts[k] == accounts[k]))
```
- Back-translation: Given a valid ledger and an in-range index, releaseHold returns a valid ledger with the same number of accounts. If amount is not positive, exceeds the account's held amount, or would push available above 10^12, the ledger is returned unchanged. Otherwise amount moves from that account's held to its available. Its id, owner and total balance are unchanged, and all other accounts are identical.

**On a valid ledger with valid indices from and to, preserves validity, account count, and pairwise totalBalance: returns self unchanged if from == to, amount <= 0, amount > accounts[from].held, or accounts[to].available + amount > 1_000_000_000_000; otherwise moves amount from accounts[from].held to accounts[to].available leaving all other fields and accounts unchanged.** — `Ledger.settleHeld`
```swift
public func settleHeld(from: Int, to: Int, amount: Int) -> Ledger
  requires isValid
  requires 0 <= from && from < accounts.count && 0 <= to && to < accounts.count
  ensures \result.isValid && \result.accounts.count == accounts.count
  ensures (from == to || amount <= 0 || amount > accounts[from].held || amount > 1_000_000_000_000 - accounts[to].available) ==> \result == self
  ensures (from != to && amount > 0 && amount <= accounts[from].held && amount <= 1_000_000_000_000 - accounts[to].available) ==> (\result.accounts[from].id == accounts[from].id && \result.accounts[from].owner == accounts[from].owner && \result.accounts[from].available == accounts[from].available && \result.accounts[from].held == accounts[from].held - amount && \result.accounts[to].id == accounts[to].id && \result.accounts[to].owner == accounts[to].owner && \result.accounts[to].available == accounts[to].available + amount && \result.accounts[to].held == accounts[to].held && \result.accounts[from].totalBalance + \result.accounts[to].totalBalance == accounts[from].totalBalance + accounts[to].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != from && k != to ==> \result.accounts[k] == accounts[k]))
```
- Back-translation: Given a valid ledger and two in-range indices, settleHeld returns a valid ledger with the same number of accounts. If from equals to, or amount is not positive, or amount exceeds the source's held amount, or it would push the destination's available above 10^12, nothing changes. Otherwise the source's held drops by amount and the destination's available rises by amount. The source's available, the destination's held, and both ids and owners are unchanged. The sum of the two total balances is conserved and all other accounts are identical. Because from == to returns the ledger unchanged, this function cannot settle an account's held funds into its own available balance.

**On a valid ledger with valid indices from, toA, toB, preserves validity, account count, and 3-account totalBalance: returns self unchanged if any indices coincide, either amount <= 0, from lacks available funds, or either destination would exceed 1_000_000_000_000; otherwise debits from by amountA + amountB and credits toA by amountA and toB by amountB leaving all other fields and accounts unchanged.** — `Ledger.splitPayment`
```swift
public func splitPayment(
    from: Int,
    toA: Int,
    amountA: Int,
    toB: Int,
    amountB: Int
  ) -> Ledger
  requires isValid
  requires 0 <= from && from < accounts.count
  requires 0 <= toA && toA < accounts.count && 0 <= toB && toB < accounts.count
  ensures \result.isValid && \result.accounts.count == accounts.count
  ensures (from == toA || from == toB || toA == toB || amountA <= 0 || amountB <= 0 || amountA > accounts[from].available || amountB > accounts[from].available - amountA || amountA > 1_000_000_000_000 - accounts[toA].available || amountB > 1_000_000_000_000 - accounts[toB].available) ==> \result == self
  ensures (from != toA && from != toB && toA != toB && amountA > 0 && amountB > 0 && amountA <= accounts[from].available && amountB <= accounts[from].available - amountA && amountA <= 1_000_000_000_000 - accounts[toA].available && amountB <= 1_000_000_000_000 - accounts[toB].available) ==> (\result.accounts[from].id == accounts[from].id && \result.accounts[from].owner == accounts[from].owner && \result.accounts[from].available == accounts[from].available - amountA - amountB && \result.accounts[from].held == accounts[from].held && \result.accounts[toA].id == accounts[toA].id && \result.accounts[toA].owner == accounts[toA].owner && \result.accounts[toA].available == accounts[toA].available + amountA && \result.accounts[toA].held == accounts[toA].held && \result.accounts[toB].id == accounts[toB].id && \result.accounts[toB].owner == accounts[toB].owner && \result.accounts[toB].available == accounts[toB].available + amountB && \result.accounts[toB].held == accounts[toB].held && \result.accounts[from].totalBalance + \result.accounts[toA].totalBalance + \result.accounts[toB].totalBalance == accounts[from].totalBalance + accounts[toA].totalBalance + accounts[toB].totalBalance && forall(k: int, 0 <= k && k < accounts.count && k != from && k != toA && k != toB ==> \result.accounts[k] == accounts[k]))
```
- Back-translation: Given a valid ledger and three in-range indices, splitPayment returns a valid ledger with the same number of accounts, and it is all-or-nothing. It changes nothing if any two of from, toA and toB coincide, if either amount is not positive, if the source's available balance cannot cover amountA and then amountB, or if either recipient would exceed 10^12 available. Otherwise the source's available drops by amountA + amountB, toA's available rises by amountA, and toB's rises by amountB. Ids, owners and held amounts of the three accounts are unchanged, their combined total balance is conserved, and all other accounts are identical.

**Returns true if and only if price and quantity are in 1...1_000_000 and timestamp >= 0.** — `LimitOrder.isValid`
```swift
public var isValid: Bool
  ensures \result == (price >= 1 && price <= 1_000_000 && quantity >= 1 && quantity <= 1_000_000 && timestamp >= 0)
```
- Back-translation: isValid is true exactly when price and quantity are each between 1 and 1,000,000 inclusive and timestamp is non-negative. The contract constrains no other fields.

**For a valid order with price * quantity <= 1_000_000_000_000, returns price * quantity in 1...1_000_000_000_000.** — `LimitOrder.notional`
```swift
public var notional: Int
  requires isValid && price * quantity <= 1_000_000_000_000
  ensures \result == price * quantity && \result >= 1 && \result <= 1_000_000_000_000
```
- Back-translation: For a valid order whose price times quantity is at most 10^12, notional equals price times quantity and lies between 1 and 10^12. The second precondition is redundant: validity already limits price and quantity to 10^6 each, so their product cannot exceed 10^12. Both result bounds therefore follow from the preconditions once the result equals the product.

**Returns true if and only if bid a has strictly higher price than b, or equal price with earlier-or-equal timestamp.** — `bidPrecedes`
```swift
public func bidPrecedes(_ a: LimitOrder, _ b: LimitOrder) -> Bool
  ensures \result == (a.price > b.price || (a.price == b.price && a.timestamp <= b.timestamp))
```
- Back-translation: bidPrecedes(a, b) is true exactly when a has a strictly higher price than b, or the prices are equal and a's timestamp is less than or equal to b's. Two orders with equal price and timestamp each precede the other, and every order precedes itself, so this is not a strict ordering. The contract states only this formula, not any property of a sorted order book.

**Returns true if and only if ask a has strictly lower price than b, or equal price with earlier-or-equal timestamp.** — `askPrecedes`
```swift
public func askPrecedes(_ a: LimitOrder, _ b: LimitOrder) -> Bool
  ensures \result == (a.price < b.price || (a.price == b.price && a.timestamp <= b.timestamp))
```
- Back-translation: askPrecedes(a, b) is true exactly when a has a strictly lower price than b, or the prices are equal and a's timestamp is less than or equal to b's. Two orders with equal price and timestamp each precede the other, and every order precedes itself, so this is not a strict ordering. The contract states only this formula, not any property of a sorted order book.

**Returns an empty OrderBook with no bids, asks, or trades.** — `OrderBook.empty`
```swift
public static var empty: OrderBook
  ensures \result.bids.isEmpty && \result.asks.isEmpty && \result.trades.isEmpty
```
- Back-translation: The static value OrderBook.empty has no bids, no asks and no trades. The contract says nothing about any other fields OrderBook may have, and does not state that the empty book satisfies any validity or ordering invariant.

