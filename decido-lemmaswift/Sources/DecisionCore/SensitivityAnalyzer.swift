import Foundation

/// High-level summary of the minimal gap separating the runner-up from flipping the verdict.
public enum FlipThreshold: Equatable, Hashable, Sendable {
  /// Currently tied: any single Low pro (or removing any Low con) breaks the tie.
  case alreadyTied
  /// `trailingSide` has `dealBreakerDelta` more deal-breaker vetoes than the leader.
  case resolveDealBreakers(trailingSide: OptionSide, dealBreakerDelta: Int)
  /// Tied on deal breakers, but `trailingSide` trails by `mustDelta` Must-have pros.
  case closeMustGap(trailingSide: OptionSide, mustDelta: Int)
  /// Tied on deal breakers and Must-haves; `trailingSide` needs `pointsToTie` to tie
  /// and `pointsToWin` (`pointsToTie + 1`) to take the lead.
  case closeScoreGap(trailingSide: OptionSide, pointsToTie: Int, pointsToWin: Int)
}

/// One concrete factor in the current decision whose removal alone changes the verdict.
public struct SingleFactorFlip: Equatable, Hashable, Sendable {
  public let side: OptionSide
  public let factorIndex: Int
  public let factorId: UUID
  public let newWinner: VerdictWinner
  public let reversesWinner: Bool

  public init(
    side: OptionSide,
    factorIndex: Int,
    factorId: UUID,
    newWinner: VerdictWinner,
    reversesWinner: Bool
  ) {
    self.side = side
    self.factorIndex = factorIndex
    self.factorId = factorId
    self.newWinner = newWinner
    self.reversesWinner = reversesWinner
  }
}

/// Complete verified "What Would Flip It?" sensitivity report.
public struct SensitivityReport: Equatable, Hashable, Sendable {
  public let baseline: DecisionComparison
  public let threshold: FlipThreshold
  public let singleFactorFlips: [SingleFactorFlip]

  public init(
    baseline: DecisionComparison,
    threshold: FlipThreshold,
    singleFactorFlips: [SingleFactorFlip]
  ) {
    self.baseline = baseline
    self.threshold = threshold
    self.singleFactorFlips = singleFactorFlips
  }
}

/// Pure, verified sensitivity ("What Would Flip It?") analyzer for Decido.
public enum SensitivityAnalyzer {
  /// Computes the minimal structural threshold needed to flip the current verdict.
  //@ verify
  //@ pure
  //@ requires comparison.tallyA.isValidTally
  //@ requires comparison.tallyB.isValidTally
  //@ requires comparison == ScoringEngine.compareTallies(comparison.tallyA, comparison.tallyB)
  public static func flipThreshold(for comparison: DecisionComparison) -> FlipThreshold {
    switch comparison.winner {
    case .tie:
      return .alreadyTied
    case .optionA:
      switch comparison.reason {
      case .dealBreakerVeto:
        return .resolveDealBreakers(
          trailingSide: .optionB,
          dealBreakerDelta: comparison.tallyB.dealBreakerCount - comparison.tallyA.dealBreakerCount
        )
      case .mustHaveAdvantage:
        return .closeMustGap(
          trailingSide: .optionB,
          mustDelta: comparison.tallyA.mustCount - comparison.tallyB.mustCount
        )
      case .weightedScoreLead:
        return .closeScoreGap(
          trailingSide: .optionB,
          pointsToTie: comparison.scoreMargin,
          pointsToWin: comparison.scoreMargin + 1
        )
      case .tied:
        return .alreadyTied
      }
    case .optionB:
      switch comparison.reason {
      case .dealBreakerVeto:
        return .resolveDealBreakers(
          trailingSide: .optionA,
          dealBreakerDelta: comparison.tallyA.dealBreakerCount - comparison.tallyB.dealBreakerCount
        )
      case .mustHaveAdvantage:
        return .closeMustGap(
          trailingSide: .optionA,
          mustDelta: comparison.tallyB.mustCount - comparison.tallyA.mustCount
        )
      case .weightedScoreLead:
        return .closeScoreGap(
          trailingSide: .optionA,
          pointsToTie: comparison.scoreMargin,
          pointsToWin: comparison.scoreMargin + 1
        )
      case .tied:
        return .alreadyTied
      }
    }
  }

