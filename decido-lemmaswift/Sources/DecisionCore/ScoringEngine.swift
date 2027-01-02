import Foundation

/// Aggregated weighted score and tier breakdown for a single option.
public struct OptionTally: Equatable, Hashable, Sendable {
  public let proCount: Int
  public let conCount: Int
  public let proPoints: Int
  public let conPoints: Int
  public let netScore: Int
  public let dealBreakerCount: Int
  public let mustCount: Int
  public let lowCount: Int
  public let mediumCount: Int
  public let highCount: Int

  public init(
    proCount: Int,
    conCount: Int,
    proPoints: Int,
    conPoints: Int,
    netScore: Int,
    dealBreakerCount: Int,
    mustCount: Int,
    lowCount: Int,
    mediumCount: Int,
    highCount: Int
  ) {
    self.proCount = proCount
    self.conCount = conCount
    self.proPoints = proPoints
    self.conPoints = conPoints
    self.netScore = netScore
    self.dealBreakerCount = dealBreakerCount
    self.mustCount = mustCount
    self.lowCount = lowCount
    self.mediumCount = mediumCount
    self.highCount = highCount
  }

  /// Total number of factors evaluated for this option.
  //@ contract Returns the total number of factors (proCount + conCount) for valid non-negative counts within maxFactorsPerOption.
  //@ verify
  //@ pure
  //@ requires proCount >= 0 && conCount >= 0
  //@ requires proCount + conCount <= DecisionLimits.maxFactorsPerOption
  //@ ensures \result == proCount + conCount
  public var totalFactorCount: Int {
    proCount + conCount
  }

  /// Total absolute weight magnitude (`proPoints + conPoints`).
  //@ contract For a valid tally, returns proPoints + conPoints in 0...DecisionLimits.maxOptionScore.
  //@ verify
  //@ pure
  //@ requires isValidTally
  //@ ensures \result == proPoints + conPoints
  //@ ensures \result >= 0 && \result <= DecisionLimits.maxOptionScore
  public var totalWeight: Int {
    proPoints + conPoints
  }

  /// Structural validity invariant satisfied by every tally produced by `ScoringEngine`.
  //@ verify
  //@ pure
  public var isValidTally: Bool {
    proCount >= 0
      && proCount <= DecisionLimits.maxFactorsPerOption
      && conCount >= 0
      && conCount <= DecisionLimits.maxFactorsPerOption
      && proCount + conCount <= DecisionLimits.maxFactorsPerOption
      && proPoints >= 0
      && proPoints <= proCount * DecisionLimits.maxFactorWeight
      && conPoints >= 0
      && conPoints <= conCount * DecisionLimits.maxFactorWeight
      && netScore == proPoints - conPoints
      && dealBreakerCount >= 0
      && dealBreakerCount <= conCount
      && mustCount >= 0
      && mustCount <= proCount
      && lowCount >= 0
      && lowCount <= DecisionLimits.maxFactorsPerOption
      && mediumCount >= 0
      && mediumCount <= DecisionLimits.maxFactorsPerOption
      && highCount >= 0
      && highCount <= DecisionLimits.maxFactorsPerOption
      && lowCount + mediumCount + highCount <= proCount + conCount
  }
}

/// Which side currently wins the decision.
public enum VerdictWinner: String, Equatable, Hashable, Sendable {
  case optionA
  case optionB
  case tie

  /// Swaps `.optionA` <-> `.optionB`, leaving `.tie` unchanged.
  //@ verify
  //@ pure
  public var swapped: VerdictWinner {
    switch self {
    case .optionA:
      return .optionB
    case .optionB:
      return .optionA
    case .tie:
      return .tie
    }
  }
}

/// Explains which tier of the lexicographic decision rule decided the outcome.
public enum VerdictReason: String, Equatable, Hashable, Sendable {
  case dealBreakerVeto
  case mustHaveAdvantage
  case weightedScoreLead
  case tied
}

/// Complete verified comparison between Option A and Option B.
public struct DecisionComparison: Equatable, Hashable, Sendable {
  public let tallyA: OptionTally
  public let tallyB: OptionTally
  public let winner: VerdictWinner
  public let reason: VerdictReason
  public let scoreMargin: Int
  public let bothHaveDealBreakers: Bool
  public let balancePercentA: Int

  public init(
    tallyA: OptionTally,
    tallyB: OptionTally,
    winner: VerdictWinner,
    reason: VerdictReason,
    scoreMargin: Int,
    bothHaveDealBreakers: Bool,
    balancePercentA: Int
  ) {
    self.tallyA = tallyA
    self.tallyB = tallyB
    self.winner = winner
    self.reason = reason
    self.scoreMargin = scoreMargin
    self.bothHaveDealBreakers = bothHaveDealBreakers
    self.balancePercentA = balancePercentA
  }

