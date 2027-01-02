// Price-Time Priority Limit Order Book (swiftChecked 64-bit Int).
// Maintains bids sorted descending by (price, -timestamp) and asks sorted
// ascending by (price, timestamp), with overflow-free notional settlement.

public enum Side: String, Codable, Equatable, Hashable, Sendable {
  case buy
  case sell
}

public struct LimitOrder: Codable, Equatable, Hashable, Sendable {
  public let orderId: Int
  public let accountIndex: Int
  public let side: Side
  public let price: Int
  public let quantity: Int
  public let timestamp: Int

  public init(
    orderId: Int,
    accountIndex: Int,
    side: Side,
    price: Int,
    quantity: Int,
    timestamp: Int
  ) {
    self.orderId = orderId
    self.accountIndex = accountIndex
    self.side = side
    self.price = price
    self.quantity = quantity
    self.timestamp = timestamp
  }

  //@ contract Returns true if and only if price and quantity are in 1...1_000_000 and timestamp >= 0.
  //@ verify
  //@ pure
  //@ ensures \result == (price >= 1 && price <= 1_000_000 && quantity >= 1 && quantity <= 1_000_000 && timestamp >= 0)
  public var isValid: Bool {
    price >= 1
      && price <= 1_000_000
      && quantity >= 1
      && quantity <= 1_000_000
      && timestamp >= 0
  }

  //@ contract For a valid order with price * quantity <= 1_000_000_000_000, returns price * quantity in 1...1_000_000_000_000.
  //@ verify
  //@ pure
  //@ requires isValid && price * quantity <= 1_000_000_000_000
  //@ ensures \result == price * quantity && \result >= 1 && \result <= 1_000_000_000_000
  public var notional: Int {
    price * quantity
  }
}

public struct TradeFill: Codable, Equatable, Hashable, Sendable {
  public let buyOrderId: Int
  public let sellOrderId: Int
  public let buyerAccount: Int
  public let sellerAccount: Int
  public let price: Int
  public let quantity: Int

  public init(
    buyOrderId: Int,
    sellOrderId: Int,
    buyerAccount: Int,
    sellerAccount: Int,
    price: Int,
    quantity: Int
  ) {
    self.buyOrderId = buyOrderId
    self.sellOrderId = sellOrderId
    self.buyerAccount = buyerAccount
    self.sellerAccount = sellerAccount
    self.price = price
    self.quantity = quantity
  }
}

// Strict price-time priority ordering predicates.
//@ contract Returns true if and only if bid a has strictly higher price than b, or equal price with earlier-or-equal timestamp.
//@ verify
//@ pure
//@ ensures \result == (a.price > b.price || (a.price == b.price && a.timestamp <= b.timestamp))
public func bidPrecedes(_ a: LimitOrder, _ b: LimitOrder) -> Bool {
  a.price > b.price || (a.price == b.price && a.timestamp <= b.timestamp)
}

//@ contract Returns true if and only if ask a has strictly lower price than b, or equal price with earlier-or-equal timestamp.
//@ verify
//@ pure
//@ ensures \result == (a.price < b.price || (a.price == b.price && a.timestamp <= b.timestamp))
public func askPrecedes(_ a: LimitOrder, _ b: LimitOrder) -> Bool {
  a.price < b.price || (a.price == b.price && a.timestamp <= b.timestamp)
}

// Recursive sorted insertion maintaining price-time priority.
//@ verify
//@ pure
//@ requires orders.count < 100_000
//@ decreases orders.count
public func insertBidSorted(_ orders: [LimitOrder], _ incoming: LimitOrder) -> [LimitOrder] {
  if orders.isEmpty {
    return [incoming]
  }
  let head = orders[0]
  if bidPrecedes(incoming, head) {
    return [incoming] + orders
  }
  let tail = Array(orders.dropFirst(1))
  let rest = insertBidSorted(tail, incoming)
  if rest.count >= 100_000 {
    return rest
  }
  return [head] + rest
}