  /// Decomposes a positive point target into minimal regular weights:
  /// `(highCount, mediumCount, lowCount)` such that
  /// `highCount * 3 + mediumCount * 2 + lowCount * 1 == points`.
  //@ contract Decomposes points in 0...1001 into non-negative counts (high, medium, low) satisfying high*3 + medium*2 + low == points with at most 1 medium and at most 1 low.
  //@ verify
  //@ pure
  //@ requires points >= 0 && points <= 1_001
  //@ ensures \result.0 >= 0 && \result.1 >= 0 && \result.2 >= 0
  //@ ensures \result.0 * 3 + \result.1 * 2 + \result.2 == points
  //@ ensures \result.1 <= 1 && \result.2 <= 1
  public static func minimalWeightCombo(for points: Int) -> (Int, Int, Int) {
    let highs = points / 3
    let rem = points - highs * 3
    if rem == 2 {
      return (highs, 1, 0)
    }
    if rem == 1 {
      return (highs, 0, 1)
    }
    return (highs, 0, 0)
  }

  /// Pure array slice helper removing `index` from `factors`.
  //@ verify
  //@ pure
  //@ requires 0 <= index && index < factors.count
  public static func removingIndex(_ index: Int, from factors: [DecisionFactor]) -> [DecisionFactor] {
    return Array(factors[0 ..< index]) + Array(factors[(index + 1) ..< factors.count])
  }

  /// Returns a copy of `factors` with `index` removed.
  //@ contract Removes the element at valid index from factors (within maxFactorsPerOption), returning an array of length count - 1 preserving the order of all other elements.
  //@ verify
  //@ requires 0 <= index && index < factors.count
  //@ requires factors.count <= DecisionLimits.maxFactorsPerOption
  //@ ensures \result.count == factors.count - 1
  //@ ensures forall(k: int, 0 <= k && k < index ==> \result[k] == factors[k])
  //@ ensures forall(k: int, index <= k && k < \result.count ==> \result[k] == factors[k + 1])
  //@ ensures \result == SensitivityAnalyzer.removingIndex(index, from: factors)
  public static func withoutIndex(_ index: Int, in factors: [DecisionFactor]) -> [DecisionFactor] {
    var result: [DecisionFactor] = []
    var i = 0
    while i < factors.count {
      //@ invariant 0 <= i && i <= factors.count
      //@ invariant i <= index ==> result.count == i
      //@ invariant i > index ==> result.count == i - 1
      //@ invariant forall(k: int, 0 <= k && k < result.count && k < index ==> result[k] == factors[k])
      //@ invariant forall(k: int, index <= k && k < result.count ==> result[k] == factors[k + 1])
      //@ decreases factors.count - i
      if i != index {
        result.append(factors[i])
      }
      i += 1
    }
    return result
  }

