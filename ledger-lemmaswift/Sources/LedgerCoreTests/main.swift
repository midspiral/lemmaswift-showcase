import Foundation
import LedgerCore

// 1. Double-entry ledger conservation test
var ledger = Ledger(accounts: [
  Account(id: 0, owner: "Alice", available: 500_000, held: 0),
  Account(id: 1, owner: "Bob", available: 250_000, held: 0),
  Account(id: 2, owner: "Exchange Fee", available: 0, held: 0),
])
let initialTotal = ledger.accounts.reduce(0) { $0 + $1.totalBalance }

ledger = ledger.placeHold(accountIndex: 0, amount: 120_000)
ledger = ledger.settleHeld(from: 0, to: 1, amount: 100_000)
ledger = ledger.releaseHold(accountIndex: 0, amount: 20_000)
ledger = ledger.splitPayment(from: 1, toA: 0, amountA: 49_500, toB: 2, amountB: 500)
precondition(ledger.isValid)
let finalTotal = ledger.accounts.reduce(0) { $0 + $1.totalBalance }
precondition(finalTotal == initialTotal, "Conservation violated!")

// 2. Price-time priority order book matching test
var book = OrderBook.empty
book = book.submitOrder(LimitOrder(orderId: 1, accountIndex: 1, side: .sell, price: 10_100, quantity: 10, timestamp: 1))
book = book.submitOrder(LimitOrder(orderId: 2, accountIndex: 1, side: .sell, price: 10_000, quantity: 5, timestamp: 2))
book = book.submitOrder(LimitOrder(orderId: 3, accountIndex: 1, side: .sell, price: 10_000, quantity: 7, timestamp: 3))

// Incoming aggressive buy of 15 @ 10_100 should fill order #2 (5 @ 10_000), #3 (7 @ 10_000), and 3 of #1 (@ 10_100)!
book = book.submitOrder(LimitOrder(orderId: 4, accountIndex: 0, side: .buy, price: 10_100, quantity: 15, timestamp: 4))
precondition(book.trades.count == 3)
precondition(book.trades[0].sellOrderId == 2 && book.trades[0].quantity == 5 && book.trades[0].price == 10_000)
precondition(book.trades[1].sellOrderId == 3 && book.trades[1].quantity == 7 && book.trades[1].price == 10_000)
precondition(book.trades[2].sellOrderId == 1 && book.trades[2].quantity == 3 && book.trades[2].price == 10_100)
precondition(book.asks.count == 1 && book.asks[0].quantity == 7)
precondition(book.bids.isEmpty)

// Codable round-trip
let data = try JSONEncoder().encode(book)
let decoded = try JSONDecoder().decode(OrderBook.self, from: data)
precondition(decoded == book)

print("LedgerCoreTests passed! Value conservation ($\(finalTotal/100)), escrow holds, split payment, price-time priority 3-fill sweep, and Codable OK.")
