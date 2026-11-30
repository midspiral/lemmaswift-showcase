// Machine-checked Financial Conservation, Overflow Freedom (swiftChecked),
// and Price-Time Priority Order Book Proofs for LedgerCore.
// Zero axioms, zero `dafny audit` findings.

// ============================================================================
// 1. Global Double-Entry Value Conservation
// ============================================================================

ghost function AccountValue(a: Account): int
{
  (a.available as int) + (a.held as int)
}

ghost function TotalSupply(accounts: seq<Account>): int
  decreases |accounts|
{
  if |accounts| == 0 then 0
  else AccountValue(accounts[0]) + TotalSupply(accounts[1..])
}

lemma TotalSupplyUpdate(accounts: seq<Account>, i: int, replacement: Account)
  requires 0 <= i < |accounts|
  ensures TotalSupply(accounts[i := replacement])
          == TotalSupply(accounts) - AccountValue(accounts[i]) + AccountValue(replacement)
  decreases |accounts|
{
  if i == 0 {
    assert accounts[0 := replacement][1..] == accounts[1..];
  } else {
    assert accounts[i := replacement][0] == accounts[0];
    assert accounts[i := replacement][1..] == accounts[1..][i - 1 := replacement];
    TotalSupplyUpdate(accounts[1..], i - 1, replacement);
  }
}

lemma TransferConservesTotalSupply(ledger: Ledger, from: int, to: int, amount: SwiftInt)
  requires Ledger_isValid(ledger)
  requires 0 <= from < |ledger.accounts| && 0 <= to < |ledger.accounts|
  ensures var next := Ledger_transfer(ledger, from, to, amount);
    Ledger_isValid(next)
    && |next.accounts| == |ledger.accounts|
    && TotalSupply(next.accounts) == TotalSupply(ledger.accounts)
{
  var a := amount as int;
  if from == to || a <= 0 { return; }
  var src := ledger.accounts[from];
  var dst := ledger.accounts[to];
  if a > (src.available as int) || a > 1000000000000 - (dst.available as int) { return; }
  var src2 := MakeAccount(src.id, src.owner, ((src.available as int) - a) as SwiftInt, src.held);
  var dst2 := MakeAccount(dst.id, dst.owner, ((dst.available as int) + a) as SwiftInt, dst.held);
  var mid := ledger.accounts[from := src2];
  TotalSupplyUpdate(ledger.accounts, from, src2);
  assert mid[to] == dst;
  TotalSupplyUpdate(mid, to, dst2);
}

lemma PlaceHoldConservesTotalSupply(ledger: Ledger, accountIndex: int, amount: SwiftInt)
  requires Ledger_isValid(ledger)
  requires 0 <= accountIndex < |ledger.accounts|
  ensures var next := Ledger_placeHold(ledger, accountIndex, amount);
    Ledger_isValid(next)
    && |next.accounts| == |ledger.accounts|
    && TotalSupply(next.accounts) == TotalSupply(ledger.accounts)
{
  var a := amount as int;
  var acc := ledger.accounts[accountIndex];
  if a <= 0 || a > (acc.available as int) || a > 1000000000000 - (acc.held as int) { return; }
  var acc2 := MakeAccount(acc.id, acc.owner, ((acc.available as int) - a) as SwiftInt, ((acc.held as int) + a) as SwiftInt);
  TotalSupplyUpdate(ledger.accounts, accountIndex, acc2);
}

lemma ReleaseHoldConservesTotalSupply(ledger: Ledger, accountIndex: int, amount: SwiftInt)
  requires Ledger_isValid(ledger)
  requires 0 <= accountIndex < |ledger.accounts|
  ensures var next := Ledger_releaseHold(ledger, accountIndex, amount);
    Ledger_isValid(next)
    && |next.accounts| == |ledger.accounts|
    && TotalSupply(next.accounts) == TotalSupply(ledger.accounts)
{
  var a := amount as int;
  var acc := ledger.accounts[accountIndex];
  if a <= 0 || a > (acc.held as int) || a > 1000000000000 - (acc.available as int) { return; }
  var acc2 := MakeAccount(acc.id, acc.owner, ((acc.available as int) + a) as SwiftInt, ((acc.held as int) - a) as SwiftInt);
  TotalSupplyUpdate(ledger.accounts, accountIndex, acc2);
}

