import DecisionCore
import SwiftUI

/// Side-by-side Score Breakdown and verified "What Would Flip It?" sensitivity view.
struct InsightsView: View {
  let decision: Decision
  let report: SensitivityReport
  let onRemoveFactor: (OptionSide, Int) -> Void

  var body: some View {
    ScrollView {
      VStack(spacing: 16) {
        whatWouldFlipCard
        scoreBreakdownCard
        decisiveFactorsCard
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 12)
    }
    .background(Color(.systemGroupedBackground))
  }

  // MARK: - What Would Flip It? Summary

  private var whatWouldFlipCard: some View {
    VStack(alignment: .leading, spacing: 10) {
      Label("What Would Flip It?", systemImage: "arrow.triangle.2.circlepath")
        .font(.headline)

      switch report.threshold {
      case .alreadyTied:
        Text("Both options are completely balanced right now. Adding any single **Low** pro (or removing any **Low** con) breaks the tie immediately.")
          .font(.subheadline)
          .foregroundStyle(.secondary)

      case .resolveDealBreakers(let trailingSide, let delta):
        let trailingName = decision.option(for: trailingSide).name
        let plural = delta == 1 ? "Deal Breaker" : "Deal Breakers"
        Text("**\(trailingName)** is currently blocked by **\(delta) more \(plural)**. Resolving or downgrading \(delta == 1 ? "that blocker" : "those blockers") removes the veto.")
          .font(.subheadline)
          .foregroundStyle(.secondary)

      case .closeMustGap(let trailingSide, let mustDelta):
        let trailingName = decision.option(for: trailingSide).name
        let leaderName = decision.option(for: trailingSide.opposite).name
        let plural = mustDelta == 1 ? "Must-have" : "Must-haves"
        Text("**\(leaderName)** leads by **\(mustDelta) \(plural)**. **\(trailingName)** needs **\(mustDelta) more \(plural)** (or **\(leaderName)** losing \(mustDelta)) to overcome the Must-have tier.")
          .font(.subheadline)
          .foregroundStyle(.secondary)

      case .closeScoreGap(let trailingSide, let pointsToTie, let pointsToWin):
        let trailingName = decision.option(for: trailingSide).name
        let combo = SensitivityAnalyzer.minimalWeightCombo(for: pointsToWin)
        VStack(alignment: .leading, spacing: 8) {
          Text("**\(trailingName)** needs **+\(pointsToTie) pts** to tie, or **+\(pointsToWin) pts** to take the lead.")
            .font(.subheadline)
            .foregroundStyle(.secondary)

          HStack(spacing: 8) {
            Image(systemName: "lightbulb.fill")
              .foregroundStyle(Color.amberAccent)
            Text("Minimal flip: \(comboDescription(combo)) on \(trailingName).")
              .font(.caption.weight(.medium))
          }
          .padding(10)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
      }
    }
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
  }

  // MARK: - Score Breakdown Card

  private var scoreBreakdownCard: some View {
    let a = report.baseline.tallyA
    let b = report.baseline.tallyB

    return VStack(alignment: .leading, spacing: 12) {
      Label("Score Breakdown", systemImage: "chart.bar.xaxis")
        .font(.headline)

      HStack {
        Text("Metric")
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
          .frame(maxWidth: .infinity, alignment: .leading)
        Text(decision.optionA.name)
          .font(.caption.weight(.semibold))
          .foregroundStyle(DecidoTheme.optionA)
          .lineLimit(1)
          .frame(width: 82, alignment: .trailing)
        Text(decision.optionB.name)
          .font(.caption.weight(.semibold))
          .foregroundStyle(DecidoTheme.optionB)
          .lineLimit(1)
          .frame(width: 82, alignment: .trailing)
      }

      Divider()

      breakdownRow(
        "Net Score",
        valueA: DecidoTheme.signedScoreText(a.netScore),
        valueB: DecidoTheme.signedScoreText(b.netScore),
        bold: true
      )
      breakdownRow(
        "Pros",
        valueA: "+\(a.proPoints) (\(a.proCount))",
        valueB: "+\(b.proPoints) (\(b.proCount))",
        tint: DecidoTheme.pro
      )
      breakdownRow(
        "Cons",
        valueA: "−\(a.conPoints) (\(a.conCount))",
        valueB: "−\(b.conPoints) (\(b.conCount))",
        tint: DecidoTheme.con
      )

      Divider()

      breakdownRow("Deal Breakers", valueA: "\(a.dealBreakerCount)", valueB: "\(b.dealBreakerCount)", tint: DecidoTheme.color(for: .dealBreaker))
      breakdownRow("Must-Haves", valueA: "\(a.mustCount)", valueB: "\(b.mustCount)", tint: DecidoTheme.color(for: .must))
      breakdownRow("High (±3)", valueA: "\(a.highCount)", valueB: "\(b.highCount)")
      breakdownRow("Medium (±2)", valueA: "\(a.mediumCount)", valueB: "\(b.mediumCount)")
      breakdownRow("Low (±1)", valueA: "\(a.lowCount)", valueB: "\(b.lowCount)")
    }
    .padding(16)
    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
  }

  private func breakdownRow(
    _ title: String,
    valueA: String,
    valueB: String,
    tint: Color? = nil,
    bold: Bool = false
  ) -> some View {
    HStack {
      Text(title)
        .font(bold ? .subheadline.weight(.semibold) : .subheadline)
        .foregroundStyle(tint ?? .primary)
        .frame(maxWidth: .infinity, alignment: .leading)
      Text(valueA)
        .font((bold ? Font.subheadline.weight(.bold) : Font.subheadline).monospacedDigit())
        .frame(width: 82, alignment: .trailing)
      Text(valueB)
        .font((bold ? Font.subheadline.weight(.bold) : Font.subheadline).monospacedDigit())
        .frame(width: 82, alignment: .trailing)
    }
  }

  // MARK: - Single-Factor Flip Triggers

  private var decisiveFactorsCard: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Label("Single-Factor Tipping Points", systemImage: "bolt.fill")
          .font(.headline)
        Spacer()
        Text("\(report.singleFactorFlips.count)")
          .font(.caption.monospacedDigit().weight(.semibold))
          .padding(.horizontal, 8)
          .padding(.vertical, 3)
          .background(Color(.tertiarySystemFill), in: Capsule())
      }

