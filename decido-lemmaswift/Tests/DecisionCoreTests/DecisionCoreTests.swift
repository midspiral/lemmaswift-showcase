import Foundation
import XCTest
@testable import DecisionCore

final class DecisionCoreTests: XCTestCase {
  // MARK: - Importance & Canonical Polarity

  func testImportanceWeightsMatchFiveTierScale() {
    XCTAssertEqual(Importance.dealBreaker.weight, 5)
    XCTAssertEqual(Importance.low.weight, 1)
    XCTAssertEqual(Importance.medium.weight, 2)
    XCTAssertEqual(Importance.high.weight, 3)
    XCTAssertEqual(Importance.must.weight, 5)
  }

  func testWithImportanceAndToggleKindKeepCanonicalPolarity() {
    let f = DecisionFactor(id: UUID(), text: "Remote work", kind: .pro, importance: .medium)
    XCTAssertTrue(f.isCanonical)
    XCTAssertEqual(f.signedWeight, 2)

    let asMust = f.withImportance(.must)
    XCTAssertEqual(asMust.kind, .pro)
    XCTAssertEqual(asMust.importance, .must)
    XCTAssertTrue(asMust.isMustHave)
    XCTAssertFalse(asMust.isDealBreakerVeto)

    let toggledToCon = asMust.toggledKind()
    XCTAssertEqual(toggledToCon.kind, .con)
    XCTAssertEqual(toggledToCon.importance, .dealBreaker)
    XCTAssertTrue(toggledToCon.isDealBreakerVeto)
    XCTAssertEqual(toggledToCon.signedWeight, -5)

    let toggledBack = toggledToCon.toggledKind()
    XCTAssertEqual(toggledBack, asMust)

    let asDealBreaker = f.withImportance(.dealBreaker)
    XCTAssertEqual(asDealBreaker.kind, .con)
    XCTAssertEqual(asDealBreaker.importance, .dealBreaker)
    XCTAssertTrue(asDealBreaker.isDealBreakerVeto)
  }

  // MARK: - Lexicographic Verdict Rules & Symmetry

  func testDealBreakerVetoesHigherWeightedScore() {
    let optionA = DecisionOption(name: "A", factors: [
      DecisionFactor(id: UUID(), text: "Amazing upside", kind: .pro, importance: .must),
      DecisionFactor(id: UUID(), text: "Great pay", kind: .pro, importance: .high),
      DecisionFactor(id: UUID(), text: "Severe blocker", kind: .con, importance: .dealBreaker),
    ])
    let optionB = DecisionOption(name: "B", factors: [
      DecisionFactor(id: UUID(), text: "Minor flaw", kind: .con, importance: .low),
    ])
    let decision = Decision(id: UUID(), title: "Test", optionA: optionA, optionB: optionB)
    let cmp = ScoringEngine.evaluateDecision(decision)

    XCTAssertEqual(cmp.winner, .optionB)
    XCTAssertEqual(cmp.reason, .dealBreakerVeto)
    XCTAssertEqual(cmp.balancePercentA, 5)
    XCTAssertEqual(cmp.balancePercentB, 95)
    XCTAssertFalse(cmp.bothHaveDealBreakers)
    // Option A still has higher raw net score (+3 vs -1), showing full transparency.
    XCTAssertEqual(cmp.tallyA.netScore, 3)
    XCTAssertEqual(cmp.tallyB.netScore, -1)
    XCTAssertEqual(cmp.scoreMargin, 4)
  }

  func testMustHavePriorityBeatsRegularWeightedPoints() {
    let optionA = DecisionOption(name: "A", factors: [
      DecisionFactor(id: UUID(), text: "Must have", kind: .pro, importance: .must),
      DecisionFactor(id: UUID(), text: "Con 1", kind: .con, importance: .high),
      DecisionFactor(id: UUID(), text: "Con 2", kind: .con, importance: .high),
    ])
    let optionB = DecisionOption(name: "B", factors: [
      DecisionFactor(id: UUID(), text: "Good", kind: .pro, importance: .high),
      DecisionFactor(id: UUID(), text: "Also good", kind: .pro, importance: .medium),
    ])
    let decision = Decision(id: UUID(), title: "Must test", optionA: optionA, optionB: optionB)
    let cmp = ScoringEngine.evaluateDecision(decision)

    XCTAssertEqual(cmp.winner, .optionA)
    XCTAssertEqual(cmp.reason, .mustHaveAdvantage)
    XCTAssertGreaterThan(cmp.balancePercentA, 50)
    XCTAssertEqual(cmp.balancePercentA + cmp.balancePercentB, 100)
  }

  func testWeightedScoreLeadAndExactSwapSymmetry() {
    let decision = DecisionPresets.careerMove()
    let cmp = ScoringEngine.evaluateDecision(decision)
    let swapped = DecisionEditor.swapOptions(in: decision)
    let cmpSwapped = ScoringEngine.evaluateDecision(swapped)

    XCTAssertEqual(cmpSwapped.winner, cmp.winner.swapped)
    XCTAssertEqual(cmpSwapped.reason, cmp.reason)
    XCTAssertEqual(cmpSwapped.scoreMargin, cmp.scoreMargin)
    XCTAssertEqual(cmpSwapped.balancePercentA, cmp.balancePercentB)
    XCTAssertEqual(cmp.balancePercentA + cmpSwapped.balancePercentA, 100)
  }

