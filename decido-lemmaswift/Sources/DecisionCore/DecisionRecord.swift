import Foundation

/// Persisted wrapper around a verified `Decision`, carrying wall-clock timestamps
/// outside the pure deterministic verification boundary (`compilationSources`).
public struct DecisionRecord: Codable, Equatable, Hashable, Identifiable, Sendable {
  public var id: UUID { decision.id }
  public var decision: Decision
  public var createdAt: Date
  public var updatedAt: Date

  public init(
    decision: Decision,
    createdAt: Date = Date(),
    updatedAt: Date = Date()
  ) {
    self.decision = decision
    self.createdAt = createdAt
    self.updatedAt = updatedAt
  }
}

public extension DecisionFactor {
  init(
    id: UUID = UUID(),
    text: String,
    kind: FactorKind,
    importance: Importance
  ) {
    self.init(id: id, text: text, notes: "", kind: kind, importance: importance)
  }
}

public extension DecisionOption {
  init(name: String, factors: [DecisionFactor] = []) {
    self.init(name: name, subtitle: "", factors: factors)
  }
}

public extension Decision {
  init(
    id: UUID = UUID(),
    title: String,
    optionA: DecisionOption,
    optionB: DecisionOption
  ) {
    self.init(id: id, title: title, question: "", optionA: optionA, optionB: optionB)
  }
}

public extension Importance {
  /// Short display name for UI pills and sheets.
  var displayTitle: String {
    switch self {
    case .dealBreaker:
      return "Deal Breaker"
    case .low:
      return "Low"
    case .medium:
      return "Medium"
    case .high:
      return "High"
    case .must:
      return "Must"
    }
  }

  /// Compact badge label for tight spaces.
  var compactTitle: String {
    switch self {
    case .dealBreaker:
      return "Deal Breaker"
    case .low:
      return "Low"
    case .medium:
      return "Med"
    case .high:
      return "High"
    case .must:
      return "Must"
    }
  }

  /// Concise explanation of how this importance tier affects the verdict.
  var explanation: String {
    switch self {
    case .dealBreaker:
      return "Hard veto con — disqualifies this option unless the other option also has deal breakers."
    case .low:
      return "Minor factor (±1 pt) for tie-breaking and light preferences."
    case .medium:
      return "Meaningful factor (±2 pts) that noticeably moves the balance."
    case .high:
      return "Major factor (±3 pts) carrying strong weight in the score."
    case .must:
      return "Non-negotiable pro (+5 pts) — prioritized ahead of regular weighted points."
    }
  }
}