      if report.singleFactorFlips.isEmpty {
        Text("No single factor alone would change the current verdict — the lead is structurally resilient.")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      } else {
        Text("Removing any one of these factors immediately shifts the verdict (you can undo anytime).")
          .font(.caption)
          .foregroundStyle(.secondary)

        ForEach(Array(report.singleFactorFlips.enumerated()), id: \.offset) { _, flip in
          let option = decision.option(for: flip.side)
          if option.factors.indices.contains(flip.factorIndex) {
            let factor = option.factors[flip.factorIndex]
            HStack(alignment: .center, spacing: 10) {
              VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                  Text(option.name)
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(DecidoTheme.color(for: flip.side).opacity(0.15), in: Capsule())
                    .foregroundStyle(DecidoTheme.color(for: flip.side))

                  Text(flip.reversesWinner ? "Flips Winner" : "Changes Verdict")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(flip.reversesWinner ? DecidoTheme.con : .secondary)
                }

                Text(factor.text)
                  .font(.subheadline.weight(.medium))

                Text("Removing this → \(winnerLabel(flip.newWinner))")
                  .font(.caption)
                  .foregroundStyle(.secondary)
              }

              Spacer(minLength: 8)

              Button("Remove") {
                onRemoveFactor(flip.side, flip.factorIndex)
              }
              .font(.caption.weight(.semibold))
              .buttonStyle(.bordered)
              .tint(DecidoTheme.color(for: flip.side))
            }
            .padding(12)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
          }
        }
      }
    }
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
  }

  private func winnerLabel(_ winner: VerdictWinner) -> String {
    switch winner {
    case .optionA: return "\(decision.optionA.name) wins"
    case .optionB: return "\(decision.optionB.name) wins"
    case .tie: return "Dead Heat"
    }
  }

  private func comboDescription(_ combo: (Int, Int, Int)) -> String {
    var parts: [String] = []
    if combo.0 > 0 { parts.append("\(combo.0) High") }
    if combo.1 > 0 { parts.append("\(combo.1) Medium") }
    if combo.2 > 0 { parts.append("\(combo.2) Low") }
    if parts.isEmpty { return "1 Low" }
    return parts.joined(separator: " + ")
  }
}

private extension Color {
  static let amberAccent = Color(red: 0.90, green: 0.52, blue: 0.05)
}
