import DecisionCore
import SwiftUI

enum DecidoTheme {
  static let optionA = Color(red: 0.31, green: 0.27, blue: 0.90)     // Indigo
  static let optionB = Color(red: 0.05, green: 0.58, blue: 0.53)     // Teal
  static let pro = Color(red: 0.06, green: 0.65, blue: 0.45)         // Emerald
  static let con = Color(red: 0.88, green: 0.11, blue: 0.28)         // Rose

  static func color(for side: OptionSide) -> Color {
    switch side {
    case .optionA: return optionA
    case .optionB: return optionB
    }
  }

  static func color(for kind: FactorKind) -> Color {
    switch kind {
    case .pro: return pro
    case .con: return con
    }
  }

  static func color(for importance: Importance) -> Color {
    switch importance {
    case .dealBreaker:
      return Color(red: 0.84, green: 0.10, blue: 0.22)
    case .low:
      return Color.secondary
    case .medium:
      return Color(red: 0.15, green: 0.49, blue: 0.92)
    case .high:
      return Color(red: 0.90, green: 0.52, blue: 0.05)
    case .must:
      return Color(red: 0.58, green: 0.22, blue: 0.88)
    }
  }

  static func symbol(for importance: Importance) -> String {
    switch importance {
    case .dealBreaker:
      return "exclamationmark.octagon.fill"
    case .low:
      return "circle"
    case .medium:
      return "circle.inset.filled"
    case .high:
      return "flame.fill"
    case .must:
      return "star.fill"
    }
  }

  static func signedScoreText(_ value: Int) -> String {
    if value > 0 { return "+\(value)" }
    return "\(value)"
  }

  static func factorContributionText(_ factor: DecisionFactor) -> String {
    if factor.isDealBreakerVeto {
      return "VETO"
    }
    if factor.isMustHave {
      return "+5 ★"
    }
    return signedScoreText(factor.signedWeight)
  }
}