  /// Complementary balance percentage for Option B (`100 - balancePercentA`).
  //@ contract Given balancePercentA in 0...100, returns the complementary balance percentage for Option B in 0...100 summing with balancePercentA to 100.
  //@ verify
  //@ pure
  //@ requires balancePercentA >= 0 && balancePercentA <= 100
  //@ ensures \result >= 0 && \result <= 100
  //@ ensures balancePercentA + \result == 100
  public var balancePercentB: Int {
    100 - balancePercentA
  }
}

/// Verified weighted scoring and comparison engine for Decido.
public enum ScoringEngine {
  //@ verify
  //@ pure
  //@ opaque
  //@ requires factors.count <= DecisionLimits.maxFactorsPerOption
  //@ requires 0 <= count && count <= factors.count
  //@ decreases count
  //@ ensures \result.isValidTally
  //@ ensures \result.proCount + \result.conCount == count
  public static func tallyPrefix(_ factors: [DecisionFactor], count: Int) -> OptionTally {
    if count == 0 {
      return OptionTally(
        proCount: 0, conCount: 0, proPoints: 0, conPoints: 0, netScore: 0,
        dealBreakerCount: 0, mustCount: 0, lowCount: 0, mediumCount: 0, highCount: 0
      )
    }
    let prev = tallyPrefix(factors, count: count - 1)
    let factor = factors[count - 1]
    let w = factor.importance.weight
    let lc = prev.lowCount + (factor.importance == .low ? 1 : 0)
    let mc = prev.mediumCount + (factor.importance == .medium ? 1 : 0)
    let hc = prev.highCount + (factor.importance == .high ? 1 : 0)
    switch factor.kind {
    case .pro:
      let pp = prev.proPoints + w
      let mustC = prev.mustCount + (factor.importance == .must ? 1 : 0)
      return OptionTally(
        proCount: prev.proCount + 1,
        conCount: prev.conCount,
        proPoints: pp,
        conPoints: prev.conPoints,
        netScore: pp - prev.conPoints,
        dealBreakerCount: prev.dealBreakerCount,
        mustCount: mustC,
        lowCount: lc,
        mediumCount: mc,
        highCount: hc
      )
    case .con:
      let cp = prev.conPoints + w
      let dbC = prev.dealBreakerCount + (factor.importance == .dealBreaker ? 1 : 0)
      return OptionTally(
        proCount: prev.proCount,
        conCount: prev.conCount + 1,
        proPoints: prev.proPoints,
        conPoints: cp,
        netScore: prev.proPoints - cp,
        dealBreakerCount: dbC,
        mustCount: prev.mustCount,
        lowCount: lc,
        mediumCount: mc,
        highCount: hc
      )
    }
  }

  /// Evaluates a mixed list of pros and cons into a verified `OptionTally`.
  //@ contract Evaluates at most maxFactorsPerOption factors into a valid OptionTally accounting for every factor (proCount + conCount == factors.count) and matching tallyPrefix(factors, count: factors.count).
  //@ verify
  //@ requires factors.count <= DecisionLimits.maxFactorsPerOption
  //@ ensures \result.isValidTally
  //@ ensures \result.proCount + \result.conCount == factors.count
  //@ ensures \result == ScoringEngine.tallyPrefix(factors, count: factors.count)
  public static func evaluateOption(_ factors: [DecisionFactor]) -> OptionTally {
    return ScoringEngine.tallyPrefix(factors, count: factors.count)
  }

