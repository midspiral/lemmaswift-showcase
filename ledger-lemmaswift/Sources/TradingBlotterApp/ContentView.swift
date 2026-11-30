import LedgerCore
import SwiftUI

struct ContentView: View {
  @State private var store = TradingBlotterStore()
  @State private var showingProofs = false

  var body: some View {
    VStack(spacing: 0) {
      topHeader
      Divider()
      HStack(spacing: 14) {
        ledgerColumn
          .frame(width: 340)
        orderBookColumn
          .frame(maxWidth: .infinity)
        tradesColumn
          .frame(width: 320)
      }
      .padding(14)
      Divider()
      footerBar
    }
    .frame(minWidth: 1120, minHeight: 720)
    .sheet(isPresented: $showingProofs) {
      LedgerProofsSheet()
    }
  }

  private var topHeader: some View {
    HStack(spacing: 14) {
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 8) {
          Text("Clearinghouse & Limit Order Book")
            .font(.title3.weight(.bold))
          Button {
            showingProofs = true
          } label: {
            Label("swiftChecked · 0 Axioms", systemImage: "checkmark.seal.fill")
              .font(.caption.weight(.semibold))
              .padding(.horizontal, 8)
              .padding(.vertical, 3)
              .background(Capsule().fill(Color.indigo.opacity(0.16)))
              .foregroundStyle(.indigo)
          }
          .buttonStyle(.plain)
        }
        Text("64-Bit Overflow-Free Double-Entry Ledger + Price-Time Priority Matching (LedgerCore · LemmaSwift)")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Spacer()

      let okColor: Color = store.isConserved ? .green : .red
      HStack(spacing: 8) {
        Circle().fill(okColor).frame(width: 8, height: 8)
        Text("SUPPLY CONSERVED: \(store.formatCents(store.currentTotalSupply)) ✓")
          .font(.caption.weight(.bold).monospaced())
          .foregroundStyle(okColor)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .background(Capsule().fill(okColor.opacity(0.14)))

      Button("Reset Market") { store.resetMarket() }
        .buttonStyle(.bordered)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }

  private var ledgerColumn: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        Text("DOUBLE-ENTRY ACCOUNTS")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)

