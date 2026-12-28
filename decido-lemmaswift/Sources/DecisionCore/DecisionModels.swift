import Foundation

/// Explicit domain bounds for DecisionCore.
/// Keeping factor counts and weights within these bounds allows LemmaSwift
/// (`swiftChecked`) to prove 64-bit `Int` overflow freedom across every
/// scoring, comparison, editing, and sensitivity-analysis operation.
public enum DecisionLimits {
  public static let maxFactorsPerOption: Int = 100
  public static let maxFactorWeight: Int = 5
  public static let maxOptionScore: Int = 500
  public static let maxHistoryEntries: Int = 50
}

/// Whether a factor argues for (`pro`) or against (`con`) an option.
public enum FactorKind: String, Codable, Equatable, Hashable, CaseIterable, Sendable {
  case pro
  case con
}

/// Five-tier importance scale ordered from hard negative veto to hard positive priority:
/// `dealBreaker`, `low`, `medium`, `high`, `must`.
public enum Importance: String, Codable, Equatable, Hashable, CaseIterable, Sendable {
  case dealBreaker
  case low
  case medium
  case high
  case must

  /// Positive numeric weight magnitude for this importance tier.
  //@ verify
  //@ pure
  //@ ensures \result >= 1 && \result <= DecisionLimits.maxFactorWeight
  public var weight: Int {
    switch self {
    case .dealBreaker:
      return 5
    case .low:
      return 1
    case .medium:
      return 2
    case .high:
      return 3
    case .must:
      return 5
    }
  }
}

/// Identifies one of the two options being compared in a decision.
public enum OptionSide: String, Codable, Equatable, Hashable, CaseIterable, Sendable {
  case optionA
  case optionB

  /// Returns the opposing side.
  //@ verify
  //@ pure
  //@ ensures \result != self
  public var opposite: OptionSide {
    switch self {
    case .optionA:
      return .optionB
    case .optionB:
      return .optionA
    }
  }
}

/// Typed domain errors thrown by verified `DecisionEditor` operations.
public enum DecisionError: Error, Equatable, Hashable, Sendable {
  case tooManyFactors
  case duplicateFactorId
  case indexOutOfBounds
  case invalidTargetIndex
}

/// One pro or con factor attached to an option, with its importance tier.
public struct DecisionFactor: Codable, Equatable, Hashable, Sendable {
  public let id: UUID
  public let text: String
  public let notes: String
  public let kind: FactorKind
  public let importance: Importance

  public init(
    id: UUID,
    text: String,
    notes: String,
    kind: FactorKind,
    importance: Importance
  ) {
    self.id = id
    self.text = text
    self.notes = notes
    self.kind = kind
    self.importance = importance
  }

  /// True when this factor acts as a hard veto (a `con` marked `dealBreaker`).
  //@ verify
  //@ pure
  public var isDealBreakerVeto: Bool {
    kind == .con && importance == .dealBreaker
  }

  /// True when this factor acts as a hard must-have priority (a `pro` marked `must`).
  //@ verify
  //@ pure
  public var isMustHave: Bool {
    kind == .pro && importance == .must
  }

  /// True when extreme importance tiers match their natural polarity
  /// (`dealBreaker` on `.con`, `must` on `.pro`).
  //@ verify
  //@ pure
  public var isCanonical: Bool {
    (importance == .dealBreaker ? kind == .con : true)
      && (importance == .must ? kind == .pro : true)
  }

  /// Signed score contribution (`+weight` for pros, `-weight` for cons).
  //@ verify
  //@ pure
  //@ ensures \result >= -DecisionLimits.maxFactorWeight
  //@ ensures \result <= DecisionLimits.maxFactorWeight
  //@ ensures kind == .pro ==> \result == importance.weight
  //@ ensures kind == .con ==> \result == -importance.weight
  public var signedWeight: Int {
    switch kind {
    case .pro:
      return importance.weight
    case .con:
      return -importance.weight
    }
  }

  /// Returns an updated factor with the requested importance tier, automatically
  /// aligning `dealBreaker` to `.con` and `must` to `.pro` while preserving
  /// the existing polarity for `low`, `medium`, and `high`.
  //@ verify
  //@ pure
  //@ ensures \result.id == self.id
  //@ ensures \result.text == self.text
  //@ ensures \result.notes == self.notes
  //@ ensures \result.importance == newImportance
  //@ ensures \result.isCanonical
  //@ ensures newImportance == .dealBreaker ==> \result.isDealBreakerVeto
  //@ ensures newImportance == .must ==> \result.isMustHave
  public func withImportance(_ newImportance: Importance) -> DecisionFactor {
    let resolvedKind: FactorKind
    switch newImportance {
    case .dealBreaker:
      resolvedKind = .con
    case .must:
      resolvedKind = .pro
    case .low, .medium, .high:
      resolvedKind = kind
    }
    return DecisionFactor(
      id: id,
      text: text,
      notes: notes,
      kind: resolvedKind,
      importance: newImportance
    )
  }

  /// Flips `.pro` <-> `.con`, mapping `.dealBreaker` <-> `.must` cleanly so the
  /// resulting factor remains canonical.
  //@ verify
  //@ pure
  //@ ensures \result.id == self.id
  //@ ensures \result.text == self.text
  //@ ensures \result.notes == self.notes
  //@ ensures \result.kind != self.kind
  //@ ensures \result.isCanonical
  public func toggledKind() -> DecisionFactor {
    let nextKind: FactorKind = kind == .pro ? .con : .pro
    let nextImportance: Importance
    switch nextKind {
    case .pro:
      nextImportance = importance == .dealBreaker ? .must : importance
    case .con:
      nextImportance = importance == .must ? .dealBreaker : importance
    }
    return DecisionFactor(
      id: id,
      text: text,
      notes: notes,
      kind: nextKind,
      importance: nextImportance
    )
  }
}

/// One candidate option with a mixed ordered list of pros and cons.
public struct DecisionOption: Codable, Equatable, Hashable, Sendable {
  public let name: String
  public let subtitle: String
  public let factors: [DecisionFactor]

  public init(
    name: String,
    subtitle: String,
    factors: [DecisionFactor]
  ) {
    self.name = name
    self.subtitle = subtitle
    self.factors = factors
  }

  /// Structural validity invariant: factor count stays within verified bounds.
  //@ verify
  //@ pure
  public var isValid: Bool {
    factors.count <= DecisionLimits.maxFactorsPerOption
  }
}

/// A two-option decision containing both options and their mixed pro/con lists.
public struct Decision: Codable, Equatable, Hashable, Sendable {
  public let id: UUID
  public let title: String
  public let question: String
  public let optionA: DecisionOption
  public let optionB: DecisionOption

  public init(
    id: UUID,
    title: String,
    question: String,
    optionA: DecisionOption,
    optionB: DecisionOption
  ) {
    self.id = id
    self.title = title
    self.question = question
    self.optionA = optionA
    self.optionB = optionB
  }

  /// Structural validity invariant across both options.
  //@ verify
  //@ pure
  public var isValid: Bool {
    optionA.isValid && optionB.isValid
  }

  /// Returns the option on the requested side.
  //@ verify
  //@ pure
  public func option(for side: OptionSide) -> DecisionOption {
    switch side {
    case .optionA:
      return optionA
    case .optionB:
      return optionB
    }
  }
}