//@ verify
//@ pure
//@ requires orders.count < 100_000
//@ decreases orders.count
public func insertAskSorted(_ orders: [LimitOrder], _ incoming: LimitOrder) -> [LimitOrder] {
  if orders.isEmpty {
    return [incoming]
  }
  let head = orders[0]
  if askPrecedes(incoming, head) {
    return [incoming] + orders
  }
  let tail = Array(orders.dropFirst(1))
  let rest = insertAskSorted(tail, incoming)
  if rest.count >= 100_000 {
    return rest
  }
  return [head] + rest
}

// Match an incoming buy order against sorted asks; returns (remainingAsks, fills, remainingOrder?).
//@ verify
//@ pure
//@ requires incoming.isValid && asks.count < 100_000 && asks.allSatisfy { $0.isValid }
//@ decreases asks.count
public func matchBuyAgainstAsks(
  _ incoming: LimitOrder,
  asks: [LimitOrder]
) -> ([LimitOrder], [TradeFill], LimitOrder?) {
  if asks.isEmpty {
    return ([], [], incoming)
  }
  let bestAsk = asks[0]
  if bestAsk.price > incoming.price || bestAsk.quantity <= 0 {
    return (asks, [], incoming)
  }
  let restAsks = Array(asks.dropFirst(1))
  if incoming.quantity < bestAsk.quantity {
    let fill = TradeFill(
      buyOrderId: incoming.orderId,
      sellOrderId: bestAsk.orderId,
      buyerAccount: incoming.accountIndex,
      sellerAccount: bestAsk.accountIndex,
      price: bestAsk.price,
      quantity: incoming.quantity
    )
    let reducedAsk = LimitOrder(
      orderId: bestAsk.orderId,
      accountIndex: bestAsk.accountIndex,
      side: bestAsk.side,
      price: bestAsk.price,
      quantity: bestAsk.quantity - incoming.quantity,
      timestamp: bestAsk.timestamp
    )
    return ([reducedAsk] + restAsks, [fill], nil)
  } else if incoming.quantity == bestAsk.quantity {
    let fill = TradeFill(
      buyOrderId: incoming.orderId,
      sellOrderId: bestAsk.orderId,
      buyerAccount: incoming.accountIndex,
      sellerAccount: bestAsk.accountIndex,
      price: bestAsk.price,
      quantity: incoming.quantity
    )
    return (restAsks, [fill], nil)
  } else {
    let fill = TradeFill(
      buyOrderId: incoming.orderId,
      sellOrderId: bestAsk.orderId,
      buyerAccount: incoming.accountIndex,
      sellerAccount: bestAsk.accountIndex,
      price: bestAsk.price,
      quantity: bestAsk.quantity
    )
    let remainingBuy = LimitOrder(
      orderId: incoming.orderId,
      accountIndex: incoming.accountIndex,
      side: incoming.side,
      price: incoming.price,
      quantity: incoming.quantity - bestAsk.quantity,
      timestamp: incoming.timestamp
    )
    let (finalAsks, moreFills, finalRemainder) = matchBuyAgainstAsks(remainingBuy, asks: restAsks)
    if moreFills.count >= 100_000 {
      return (finalAsks, moreFills, finalRemainder)
    }
    return (finalAsks, [fill] + moreFills, finalRemainder)
  }
}