lemma SettleHeldConservesTotalSupply(ledger: Ledger, from: int, to: int, amount: SwiftInt)
  requires Ledger_isValid(ledger)
  requires 0 <= from < |ledger.accounts| && 0 <= to < |ledger.accounts|
  ensures var next := Ledger_settleHeld(ledger, from, to, amount);
    Ledger_isValid(next)
    && |next.accounts| == |ledger.accounts|
    && TotalSupply(next.accounts) == TotalSupply(ledger.accounts)
{
  var a := amount as int;
  if from == to || a <= 0 { return; }
  var src := ledger.accounts[from];
  var dst := ledger.accounts[to];
  if a > (src.held as int) || a > 1000000000000 - (dst.available as int) { return; }
  var src2 := MakeAccount(src.id, src.owner, src.available, ((src.held as int) - a) as SwiftInt);
  var dst2 := MakeAccount(dst.id, dst.owner, ((dst.available as int) + a) as SwiftInt, dst.held);
  var mid := ledger.accounts[from := src2];
  TotalSupplyUpdate(ledger.accounts, from, src2);
  assert mid[to] == dst;
  TotalSupplyUpdate(mid, to, dst2);
}

lemma SplitPaymentConservesTotalSupply(
  ledger: Ledger,
  from: int,
  toA: int,
  amountA: SwiftInt,
  toB: int,
  amountB: SwiftInt
)
  requires Ledger_isValid(ledger)
  requires 0 <= from < |ledger.accounts|
  requires 0 <= toA < |ledger.accounts| && 0 <= toB < |ledger.accounts|
  ensures var next := Ledger_splitPayment(ledger, from, toA, amountA, toB, amountB);
    Ledger_isValid(next)
    && |next.accounts| == |ledger.accounts|
    && TotalSupply(next.accounts) == TotalSupply(ledger.accounts)
{
  var a := amountA as int;
  var b := amountB as int;
  if from == toA || from == toB || toA == toB || a <= 0 || b <= 0 { return; }
  var src := ledger.accounts[from];
  var dstA := ledger.accounts[toA];
  var dstB := ledger.accounts[toB];
  if a > (src.available as int) || b > (src.available as int) - a { return; }
  if a > 1000000000000 - (dstA.available as int) || b > 1000000000000 - (dstB.available as int) { return; }
  var src2 := MakeAccount(src.id, src.owner, ((src.available as int) - a - b) as SwiftInt, src.held);
  var dstA2 := MakeAccount(dstA.id, dstA.owner, ((dstA.available as int) + a) as SwiftInt, dstA.held);
  var dstB2 := MakeAccount(dstB.id, dstB.owner, ((dstB.available as int) + b) as SwiftInt, dstB.held);
  var m1 := ledger.accounts[from := src2];
  TotalSupplyUpdate(ledger.accounts, from, src2);
  assert m1[toA] == dstA;
  var m2 := m1[toA := dstA2];
  TotalSupplyUpdate(m1, toA, dstA2);
  assert m2[toB] == dstB;
  TotalSupplyUpdate(m2, toB, dstB2);
}

// ============================================================================
// 2. Nonlinear 64-Bit Overflow Safety for Order Notional
// ============================================================================

lemma NonnegProductBound(a: int, b: int, maxA: int)
  requires 0 <= a <= maxA && b >= 0
  ensures 0 <= a * b <= maxA * b
  decreases b
{
  if b > 0 {
    NonnegProductBound(a, b - 1, maxA);
  }
}

lemma ValidOrderNotionalBounded(o: LimitOrder)
  requires LimitOrder_isValid(o)
  ensures 1 <= (o.price as int) * (o.quantity as int) <= 1000000000000
{
  var p := o.price as int;
  var q := o.quantity as int;
  NonnegProductBound(p, q, 1000000);
  NonnegProductBound(p - 1, q - 1, 1000000);
  assert p * q == (p - 1) * (q - 1) + p + q - 1;
}

// ============================================================================
// 3. Price-Time Priority Invariant & Exact Order Quantity Conservation
// ============================================================================

ghost predicate BidsSorted(orders: seq<LimitOrder>)
{
  forall i, j :: 0 <= i < j < |orders| ==> bidPrecedes(orders[i], orders[j])
}

ghost predicate AsksSorted(orders: seq<LimitOrder>)
{
  forall i, j :: 0 <= i < j < |orders| ==> askPrecedes(orders[i], orders[j])
}

