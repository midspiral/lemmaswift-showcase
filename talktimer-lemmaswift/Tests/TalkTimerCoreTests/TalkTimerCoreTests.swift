import Foundation
import Testing
@testable import TalkTimerCodec
@testable import TalkTimerCore

@Suite("TalkTimerCore Verified Domain Tests")
struct TalkTimerCoreTests {

  private func samplePart(_ title: String, seconds: Int, accent: PartAccent = .indigo) throws -> TalkPart {
    try TalkPart.makeWithDefaults(
      id: UUID(),
      title: title,
      notes: "Stage cue for \(title)",
      plannedSeconds: seconds,
      accent: accent
    )
  }

  private func samplePlan(mode: PacingMode = .fixed, tolerance: Int = 20) throws -> TalkPlan {
    let parts = [
      try samplePart("Hook", seconds: 60, accent: .indigo),
      try samplePart("Core Idea", seconds: 180, accent: .teal),
      try samplePart("Demo", seconds: 120, accent: .amber),
    ]
    return try TalkPlan.make(
      id: UUID(),
      title: "Verified Swift 6 Talk 🚀",
      parts: parts,
      targetSlotSeconds: 360,
      pacingMode: mode,
      scheduleToleranceSeconds: tolerance
    )
  }

  @Test("Smart constructors reject invalid durations, overlapping thresholds, and duplicate IDs")
  func smartConstructorValidation() throws {
    #expect(throws: TalkTimerError.invalidDuration) {
      _ = try TalkPart.makeWithDefaults(id: UUID(), title: "Zero", notes: "", plannedSeconds: 0, accent: .indigo)
    }
    #expect(throws: TalkTimerError.invalidThresholds) {
      _ = try TalkPart.make(
        id: UUID(),
        title: "Overlap",
        notes: "",
        plannedSeconds: 60,
        minExpectedSeconds: 45,
        warnBeforeSeconds: 20,
        accent: .coral
      )
    }

    let sharedId = UUID()
    let p1 = try TalkPart.makeWithDefaults(id: sharedId, title: "A", notes: "", plannedSeconds: 30, accent: .indigo)
    let p2 = try TalkPart.makeWithDefaults(id: sharedId, title: "B", notes: "", plannedSeconds: 30, accent: .teal)
    #expect(throws: TalkTimerError.duplicatePartId) {
      _ = try TalkPlan.make(
        id: UUID(),
        title: "Dupes",
        parts: [p1, p2],
        targetSlotSeconds: nil,
        pacingMode: .fixed,
        scheduleToleranceSeconds: 15
      )
    }
  }

  @Test("Part reordering preserves total duration and all part identities")
  func movePartConservesTotalDuration() throws {
    let plan = try samplePlan()
    let originalTotal = plan.totalPlannedSeconds()
    #expect(originalTotal == 360)

    let movedDown = try TalkEditor.movePart(from: 0, to: 2, in: plan)
    #expect(movedDown.totalPlannedSeconds() == originalTotal)
    #expect(movedDown.parts.map(\.title) == ["Core Idea", "Demo", "Hook"])

    let movedBack = try TalkEditor.movePart(from: 2, to: 0, in: movedDown)
    #expect(movedBack.totalPlannedSeconds() == originalTotal)
    #expect(movedBack.parts == plan.parts)
  }

  @Test("Removing last part is rejected; removing a part adjusts total exactly")
  func removePartBoundsAndTotal() throws {
    let plan = try samplePlan()
    let afterRemove = try TalkEditor.removePart(at: 1, from: plan)
    #expect(afterRemove.parts.count == 2)
    #expect(afterRemove.totalPlannedSeconds() == 180)

    let single = try TalkEditor.removePart(at: 0, from: afterRemove)
    #expect(throws: TalkTimerError.emptyPartList) {
      _ = try TalkEditor.removePart(at: 0, from: single)
    }
  }

  @Test("Adaptive rollover distributes banked time and conserves total talk budget")
  func adaptiveRolloverConservation() throws {
    let plan = try samplePlan(mode: .rollover, tolerance: 15)
    var session = PlaybackSession.make(plan: plan, talkWarnBeforeSeconds: 30)
    session.start(at: 0)

    // Finish Part 0 (planned 60s, minExpected 45s) early at 30s -> 30s banked!
    let alerts = session.advancePart(at: 30)
    #expect(alerts.contains { PlaybackSession.isPartUnderTimeAlert($0) })
    #expect(session.completedDriftSeconds == -30)
    #expect(session.currentSchedulePaceStatus() == .ahead(seconds: 30))

    // Remaining 2 parts (180s, 120s) split +30s -> +15s each (195s and 135s).
    let part1Budget = session.currentPartEffectiveBudget()
    #expect(part1Budget == 195)
    let part2Budget = PacingEngine.effectivePartBudget(
      plannedSeconds: 120,
      completedDriftSeconds: session.completedDriftSeconds,
      remainingPartCount: 2,
      isCurrentPart: false,
      bonusSeconds: 0,
      mode: .rollover
    )
    #expect(part2Budget == 135)
    #expect(session.completedActualSeconds + (part1Budget ?? 0) + part2Budget == plan.totalPlannedSeconds())
  }

  @Test("Alert latches fire wrap-up and overtime at most once per part")
  func alertLatchDeduplication() throws {
    let plan = try samplePlan(mode: .fixed)
    var session = PlaybackSession.make(plan: plan, talkWarnBeforeSeconds: 30)
    session.start(at: 100)

    // Part 0: planned 60s, warnBefore 15s (wrapUp starts at 45s)
    #expect(session.tick(at: 140).isEmpty)
    #expect(session.currentPartPaceStatus() == .onTrack)

    let wrapAlerts = session.tick(at: 146)
    #expect(wrapAlerts.count == 1)
    #expect(PlaybackSession.isPartWrapUpAlert(wrapAlerts[0]))
    #expect(session.currentPartPaceStatus() == .wrapUp)

    // Second tick still in wrap-up emits no duplicate alert.
    #expect(session.tick(at: 150).isEmpty)

    // Cross overtime at 60s elapsed (t = 162 -> +2s overtime).
    let overAlerts = session.tick(at: 162)
    #expect(overAlerts.count == 1)
    #expect(PlaybackSession.isPartOvertimeAlert(overAlerts[0]))
    #expect(session.currentPartPaceStatus() == .overtime)

    // Subsequent ticks in overtime emit zero duplicate alerts.
    #expect(session.tick(at: 163).isEmpty)
    #expect(session.tick(at: 170).isEmpty)

    // Extending by +30s moves elapsed (70s) back under new budget (90s), re-arming overtime.
    session.extendCurrentPart(by: 30)
    #expect(session.currentPartPaceStatus() == .onTrack)
    let overAgain = session.tick(at: 195)
    #expect(overAgain.contains { PlaybackSession.isPartOvertimeAlert($0) })
  }

  @Test("Pause/resume never adds paused time, and rewind conserves every second")
  func pauseResumeAndRewindTimeConservation() throws {
    let plan = try samplePlan(mode: .fixed)
    var session = PlaybackSession.make(plan: plan, talkWarnBeforeSeconds: 30)
    session.start(at: 10)
    _ = session.tick(at: 40) // 30s elapsed
    _ = session.pause(at: 45) // 35s elapsed
    #expect(session.totalElapsedSeconds == 35)

    // Remain paused for 1000 wall-clock seconds.
    #expect(session.tick(at: 500).isEmpty)
    session.resume(at: 1045)
    #expect(session.totalElapsedSeconds == 35)
    #expect(session.currentPartElapsedSeconds == 35)

    // Advance to Part 1 at t = 1055 (+10s -> 45s on Part 0).
    _ = session.advancePart(at: 1055)
    #expect(session.activePartIndex == 1)
    #expect(session.totalElapsedSeconds == 45)

    // Spend 4s on Part 1, realize accidental tap, and rewind.
    session.rewindPart(at: 1059)
    #expect(session.activePartIndex == 0)
    #expect(session.currentPartElapsedSeconds == 49)
    #expect(session.totalElapsedSeconds == 49)
    #expect(session.completedParts.isEmpty)
  }

  @Test("Sync targets to actuals updates durations while keeping plan valid")
  func syncTargetsToActuals() throws {
    let plan = try samplePlan()
    var session = PlaybackSession.make(plan: plan, talkWarnBeforeSeconds: 30)
    session.start(at: 0)
    _ = session.advancePart(at: 50)
    _ = session.advancePart(at: 210)
    _ = session.advancePart(at: 350)
    #expect(session.phase == .finished)

    let synced = try TalkEditor.syncTargetsToActuals(records: session.completedParts, in: plan)
    #expect(synced.isValid)
    #expect(synced.parts.map(\.plannedSeconds) == [50, 160, 140])
    #expect(synced.totalPlannedSeconds() == 350)
  }

  @Test("Starter presets build valid talks and DurationFormat renders cleanly")
  func presetsAndFormatting() {
    let library = TalkPresets.starterLibrary()
    #expect(library.count == 3)
    for talk in library {
      #expect(talk.isValid)
      #expect(talk.totalPlannedSeconds() > 0)
    }
    #expect(DurationFormat.clock(125) == "2:05")
    #expect(DurationFormat.countdown(remainingSeconds: -18) == "+0:18")
    #expect(DurationFormat.signedDelta(-45) == "-0:45")
  }

  @Test("Generic EditHistory preserves exact undo/redo inverse laws and bounded depth")
  func editHistoryUndoRedoLaws() throws {
    let plan0 = try samplePlan()
    var history = EditHistory.make(initial: plan0, maxDepth: 3)
    #expect(history.isValid)
    #expect(!history.canUndo)
    #expect(!history.canRedo)

    // Recording identical state is a no-op.
    history.record(plan0)
    #expect(!history.canUndo)

    let plan1 = try TalkEditor.movePart(from: 0, to: 2, in: plan0)
    history.record(plan1)
    #expect(history.current == plan1)
    #expect(history.canUndo)

    let beforeUndo = history
    let didUndo = history.undo()
    #expect(didUndo)
    #expect(history.current == plan0)
    #expect(history.canRedo)

    // Undo followed by redo restores the exact snapshot.
    let didRedo = history.redo()
    #expect(didRedo)
    #expect(history == beforeUndo)

    // Bounded depth drops oldest entry cleanly when exceeding maxDepth.
    let plan2 = try TalkEditor.removePart(at: 0, from: plan1)
    let plan3 = try TalkEditor.appendPart(try samplePart("Extra", seconds: 45), to: plan2)
    let plan4 = try TalkEditor.appendPart(try samplePart("Q&A", seconds: 60), to: plan3)
    history.record(plan2)
    history.record(plan3)
    history.record(plan4)
    #expect(history.past.count == 3)
    #expect(history.isValid)
  }

  @Test("Projected finish time is monotone and never below total elapsed")
  func projectedTotalTimeMonotonicity() throws {
    let plan = try samplePlan(mode: .fixed) // 60 + 180 + 120 = 360s
    var session = PlaybackSession.make(plan: plan, talkWarnBeforeSeconds: 30)
    session.start(at: 0)
    #expect(session.currentProjectedTotalSeconds() == 360)

    // Finish Part 0 (60s) early at 40s -> projected finish drops to 340s (-20s ahead).
    _ = session.advancePart(at: 40)
    #expect(session.currentProjectedTotalSeconds() == 340)

    // Run Part 1 (180s) into 25s overtime (205s actual on Part 1 -> total 245s) -> projected 365s.
    _ = session.tick(at: 245)
    let proj1 = session.currentProjectedTotalSeconds()
    #expect(proj1 == 365)
    #expect(proj1 >= session.totalElapsedSeconds)

    _ = session.tick(at: 260)
    let proj2 = session.currentProjectedTotalSeconds()
    #expect(proj2 >= proj1)
    #expect(proj2 == 380)
  }

  @Test("Verified OutlineCodec round-trips durations and outline lines cleanly")
  func outlineCodecRoundTrip() throws {
    for seconds in [1, 9, 59, 60, 90, 605, 3600, 14_400] {
      let formatted = OutlineCodec.formatDuration(seconds)
      let parsed = try OutlineCodec.parseDuration(formatted)
      #expect(parsed == seconds)
    }

    let line = try OutlineCodec.formatOutlineLine(title: "Live Demo", plannedSeconds: 315)
    #expect(line == "Live Demo | 5:15")
    let parsedLine = try OutlineCodec.parseOutlineLine(line)
    #expect(parsedLine == ParsedOutlinePart(title: "Live Demo", plannedSeconds: 315))

    // Plain seconds & extra whitespace also parse cleanly.
    let plain = try OutlineCodec.parseOutlineLine("  Hook  |  45  ")
    #expect(plain == ParsedOutlinePart(title: "Hook", plannedSeconds: 45))

    #expect(throws: OutlineCodecError.missingSeparator) {
      _ = try OutlineCodec.parseOutlineLine("No pipe here")
    }
    #expect(throws: OutlineCodecError.reservedCharacterInTitle) {
      _ = try OutlineCodec.formatOutlineLine(title: "Bad | Title", plannedSeconds: 60)
    }
    #expect(throws: OutlineCodecError.durationOutOfRange) {
      _ = try OutlineCodec.parseDuration("0:00")
    }
  }
}
