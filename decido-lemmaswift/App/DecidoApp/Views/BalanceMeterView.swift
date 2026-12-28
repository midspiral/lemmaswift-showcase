import DecisionCore
import SwiftUI

/// Animated live balance meter and verdict banner comparing Option A vs Option B.
struct BalanceMeterView: View {
  let decision: Decision
  let comparison: DecisionComparison
  var compact: Bool = false

  private var winnerName: String {
    switch comparison.winner {
    case .optionA:
      return decision.optionA.name
    case .optionB:
      return decision.optionB.name
    case .tie:
      return "Dead Heat"
    }
  }

  private var winnerColor: Color {
    switch comparison.winner {
    case .optionA:
      return DecidoTheme.optionA
    case .optionB:
      return DecidoTheme.optionB
    case .tie:
      return .secondary
    }
  }

  private var reasonLabel: String {
    switch comparison.reason {
    case .dealBreakerVeto:
      return "Deal Breaker Veto"
    case .mustHaveAdvantage:
      let delta = abs(comparison.tallyA.mustCount - comparison.tallyB.mustCount)
      return "Must-Have Lead (+\(delta))"
    case .weightedScoreLead:
      return "Weighted Lead (+\(comparison.scoreMargin) pts)"
    case .tied:
      return "Balanced Tie"
    }
  }

  private var reasonIcon: String {
    switch comparison.reason {
    case .dealBreakerVeto:
      return "exclamationmark.octagon.fill"
    case .mustHaveAdvantage:
      return "star.fill"
    case .weightedScoreLead:
      return "scalemass.fill"
    case .tied:
      return "equal.circle.fill"
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: compact ? 8 : 12) {
      HStack(alignment: .firstTextBaseline, spacing: 8) {
        VStack(alignment: .leading, spacing: 2) {
          Text(comparison.winner == .tie ? "Currently Tied" : "Leaning Toward")
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
          Text(winnerName)
            .font(compact ? .headline : .title3.bold())
            .foregroundStyle(winnerColor)
            .lineLimit(1)
        }
        Spacer(minLength: 8)
        Label(reasonLabel, systemImage: reasonIcon)
          .font(.caption.weight(.semibold))
          .padding(.horizontal, 10)
          .padding(.vertical, 5)
          .background(winnerColor.opacity(0.14), in: Capsule())
          .foregroundStyle(winnerColor)
      }

      // Dual-color animated balance meter with center equilibrium tick
      GeometryReader { geo in
        let totalWidth = max(geo.size.width, 1)
        let ratioA = CGFloat(comparison.balancePercentA) / 100.0
        let widthA = totalWidth * ratioA

        ZStack(alignment: .leading) {
          Capsule()
            .fill(DecidoTheme.optionB.opacity(0.85))
          Capsule()
            .fill(DecidoTheme.optionA.opacity(0.92))
            .frame(width: max(0, widthA))
          // Center equilibrium notch
          Rectangle()
            .fill(Color(.systemBackground))
            .frame(width: 2.5, height: compact ? 10 : 14)
            .offset(x: totalWidth * 0.5 - 1.25)
        }
        .clipShape(Capsule())
        .animation(.spring(response: 0.42, dampingFraction: 0.82), value: comparison.balancePercentA)
      }
      .frame(height: compact ? 10 : 14)

      HStack {
        HStack(spacing: 5) {
          Circle()
            .fill(DecidoTheme.optionA)
            .frame(width: 8, height: 8)
          Text(decision.optionA.name)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
          Text("\(comparison.balancePercentA)%")
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
          if !compact {
            Text("(\(DecidoTheme.signedScoreText(comparison.tallyA.netScore)))")
              .font(.caption.monospacedDigit().weight(.medium))
              .foregroundStyle(DecidoTheme.optionA)
          }
        }
        Spacer(minLength: 8)
        HStack(spacing: 5) {
          if !compact {
            Text("(\(DecidoTheme.signedScoreText(comparison.tallyB.netScore)))")
              .font(.caption.monospacedDigit().weight(.medium))
              .foregroundStyle(DecidoTheme.optionB)
          }
          Text("\(comparison.balancePercentB)%")
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
          Text(decision.optionB.name)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
          Circle()
            .fill(DecidoTheme.optionB)
            .frame(width: 8, height: 8)
        }
      }

      if comparison.bothHaveDealBreakers && !compact {
        Label(
          "Both options have Deal Breakers — resolve blockers before committing.",
          systemImage: "exclamationmark.triangle.fill"
        )
        .font(.caption.weight(.medium))
        .foregroundStyle(DecidoTheme.color(for: .dealBreaker))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
          DecidoTheme.color(for: .dealBreaker).opacity(0.10),
          in: RoundedRectangle(cornerRadius: 8)
        )
      }
    }
    .padding(compact ? 12 : 16)
    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
  }
}