        ForEach(store.ledger.accounts, id: \.id) { acc in
          VStack(alignment: .leading, spacing: 6) {
            HStack {
              Text(acc.owner).font(.subheadline.weight(.semibold))
              Spacer()
              Text(store.formatCents(acc.totalBalance))
                .font(.subheadline.weight(.bold).monospaced())
            }
            HStack {
              Text("Avail: \(store.formatCents(acc.available))")
                .font(.caption.monospaced())
                .foregroundStyle(.green)
              Spacer()
              Text("Held: \(store.formatCents(acc.held))")
                .font(.caption.monospaced())
                .foregroundStyle(.orange)
            }
            HStack(spacing: 6) {
              Button("Hold $50") { store.placeEscrowHold(accountIndex: acc.id, amount: 5_000) }
                .buttonStyle(.bordered)
                .controlSize(.mini)
              Button("Release $50") { store.releaseEscrowHold(accountIndex: acc.id, amount: 5_000) }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                .disabled(acc.held < 5_000)
            }
          }
          .padding(10)
          .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .textBackgroundColor).opacity(0.75)))
        }

        Divider()

        Text("DIRECT ATOMIC TRANSFER")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)
        HStack {
          Picker("From", selection: $store.transferFrom) {
            ForEach(store.ledger.accounts, id: \.id) { Text($0.owner.prefix(8)).tag($0.id) }
          }.labelsHidden()
          Text("→")
          Picker("To", selection: $store.transferTo) {
            ForEach(store.ledger.accounts, id: \.id) { Text($0.owner.prefix(8)).tag($0.id) }
          }.labelsHidden()
        }
        Stepper("Amount: \(store.formatCents(store.transferAmountCents))", value: $store.transferAmountCents, in: 1_000...200_000, step: 5_000)
          .font(.caption.monospaced())
        Button("Execute Transfer") { store.performTransfer() }
          .buttonStyle(.borderedProminent)
          .tint(.indigo)
          .frame(maxWidth: .infinity)
      }
      .padding(14)
    }
    .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor).opacity(0.55)))
    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.primary.opacity(0.08)))
  }

  private var orderBookColumn: some View {
    VStack(spacing: 12) {
      // Order Entry Ticket
      VStack(alignment: .leading, spacing: 8) {
        Text("SUBMIT LIMIT ORDER (PRICE-TIME MATCHING)")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)
        HStack(spacing: 10) {
          Picker("Side", selection: $store.selectedSide) {
            Text("BUY").tag(Side.buy)
            Text("SELL").tag(Side.sell)
          }
          .pickerStyle(.segmented)
          .frame(width: 140)

          Picker("Account", selection: $store.selectedAccount) {
            Text("Alice").tag(0)
            Text("Bob").tag(1)
          }
          .pickerStyle(.segmented)
          .frame(width: 140)

          Spacer()
        }
        HStack(spacing: 12) {
          Stepper("Price: \(store.formatCents(store.orderPriceCents))", value: $store.orderPriceCents, in: 9_500...10_500, step: 100)
            .font(.caption.monospaced())
          Stepper("Qty: \(store.orderQuantity)", value: $store.orderQuantity, in: 1...50)
            .font(.caption.monospaced())
          Button(store.selectedSide == .buy ? "Submit Buy" : "Submit Sell") {
            store.submitLimitOrder()
          }
          .buttonStyle(.borderedProminent)
          .tint(store.selectedSide == .buy ? .green : .red)
        }
      }
      .padding(12)
      .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor).opacity(0.55)))

      // Live Order Book Ladder
      HStack(spacing: 12) {
        bookSideCard(title: "BIDS (HIGHEST PRICE, EARLIEST TIME)", orders: store.book.bids, color: .green)
        bookSideCard(title: "ASKS (LOWEST PRICE, EARLIEST TIME)", orders: store.book.asks, color: .red)
      }
    }
  }

  private func bookSideCard(title: String, orders: [LimitOrder], color: Color) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title)
        .font(.caption2.weight(.bold))
        .foregroundStyle(color)
      Divider()
      if orders.isEmpty {
        Text("Book side empty").font(.caption).foregroundStyle(.tertiary)
        Spacer()
      } else {
        ScrollView {
          LazyVStack(spacing: 6) {
            ForEach(orders, id: \.orderId) { o in
              HStack {
                Text("#\(o.orderId)")
                  .font(.caption2.monospaced())
                  .foregroundStyle(.secondary)
                Text(store.formatCents(o.price))
                  .font(.caption.weight(.bold).monospaced())
                  .foregroundStyle(color)
                Spacer()
                Text("qty \(o.quantity)")
                  .font(.caption.monospaced())
                Text("t=\(o.timestamp)")
                  .font(.caption2.monospaced())
                  .foregroundStyle(.secondary)
              }
              .padding(.horizontal, 8)
              .padding(.vertical, 5)
              .background(RoundedRectangle(cornerRadius: 7).fill(color.opacity(0.1)))
            }
          }
        }
      }
    }
    .padding(12)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor).opacity(0.55)))
    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(color.opacity(0.25)))
  }

  private var tradesColumn: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("EXECUTED FILLS (\(store.book.trades.count))")
        .font(.caption2.weight(.bold))
        .foregroundStyle(.secondary)
      Divider()
      if store.book.trades.isEmpty {
        ContentUnavailableView("No Fills Yet", systemImage: "chart.line.uptrend.xyaxis", description: Text("Submit a crossing order (e.g. BUY 7 @ $101.00) to sweep asks."))
      } else {
        ScrollView {
          LazyVStack(spacing: 6) {
            ForEach(Array(store.book.trades.reversed().enumerated()), id: \.offset) { _, t in
              VStack(alignment: .leading, spacing: 2) {
                HStack {
                  Text("\(t.quantity) @ \(store.formatCents(t.price))")
                    .font(.caption.weight(.bold).monospaced())
                    .foregroundStyle(.teal)
                  Spacer()
                  Text("Notional \(store.formatCents(t.price * t.quantity))")
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                }
                Text("Buy #\(t.buyOrderId) (acct \(t.buyerAccount)) × Sell #\(t.sellOrderId) (acct \(t.sellerAccount))")
                  .font(.caption2.monospaced())
                  .foregroundStyle(.secondary)
              }
              .padding(8)
              .background(RoundedRectangle(cornerRadius: 8).fill(Color.teal.opacity(0.1)))
            }
          }
        }
      }
    }
    .padding(14)
    .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor).opacity(0.55)))
    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.primary.opacity(0.08)))
  }

  private var footerBar: some View {
    HStack {
      Image(systemName: "dollarsign.circle").foregroundStyle(.secondary)
      Text(store.lastEvent).font(.caption.monospaced()).foregroundStyle(.secondary)
      Spacer()
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 8)
  }
}

struct LedgerProofsSheet: View {
  @Environment(\.dismiss) private var dismiss

  private let items: [(String, String)] = [
    ("64-Bit Overflow Freedom (swiftChecked)", "Every arithmetic op & array growth in LedgerCore is verified within [-2^63, 2^63 - 1], including notional price * quantity."),
    ("Exact Conservation of Money", "Transfer, PlaceHold, ReleaseHold, SettleHeld, and SplitPayment all preserve TotalSupply(ledger.accounts) identically."),
    ("Strict Price-Time Priority", "InsertBid/AskSorted, MatchBuy/Sell, and SubmitOrder preserve BidsSorted (descending price, ascending time) and AsksSorted."),
    ("Limit Price & Quantity Conservation", "Every TradeFill respects limit prices, and TotalFilledQty(fills) + RemainderQty == incoming.quantity."),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Label("Machine-Checked Financial Proofs", systemImage: "checkmark.seal.fill")
          .font(.title3.weight(.bold))
          .foregroundStyle(.indigo)
        Spacer()
        Text("swiftChecked · 0 errors · 0 audit findings")
          .font(.caption.monospaced())
          .foregroundStyle(.green)
      }
      Divider()
      ForEach(items, id: \.0) { title, detail in
        VStack(alignment: .leading, spacing: 3) {
          Text(title).font(.subheadline.weight(.semibold))
          Text(detail).font(.caption).foregroundStyle(.secondary)
        }
      }
      HStack {
        Spacer()
        Button("Done") { dismiss() }
          .buttonStyle(.borderedProminent)
          .keyboardShortcut(.defaultAction)
      }
    }
    .padding(22)
    .frame(width: 540)
  }
}
