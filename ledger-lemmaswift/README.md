# ledger-lemmaswift — Overflow-Checked Double-Entry Ledger & Price-Time Limit Order Book

A standalone Swift 6 case study proving **exact conservation of value**, **64-bit signed integer overflow freedom (`swiftChecked`)**, **strict price-time priority**, and **order quantity conservation** using [LemmaSwift](../LemmaSwift) (`integerModel = "swiftChecked"`, `textProfile = "opaque"`) and Dafny 4.11 with **zero axioms** and **zero `dafny audit` findings**.

## Verified Swift Modules (`Sources/LedgerCore/`)

- [`DoubleEntryLedger.swift`](Sources/LedgerCore/DoubleEntryLedger.swift): `Account` & `Ledger` (`transfer`, `placeHold`, `releaseHold`, `settleHeld`, `splitPayment`) — all 64-bit overflow-checked.
- [`OrderBook.swift`](Sources/LedgerCore/OrderBook.swift): `LimitOrder`, `TradeFill`, `OrderBook` (`insertBidSorted`, `insertAskSorted`, `matchBuyAgainstAsks`, `matchSellAgainstBids`, `submitOrder`).

## Machine-Checked Proofs (`Proofs/LedgerCore/ConservationAndPriorityProofs.dfy`)

1. **Exact Conservation of Money**: `TransferConservesTotalSupply`, `PlaceHoldConservesTotalSupply`, `ReleaseHoldConservesTotalSupply`, `SettleHeldConservesTotalSupply`, `SplitPaymentConservesTotalSupply`.
2. **Nonlinear 64-Bit Overflow Freedom**: `ValidOrderNotionalBounded` proves `1 <= price * quantity <= 1_000_000_000_000` inductively.
3. **Price-Time Priority & Quantity Conservation**: `InsertBid/AskSortedPreservesPriority`, `MatchBuy/SellSoundAndConservesQty`, `SubmitOrderPreservesPriorityAndValidity`.

## Run Verification, Tests & Live SwiftUI Trading Blotter

```bash
./verify.sh                # lemmaswift check (swiftChecked) + dafny audit + freshness + build + LedgerCoreTests
./scripts/run-app.sh       # build, sign, and launch .build/TradingBlotter.app
```
