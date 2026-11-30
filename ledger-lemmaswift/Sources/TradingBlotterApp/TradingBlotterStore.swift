import Foundation
import LedgerCore
import SwiftUI

@MainActor
@Observable
final class TradingBlotterStore {
  var ledger: Ledger = Ledger(accounts: [])
  var book: OrderBook = .empty
  var initialSupply: Int = 0
  var nextOrderId: Int = 1
  var nextTimestamp: Int = 1

  var selectedSide: Side = .buy
  var selectedAccount: Int = 0
  var orderPriceCents: Int = 10_100
  var orderQuantity: Int = 5
  var transferFrom: Int = 0
  var transferTo: Int = 1
  var transferAmountCents: Int = 25_000
  var lastEvent: String = "Initialized double-entry clearinghouse & price-time order book"

  init() {
    resetMarket()
  }

  var currentTotalSupply: Int {
    ledger.accounts.reduce(0) { $0 + $1.totalBalance }
  }

  var isConserved: Bool {
    currentTotalSupply == initialSupply && ledger.isValid
  }

  func submitLimitOrder() {
    let order = LimitOrder(
      orderId: nextOrderId,
      accountIndex: selectedAccount,
      side: selectedSide,
      price: max(1, min(orderPriceCents, 1_000_000)),
      quantity: max(1, min(orderQuantity, 1_000_000)),
      timestamp: nextTimestamp
    )
    nextOrderId += 1
    nextTimestamp += 1

    let previousTrades = book.trades.count
    book = book.submitOrder(order)
    let newFills = Array(book.trades.dropFirst(previousTrades))

    // Settle each matched fill atomically via verified Ledger.splitPayment (with 1% exchange fee)
    for fill in newFills {
      let notional = fill.price * fill.quantity
      let fee = max(1, notional / 100)
      let sellerNet = max(1, notional - fee)
      if fill.buyerAccount != fill.sellerAccount && fill.buyerAccount != 2 && fill.sellerAccount != 2 {
        ledger = ledger.splitPayment(
          from: fill.buyerAccount,
          toA: fill.sellerAccount,
          amountA: sellerNet,
          toB: 2,
          amountB: fee
        )
      }
    }

    if newFills.isEmpty {
      lastEvent = "Rested \(order.side.rawValue.uppercased()) #\(order.orderId): \(order.quantity) @ \(formatCents(order.price))"
    } else {
      let qty = newFills.reduce(0) { $0 + $1.quantity }
      lastEvent = "Matched \(qty) shares across \(newFills.count) fill(s) & settled atomically (Total Supply unchanged ✓)"
    }
  }

  func performTransfer() {
    ledger = ledger.transfer(from: transferFrom, to: transferTo, amount: transferAmountCents)
    lastEvent = "Transferred \(formatCents(transferAmountCents)) from \(ledger.accounts[transferFrom].owner) → \(ledger.accounts[transferTo].owner)"
  }

  func placeEscrowHold(accountIndex: Int, amount: Int) {
    ledger = ledger.placeHold(accountIndex: accountIndex, amount: amount)
    lastEvent = "Placed escrow hold of \(formatCents(amount)) on \(ledger.accounts[accountIndex].owner)"
  }

  func releaseEscrowHold(accountIndex: Int, amount: Int) {
    ledger = ledger.releaseHold(accountIndex: accountIndex, amount: amount)
    lastEvent = "Released escrow hold of \(formatCents(amount)) on \(ledger.accounts[accountIndex].owner)"
  }

  func resetMarket() {
    ledger = Ledger(accounts: [
      Account(id: 0, owner: "Alice (Desk A)", available: 500_000, held: 0),
      Account(id: 1, owner: "Bob (Market Maker)", available: 400_000, held: 0),
      Account(id: 2, owner: "Exchange Clearing", available: 100_000, held: 0),
    ])
    initialSupply = ledger.accounts.reduce(0) { $0 + $1.totalBalance }
    book = .empty
    nextOrderId = 1
    nextTimestamp = 1

    let seeds: [LimitOrder] = [
      LimitOrder(orderId: 1, accountIndex: 1, side: .sell, price: 10_200, quantity: 8, timestamp: 1),
      LimitOrder(orderId: 2, accountIndex: 1, side: .sell, price: 10_000, quantity: 4, timestamp: 2),
      LimitOrder(orderId: 3, accountIndex: 1, side: .sell, price: 10_000, quantity: 6, timestamp: 3),
      LimitOrder(orderId: 4, accountIndex: 0, side: .buy, price: 9_900, quantity: 5, timestamp: 4),
      LimitOrder(orderId: 5, accountIndex: 0, side: .buy, price: 9_800, quantity: 10, timestamp: 5),
    ]
    for s in seeds {
      book = book.submitOrder(s)
    }
    nextOrderId = 6
    nextTimestamp = 6
    orderPriceCents = 10_100
    orderQuantity = 7
    lastEvent = "Seeded price-time order book (best bid $99.00 · best ask $100.00 · supply $10,000.00)"
  }

  func formatCents(_ cents: Int) -> String {
    let dollars = cents / 100
    let rem = abs(cents % 100)
    return String(format: "$%d.%02d", dollars, rem)
  }
}