// Match an incoming sell order against sorted bids; returns (remainingBids, fills, remainingOrder?).
//@ verify
//@ pure
//@ requires incoming.isValid && bids.count < 100_000 && bids.allSatisfy { $0.isValid }
//@ decreases bids.count
public func matchSellAgainstBids(
  _ incoming: LimitOrder,
  bids: [LimitOrder]
) -> ([LimitOrder], [TradeFill], LimitOrder?) {
  if bids.isEmpty {
    return ([], [], incoming)
  }
  let bestBid = bids[0]
  if bestBid.price < incoming.price || bestBid.quantity <= 0 {
    return (bids, [], incoming)
  }
  let restBids = Array(bids.dropFirst(1))
  if incoming.quantity < bestBid.quantity {
    let fill = TradeFill(
      buyOrderId: bestBid.orderId,
      sellOrderId: incoming.orderId,
      buyerAccount: bestBid.accountIndex,
      sellerAccount: incoming.accountIndex,
      price: bestBid.price,
      quantity: incoming.quantity
    )
    let reducedBid = LimitOrder(
      orderId: bestBid.orderId,
      accountIndex: bestBid.accountIndex,
      side: bestBid.side,
      price: bestBid.price,
      quantity: bestBid.quantity - incoming.quantity,
      timestamp: bestBid.timestamp
    )
    return ([reducedBid] + restBids, [fill], nil)
  } else if incoming.quantity == bestBid.quantity {
    let fill = TradeFill(
      buyOrderId: bestBid.orderId,
      sellOrderId: incoming.orderId,
      buyerAccount: bestBid.accountIndex,
      sellerAccount: incoming.accountIndex,
      price: bestBid.price,
      quantity: incoming.quantity
    )
    return (restBids, [fill], nil)
  } else {
    let fill = TradeFill(
      buyOrderId: bestBid.orderId,
      sellOrderId: incoming.orderId,
      buyerAccount: bestBid.accountIndex,
      sellerAccount: incoming.accountIndex,
      price: bestBid.price,
      quantity: bestBid.quantity
    )
    let remainingSell = LimitOrder(
      orderId: incoming.orderId,
      accountIndex: incoming.accountIndex,
      side: incoming.side,
      price: incoming.price,
      quantity: incoming.quantity - bestBid.quantity,
      timestamp: incoming.timestamp
    )
    let (finalBids, moreFills, finalRemainder) = matchSellAgainstBids(remainingSell, bids: restBids)
    if moreFills.count >= 100_000 {
      return (finalBids, moreFills, finalRemainder)
    }
    return (finalBids, [fill] + moreFills, finalRemainder)
  }
}

public struct OrderBook: Codable, Equatable, Hashable, Sendable {
  public let bids: [LimitOrder]
  public let asks: [LimitOrder]
  public let trades: [TradeFill]

  public init(bids: [LimitOrder], asks: [LimitOrder], trades: [TradeFill]) {
    self.bids = bids
    self.asks = asks
    self.trades = trades
  }

  //@ contract Returns an empty OrderBook with no bids, asks, or trades.
  //@ verify
  //@ pure
  //@ ensures \result.bids.isEmpty && \result.asks.isEmpty && \result.trades.isEmpty
  public static var empty: OrderBook {
    OrderBook(bids: [], asks: [], trades: [])
  }

  //@ verify
  //@ pure
  //@ requires order.isValid
  //@ requires bids.count < 50_000 && asks.count < 50_000 && trades.count < 50_000
  //@ requires bids.allSatisfy { $0.isValid } && asks.allSatisfy { $0.isValid }
  public func submitOrder(_ order: LimitOrder) -> OrderBook {
    switch order.side {
    case .buy:
      let (nextAsks, fills, remainder) = matchBuyAgainstAsks(order, asks: asks)
      if fills.count >= 100_000 {
        return self
      }
      let nextBids: [LimitOrder]
      if let rem = remainder {
        nextBids = insertBidSorted(bids, rem)
      } else {
        nextBids = bids
      }
      return OrderBook(bids: nextBids, asks: nextAsks, trades: trades + fills)
    case .sell:
      let (nextBids, fills, remainder) = matchSellAgainstBids(order, bids: bids)
      if fills.count >= 100_000 {
        return self
      }
      let nextAsks: [LimitOrder]
      if let rem = remainder {
        nextAsks = insertAskSorted(asks, rem)
      } else {
        nextAsks = asks
      }
      return OrderBook(bids: nextBids, asks: nextAsks, trades: trades + fills)
    }
  }
}
