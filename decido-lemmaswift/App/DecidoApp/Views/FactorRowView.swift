import DecisionCore
import SwiftUI

/// A single mixed Pro/Con factor row with one-tap polarity toggle and inline 5-tier importance picker.
struct FactorRowView: View {
  let factor: DecisionFactor
  let onToggleKind: () -> Void
  let onSelectImportance: (Importance) -> Void
  let onTapEdit: () -> Void

  private var kindColor: Color {
    DecidoTheme.color(for: factor.kind)
  }

  private var importanceColor: Color {
    DecidoTheme.color(for: factor.importance)
  }

  var body: some View {
    HStack(alignment: .center, spacing: 12) {
      // One-tap Pro (+) / Con (-) toggle button
      Button(action: onToggleKind) {
        ZStack {
          Circle()
            .fill(kindColor.opacity(0.15))
            .frame(width: 34, height: 34)
          Image(systemName: factor.kind == .pro ? "plus" : "minus")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(kindColor)
        }
      }
      .buttonStyle(.plain)
      .accessibilityLabel(factor.kind == .pro ? "Pro, tap to switch to Con" : "Con, tap to switch to Pro")

      // Factor text & optional notes
      Button(action: onTapEdit) {
        VStack(alignment: .leading, spacing: 3) {
          Text(factor.text)
            .font(.body.weight(.medium))
            .foregroundStyle(.primary)
            .multilineTextAlignment(.leading)

          if !factor.notes.isEmpty {
            Text(factor.notes)
              .font(.caption)
              .foregroundStyle(.secondary)
              .lineLimit(2)
              .multilineTextAlignment(.leading)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)

      // Inline 5-tier importance menu + signed contribution
      VStack(alignment: .trailing, spacing: 4) {
        Menu {
          ForEach(Importance.allCases, id: \.self) { tier in
            Button {
              onSelectImportance(tier)
            } label: {
              Label {
                Text(tierMenuTitle(tier))
              } icon: {
                Image(systemName: DecidoTheme.symbol(for: tier))
              }
            }
          }
        } label: {
          HStack(spacing: 4) {
            Image(systemName: DecidoTheme.symbol(for: factor.importance))
              .font(.caption2)
            Text(factor.importance.compactTitle)
              .font(.caption.weight(.semibold))
          }
          .padding(.horizontal, 9)
          .padding(.vertical, 5)
          .background(importanceColor.opacity(0.14), in: Capsule())
          .foregroundStyle(importanceColor)
        }
        .accessibilityLabel("Importance: \(factor.importance.displayTitle)")

        Text(DecidoTheme.factorContributionText(factor))
          .font(.caption2.monospacedDigit().weight(.bold))
          .foregroundStyle(factor.isDealBreakerVeto ? DecidoTheme.color(for: .dealBreaker) : kindColor)
      }
    }
    .padding(.vertical, 4)
  }

  private func tierMenuTitle(_ tier: Importance) -> String {
    switch tier {
    case .dealBreaker:
      return "Deal Breaker (Veto Con)"
    case .low:
      return "Low (±1)"
    case .medium:
      return "Medium (±2)"
    case .high:
      return "High (±3)"
    case .must:
      return "Must (Priority Pro +5)"
    }
  }
}