  /// Pure, strictly symmetric lexicographic comparison of two option tallies:
  /// 1. Fewer Deal Breaker vetoes wins (`dealBreakerVeto`).
  /// 2. More Must-have pros wins (`mustHaveAdvantage`).
  /// 3. Higher net weighted score wins (`weightedScoreLead`).
  /// 4. Otherwise `tied`.
  //@ contract Compares two valid option tallies into a DecisionComparison preserving both tallies, non-negative scoreMargin, balancePercentA in 0...100 directionally matching winner (>50 for optionA, <50 for optionB, ==50 for tie), reason == .tied iff winner == .tie, and bothHaveDealBreakers matching both tallies having deal breakers.
  //@ verify
  //@ pure
  //@ requires tallyA.isValidTally
  //@ requires tallyB.isValidTally
  //@ ensures \result.tallyA == tallyA
  //@ ensures \result.tallyB == tallyB
  //@ ensures \result.scoreMargin >= 0
  //@ ensures \result.balancePercentA >= 0 && \result.balancePercentA <= 100
  //@ ensures \result.winner == .optionA ==> \result.balancePercentA > 50
  //@ ensures \result.winner == .optionB ==> \result.balancePercentA < 50
  //@ ensures \result.winner == .tie ==> \result.balancePercentA == 50
  //@ ensures (\result.winner == .tie) == (\result.reason == .tied)
  //@ ensures \result.bothHaveDealBreakers == (tallyA.dealBreakerCount > 0 && tallyB.dealBreakerCount > 0)
  public static func compareTallies(
    _ tallyA: OptionTally,
    _ tallyB: OptionTally
  ) -> DecisionComparison {
    let diff = tallyA.netScore - tallyB.netScore
    let margin = diff >= 0 ? diff : -diff
    let bothVetoed = tallyA.dealBreakerCount > 0 && tallyB.dealBreakerCount > 0

    if tallyA.dealBreakerCount < tallyB.dealBreakerCount {
      return DecisionComparison(
        tallyA: tallyA,
        tallyB: tallyB,
        winner: .optionA,
        reason: .dealBreakerVeto,
        scoreMargin: margin,
        bothHaveDealBreakers: bothVetoed,
        balancePercentA: 95
      )
    }

    if tallyB.dealBreakerCount < tallyA.dealBreakerCount {
      return DecisionComparison(
        tallyA: tallyA,
        tallyB: tallyB,
        winner: .optionB,
        reason: .dealBreakerVeto,
        scoreMargin: margin,
        bothHaveDealBreakers: bothVetoed,
        balancePercentA: 5
      )
    }

    if tallyA.mustCount > tallyB.mustCount {
      let mustDiff = tallyA.mustCount - tallyB.mustCount
      let rawShift = 15 + mustDiff * 10
      let shift = rawShift > 40 ? 40 : rawShift
      return DecisionComparison(
        tallyA: tallyA,
        tallyB: tallyB,
        winner: .optionA,
        reason: .mustHaveAdvantage,
        scoreMargin: margin,
        bothHaveDealBreakers: bothVetoed,
        balancePercentA: 50 + shift
      )
    }

    if tallyB.mustCount > tallyA.mustCount {
      let mustDiff = tallyB.mustCount - tallyA.mustCount
      let rawShift = 15 + mustDiff * 10
      let shift = rawShift > 40 ? 40 : rawShift
      return DecisionComparison(
        tallyA: tallyA,
        tallyB: tallyB,
        winner: .optionB,
        reason: .mustHaveAdvantage,
        scoreMargin: margin,
        bothHaveDealBreakers: bothVetoed,
        balancePercentA: 50 - shift
      )
    }

    if diff != 0 {
      let totalWeight = tallyA.proPoints + tallyA.conPoints + tallyB.proPoints + tallyB.conPoints
      let scaled = totalWeight > 0 ? (margin * 50) / totalWeight : 50
      let shift = scaled < 1 ? 1 : (scaled > 50 ? 50 : scaled)
      if diff > 0 {
        return DecisionComparison(
          tallyA: tallyA,
          tallyB: tallyB,
          winner: .optionA,
          reason: .weightedScoreLead,
          scoreMargin: margin,
          bothHaveDealBreakers: bothVetoed,
          balancePercentA: 50 + shift
        )
      }
      return DecisionComparison(
        tallyA: tallyA,
        tallyB: tallyB,
        winner: .optionB,
        reason: .weightedScoreLead,
        scoreMargin: margin,
        bothHaveDealBreakers: bothVetoed,
        balancePercentA: 50 - shift
      )
    }

    return DecisionComparison(
      tallyA: tallyA,
      tallyB: tallyB,
      winner: .tie,
      reason: .tied,
      scoreMargin: 0,
      bothHaveDealBreakers: bothVetoed,
      balancePercentA: 50
    )
  }

  /// Evaluates both options of a `Decision` and returns the full verified comparison.
  //@ contract Evaluates both options of a valid Decision into valid tallies accounting for all factors on each side and a directionally consistent balancePercentA in 0...100.
  //@ verify
  //@ requires decision.isValid
  //@ ensures \result.tallyA.isValidTally && \result.tallyB.isValidTally
  //@ ensures \result.tallyA.proCount + \result.tallyA.conCount == decision.optionA.factors.count
  //@ ensures \result.tallyB.proCount + \result.tallyB.conCount == decision.optionB.factors.count
  //@ ensures \result.balancePercentA >= 0 && \result.balancePercentA <= 100
  //@ ensures \result.winner == .optionA ==> \result.balancePercentA > 50
  //@ ensures \result.winner == .optionB ==> \result.balancePercentA < 50
  //@ ensures \result.winner == .tie ==> \result.balancePercentA == 50
  public static func evaluateDecision(_ decision: Decision) -> DecisionComparison {
    let tallyA = evaluateOption(decision.optionA.factors)
    let tallyB = evaluateOption(decision.optionB.factors)
    return compareTallies(tallyA, tallyB)
  }
}