ghost function TotalFilledQty(fills: seq<TradeFill>): int
  decreases |fills|
{
  if |fills| == 0 then 0
  else (fills[0].quantity as int) + TotalFilledQty(fills[1..])
}

ghost function RemainderQty(rem: Option<LimitOrder>): int
{
  match rem {
    case None => 0
    case Some(o) => o.quantity as int
  }
}

lemma InsertBidSortedPreservesPriority(orders: SwiftArray<LimitOrder>, incoming: LimitOrder)
  requires |orders| < 100000
  requires BidsSorted(orders)
  requires LimitOrder_isValid(incoming) && forall i :: 0 <= i < |orders| ==> LimitOrder_isValid(orders[i])
  ensures var res := insertBidSorted(orders, incoming);
    |res| == |orders| + 1
    && BidsSorted(res)
    && (forall i :: 0 <= i < |res| ==> LimitOrder_isValid(res[i]))
  decreases |orders|
{
  if |orders| == 0 {
  } else if bidPrecedes(incoming, orders[0]) {
  } else {
    var tail := DropFirst(orders, 1);
    assert tail == orders[1..];
    InsertBidSortedPreservesPriority(tail, incoming);
    var rest := insertBidSorted(tail, incoming);
    assert |rest| == |tail| + 1 <= 100000;
    // Wait: if |orders| == 99999, |tail| == 99998, |rest| == 99999 < 100000!
    assert |rest| < 100000;
    assert insertBidSorted(orders, incoming) == [orders[0]] + rest;
    assert bidPrecedes(orders[0], incoming);
    forall k | 0 <= k < |rest|
      ensures bidPrecedes(orders[0], rest[k])
    {
      // Every element of rest is either incoming or an element of tail
      InsertBidMembership(tail, incoming, rest[k]);
    }
  }
}

lemma InsertBidMembership(orders: SwiftArray<LimitOrder>, incoming: LimitOrder, x: LimitOrder)
  requires |orders| < 100000
  ensures x in insertBidSorted(orders, incoming) ==> x == incoming || x in orders
  decreases |orders|
{
  if |orders| == 0 || bidPrecedes(incoming, orders[0]) {
  } else {
    var tail := DropFirst(orders, 1);
    assert tail == orders[1..];
    InsertBidMembership(tail, incoming, x);
  }
}

lemma InsertAskSortedPreservesPriority(orders: SwiftArray<LimitOrder>, incoming: LimitOrder)
  requires |orders| < 100000
  requires AsksSorted(orders)
  requires LimitOrder_isValid(incoming) && forall i :: 0 <= i < |orders| ==> LimitOrder_isValid(orders[i])
  ensures var res := insertAskSorted(orders, incoming);
    |res| == |orders| + 1
    && AsksSorted(res)
    && (forall i :: 0 <= i < |res| ==> LimitOrder_isValid(res[i]))
  decreases |orders|
{
  if |orders| == 0 {
  } else if askPrecedes(incoming, orders[0]) {
  } else {
    var tail := DropFirst(orders, 1);
    assert tail == orders[1..];
    InsertAskSortedPreservesPriority(tail, incoming);
    var rest := insertAskSorted(tail, incoming);
    assert |rest| < 100000;
    assert insertAskSorted(orders, incoming) == [orders[0]] + rest;
    assert askPrecedes(orders[0], incoming);
    forall k | 0 <= k < |rest|
      ensures askPrecedes(orders[0], rest[k])
    {
      InsertAskMembership(tail, incoming, rest[k]);
    }
  }
}

lemma InsertAskMembership(orders: SwiftArray<LimitOrder>, incoming: LimitOrder, x: LimitOrder)
  requires |orders| < 100000
  ensures x in insertAskSorted(orders, incoming) ==> x == incoming || x in orders
  decreases |orders|
{
  if |orders| == 0 || askPrecedes(incoming, orders[0]) {
  } else {
    var tail := DropFirst(orders, 1);
    assert tail == orders[1..];
    InsertAskMembership(tail, incoming, x);
  }
}