  /// Scans every factor on Option A and Option B to find every individual factor whose
  /// removal alone changes the verdict (either flipping the winner or creating/breaking a tie).
  //@ contract Analyzes a valid Decision, returning the baseline comparison from evaluating both options and a list of SingleFactorFlips where each flip points to a valid in-bounds factor with matching ID on its side whose removal produces newWinner != baseline.winner.
  //@ verify
  //@ requires decision.isValid
  //@ ensures \result.baseline.tallyA.isValidTally && \result.baseline.tallyB.isValidTally
  //@ ensures \result.baseline == ScoringEngine.compareTallies(ScoringEngine.tallyPrefix(decision.optionA.factors, count: decision.optionA.factors.count), ScoringEngine.tallyPrefix(decision.optionB.factors, count: decision.optionB.factors.count))
  //@ ensures forall(k: int, 0 <= k && k < \result.singleFactorFlips.count ==> \result.singleFactorFlips[k].newWinner != \result.baseline.winner)
  //@ ensures forall(k: int, 0 <= k && k < \result.singleFactorFlips.count ==> (\result.singleFactorFlips[k].side == .optionA ==> (0 <= \result.singleFactorFlips[k].factorIndex && \result.singleFactorFlips[k].factorIndex < decision.optionA.factors.count && \result.singleFactorFlips[k].factorId == decision.optionA.factors[\result.singleFactorFlips[k].factorIndex].id && ScoringEngine.compareTallies(ScoringEngine.tallyPrefix(SensitivityAnalyzer.removingIndex(\result.singleFactorFlips[k].factorIndex, from: decision.optionA.factors), count: decision.optionA.factors.count - 1), \result.baseline.tallyB).winner == \result.singleFactorFlips[k].newWinner)))
  //@ ensures forall(k: int, 0 <= k && k < \result.singleFactorFlips.count ==> (\result.singleFactorFlips[k].side == .optionB ==> (0 <= \result.singleFactorFlips[k].factorIndex && \result.singleFactorFlips[k].factorIndex < decision.optionB.factors.count && \result.singleFactorFlips[k].factorId == decision.optionB.factors[\result.singleFactorFlips[k].factorIndex].id && ScoringEngine.compareTallies(\result.baseline.tallyA, ScoringEngine.tallyPrefix(SensitivityAnalyzer.removingIndex(\result.singleFactorFlips[k].factorIndex, from: decision.optionB.factors), count: decision.optionB.factors.count - 1)).winner == \result.singleFactorFlips[k].newWinner)))
  public static func analyze(_ decision: Decision) -> SensitivityReport {
    let tallyA = ScoringEngine.evaluateOption(decision.optionA.factors)
    let tallyB = ScoringEngine.evaluateOption(decision.optionB.factors)
    let baseline = ScoringEngine.compareTallies(tallyA, tallyB)
    let threshold = flipThreshold(for: baseline)

    var flips: [SingleFactorFlip] = []

    var i = 0
    while i < decision.optionA.factors.count {
      //@ invariant 0 <= i && i <= decision.optionA.factors.count
      //@ invariant flips.count <= i
      //@ invariant forall(k: int, 0 <= k && k < flips.count ==> flips[k].newWinner != baseline.winner)
      //@ invariant forall(k: int, 0 <= k && k < flips.count ==> (flips[k].side == .optionA && 0 <= flips[k].factorIndex && flips[k].factorIndex < decision.optionA.factors.count && flips[k].factorId == decision.optionA.factors[flips[k].factorIndex].id && ScoringEngine.compareTallies(ScoringEngine.tallyPrefix(SensitivityAnalyzer.removingIndex(flips[k].factorIndex, from: decision.optionA.factors), count: decision.optionA.factors.count - 1), baseline.tallyB).winner == flips[k].newWinner))
      //@ decreases decision.optionA.factors.count - i
      let reducedA = withoutIndex(i, in: decision.optionA.factors)
      let candidateTallyA = ScoringEngine.evaluateOption(reducedA)
      let candidateComparison = ScoringEngine.compareTallies(candidateTallyA, tallyB)
      if candidateComparison.winner != baseline.winner {
        let reverses = baseline.winner != .tie && candidateComparison.winner == baseline.winner.swapped
        flips.append(
          SingleFactorFlip(
            side: .optionA,
            factorIndex: i,
            factorId: decision.optionA.factors[i].id,
            newWinner: candidateComparison.winner,
            reversesWinner: reverses
          )
        )
      }
      i += 1
    }

    var j = 0
    while j < decision.optionB.factors.count {
      //@ invariant 0 <= j && j <= decision.optionB.factors.count
      //@ invariant flips.count <= decision.optionA.factors.count + j
      //@ invariant forall(k: int, 0 <= k && k < flips.count ==> flips[k].newWinner != baseline.winner)
      //@ invariant forall(k: int, 0 <= k && k < flips.count ==> (flips[k].side == .optionA ==> (0 <= flips[k].factorIndex && flips[k].factorIndex < decision.optionA.factors.count && flips[k].factorId == decision.optionA.factors[flips[k].factorIndex].id && ScoringEngine.compareTallies(ScoringEngine.tallyPrefix(SensitivityAnalyzer.removingIndex(flips[k].factorIndex, from: decision.optionA.factors), count: decision.optionA.factors.count - 1), baseline.tallyB).winner == flips[k].newWinner)))
      //@ invariant forall(k: int, 0 <= k && k < flips.count ==> (flips[k].side == .optionB ==> (0 <= flips[k].factorIndex && flips[k].factorIndex < decision.optionB.factors.count && flips[k].factorId == decision.optionB.factors[flips[k].factorIndex].id && ScoringEngine.compareTallies(baseline.tallyA, ScoringEngine.tallyPrefix(SensitivityAnalyzer.removingIndex(flips[k].factorIndex, from: decision.optionB.factors), count: decision.optionB.factors.count - 1)).winner == flips[k].newWinner)))
      //@ decreases decision.optionB.factors.count - j
      let reducedB = withoutIndex(j, in: decision.optionB.factors)
      let candidateTallyB = ScoringEngine.evaluateOption(reducedB)
      let candidateComparison = ScoringEngine.compareTallies(tallyA, candidateTallyB)
      if candidateComparison.winner != baseline.winner {
        let reverses = baseline.winner != .tie && candidateComparison.winner == baseline.winner.swapped
        flips.append(
          SingleFactorFlip(
            side: .optionB,
            factorIndex: j,
            factorId: decision.optionB.factors[j].id,
            newWinner: candidateComparison.winner,
            reversesWinner: reverses
          )
        )
      }
      j += 1
    }

    return SensitivityReport(
      baseline: baseline,
      threshold: threshold,
      singleFactorFlips: flips
    )
  }
}