  func testEmptyDecisionIsExactTieAtFiftyPercent() {
    let blank = DecisionPresets.blankDecision()
    let cmp = ScoringEngine.evaluateDecision(blank)
    XCTAssertEqual(cmp.winner, .tie)
    XCTAssertEqual(cmp.reason, .tied)
    XCTAssertEqual(cmp.scoreMargin, 0)
    XCTAssertEqual(cmp.balancePercentA, 50)
    XCTAssertEqual(cmp.balancePercentB, 50)
  }

  // MARK: - Editor Operations & Permutation Conservation

  func testAppendUpdateMoveRemoveAndSwap() throws {
    var d = DecisionPresets.blankDecision(optionAName: "Alpha", optionBName: "Beta")
    let f1 = DecisionFactor(id: UUID(), text: "First", kind: .pro, importance: .high)
    let f2 = DecisionFactor(id: UUID(), text: "Second", kind: .con, importance: .low)
    let f3 = DecisionFactor(id: UUID(), text: "Third", kind: .pro, importance: .medium)

    d = try DecisionEditor.appendFactor(f1, to: .optionA, in: d)
    d = try DecisionEditor.appendFactor(f2, to: .optionA, in: d)
    d = try DecisionEditor.appendFactor(f3, to: .optionA, in: d)
    XCTAssertEqual(d.optionA.factors.count, 3)

    // Duplicate ID rejected
    XCTAssertThrowsError(try DecisionEditor.appendFactor(f1, to: .optionA, in: d)) { err in
      XCTAssertEqual(err as? DecisionError, .duplicateFactorId)
    }

    // Reordering preserves exact tally & verdict
    let beforeMove = ScoringEngine.evaluateDecision(d)
    d = try DecisionEditor.moveFactor(from: 0, to: 2, on: .optionA, in: d)
    XCTAssertEqual(d.optionA.factors.map(\.id), [f2.id, f3.id, f1.id])
    let afterMove = ScoringEngine.evaluateDecision(d)
    XCTAssertEqual(afterMove, beforeMove)

    // Set importance to dealBreaker automatically switches kind to con
    d = try DecisionEditor.setImportance(at: 1, on: .optionA, to: .dealBreaker, in: d)
    XCTAssertEqual(d.optionA.factors[1].kind, .con)
    XCTAssertEqual(d.optionA.factors[1].importance, .dealBreaker)

    // Remove factor
    d = try DecisionEditor.removeFactor(at: 1, from: .optionA, in: d)
    XCTAssertEqual(d.optionA.factors.map(\.id), [f2.id, f1.id])
  }

  // MARK: - Sensitivity ("What Would Flip It?")

  func testSensitivityFindsDealBreakerSingleFactorFlip() {
    let apartment = DecisionPresets.apartmentChoice()
    let report = SensitivityAnalyzer.analyze(apartment)

    XCTAssertEqual(report.baseline.winner, .optionA)
    XCTAssertEqual(report.baseline.reason, .dealBreakerVeto)
    XCTAssertEqual(
      report.threshold,
      .resolveDealBreakers(trailingSide: .optionB, dealBreakerDelta: 1)
    )
    // Removing the "No pets allowed" deal breaker on Option B flips winner to Option B!
    let petsFlip = report.singleFactorFlips.first {
      $0.side == .optionB && apartment.optionB.factors[$0.factorIndex].importance == .dealBreaker
    }
    XCTAssertNotNil(petsFlip)
    XCTAssertEqual(petsFlip?.newWinner, .optionB)
    XCTAssertEqual(petsFlip?.reversesWinner, true)
  }

  func testMinimalWeightComboExactReconstruction() {
    for points in 0 ... 25 {
      let (highs, meds, lows) = SensitivityAnalyzer.minimalWeightCombo(for: points)
      XCTAssertEqual(highs * 3 + meds * 2 + lows, points)
      XCTAssertLessThanOrEqual(meds, 1)
      XCTAssertLessThanOrEqual(lows, 1)
    }
  }

  // MARK: - DecisionHistory Undo / Redo

  func testDecisionHistoryUndoRedoInverseLaws() throws {
    let initial = DecisionPresets.blankDecision()
    var history = DecisionHistory.make(initial: initial, maxDepth: 10)
    XCTAssertFalse(history.canUndo)
    XCTAssertFalse(history.canRedo)

    let added = try DecisionEditor.appendFactor(
      DecisionFactor(id: UUID(), text: "Great location", kind: .pro, importance: .high),
      to: .optionA,
      in: initial
    )
    history.record(added)
    XCTAssertTrue(history.canUndo)
    XCTAssertFalse(history.canRedo)
    XCTAssertEqual(history.current, added)

    // Recording identical state is a no-op
    history.record(added)
    XCTAssertEqual(history.past.count, 1)

    XCTAssertTrue(history.undo())
    XCTAssertEqual(history.current, initial)
    XCTAssertTrue(history.canRedo)

    XCTAssertTrue(history.redo())
    XCTAssertEqual(history.current, added)
  }
}