lemma MatchBuySoundAndConservesQty(incoming: LimitOrder, asks: SwiftArray<LimitOrder>)
  requires LimitOrder_isValid(incoming)
  requires |asks| < 100000
  requires AsksSorted(asks)
  requires forall i :: 0 <= i < |asks| ==> LimitOrder_isValid(asks[i])
  ensures var (remAsks, fills, remOrder) := matchBuyAgainstAsks(incoming, asks);
    |remAsks| <= |asks|
    && |fills| <= |asks|
    && AsksSorted(remAsks)
    && (forall i :: 0 <= i < |remAsks| ==> LimitOrder_isValid(remAsks[i]))
    && (remOrder.Some? ==> LimitOrder_isValid(remOrder.value))
    && (forall f :: f in fills ==> (f.price as int) <= (incoming.price as int) && (f.quantity as int) > 0)
    && TotalFilledQty(fills) + RemainderQty(remOrder) == incoming.quantity as int
  decreases |asks|
{
  if |asks| == 0 { return; }
  var bestAsk := asks[0];
  if (bestAsk.price as int) > (incoming.price as int) { return; }
  var restAsks := DropFirst(asks, 1);
  assert restAsks == asks[1..];
  if (incoming.quantity as int) < (bestAsk.quantity as int) {
  } else if (incoming.quantity as int) == (bestAsk.quantity as int) {
  } else {
    var remBuy := MakeLimitOrder(incoming.orderId, incoming.accountIndex, incoming.side, incoming.price,
      ((incoming.quantity as int) - (bestAsk.quantity as int)) as SwiftInt, incoming.timestamp);
    MatchBuySoundAndConservesQty(remBuy, restAsks);
  }
}

lemma MatchSellSoundAndConservesQty(incoming: LimitOrder, bids: SwiftArray<LimitOrder>)
  requires LimitOrder_isValid(incoming)
  requires |bids| < 100000
  requires BidsSorted(bids)
  requires forall i :: 0 <= i < |bids| ==> LimitOrder_isValid(bids[i])
  ensures var (remBids, fills, remOrder) := matchSellAgainstBids(incoming, bids);
    |remBids| <= |bids|
    && |fills| <= |bids|
    && BidsSorted(remBids)
    && (forall i :: 0 <= i < |remBids| ==> LimitOrder_isValid(remBids[i]))
    && (remOrder.Some? ==> LimitOrder_isValid(remOrder.value))
    && (forall f :: f in fills ==> (f.price as int) >= (incoming.price as int) && (f.quantity as int) > 0)
    && TotalFilledQty(fills) + RemainderQty(remOrder) == incoming.quantity as int
  decreases |bids|
{
  if |bids| == 0 { return; }
  var bestBid := bids[0];
  if (bestBid.price as int) < (incoming.price as int) { return; }
  var restBids := DropFirst(bids, 1);
  assert restBids == bids[1..];
  if (incoming.quantity as int) < (bestBid.quantity as int) {
  } else if (incoming.quantity as int) == (bestBid.quantity as int) {
  } else {
    var remSell := MakeLimitOrder(incoming.orderId, incoming.accountIndex, incoming.side, incoming.price,
      ((incoming.quantity as int) - (bestBid.quantity as int)) as SwiftInt, incoming.timestamp);
    MatchSellSoundAndConservesQty(remSell, restBids);
  }
}

lemma SubmitOrderPreservesPriorityAndValidity(book: OrderBook, order: LimitOrder)
  requires LimitOrder_isValid(order)
  requires |book.bids| < 50000 && |book.asks| < 50000 && |book.trades| < 50000
  requires BidsSorted(book.bids) && AsksSorted(book.asks)
  requires forall i :: 0 <= i < |book.bids| ==> LimitOrder_isValid(book.bids[i])
  requires forall i :: 0 <= i < |book.asks| ==> LimitOrder_isValid(book.asks[i])
  ensures var next := OrderBook_submitOrder(book, order);
    BidsSorted(next.bids)
    && AsksSorted(next.asks)
    && (forall i :: 0 <= i < |next.bids| ==> LimitOrder_isValid(next.bids[i]))
    && (forall i :: 0 <= i < |next.asks| ==> LimitOrder_isValid(next.asks[i]))
{
  match order.side {
    case buy() => {
      MatchBuySoundAndConservesQty(order, book.asks);
      var (_, _, rem) := matchBuyAgainstAsks(order, book.asks);
      if rem.Some? {
        InsertBidSortedPreservesPriority(book.bids, rem.value);
      }
    }
    case sell() => {
      MatchSellSoundAndConservesQty(order, book.bids);
      var (_, _, rem) := matchSellAgainstBids(order, book.bids);
      if rem.Some? {
        InsertAskSortedPreservesPriority(book.asks, rem.value);
      }
    }
  }
}
