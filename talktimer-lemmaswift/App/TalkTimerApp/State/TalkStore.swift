import Foundation
import Observation
import TalkTimerCodec
import TalkTimerCore

struct OutlineImportError: Error {
  let message: String
}

private struct PersistedLibrary: Codable {
  var talks: [TalkPlan]
  var runs: [RehearsalRun]
}

@MainActor
@Observable
final class TalkStore {
  var talks: [TalkPlan] = []
  var runs: [RehearsalRun] = []
  var lastErrorMessage: String?

  @ObservationIgnored private let storageURL: URL
  private var histories: [UUID: EditHistory<TalkPlan>] = [:]

  init(storageURL: URL? = nil) {
    if let storageURL {
      self.storageURL = storageURL
    } else {
      let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        ?? FileManager.default.temporaryDirectory
      self.storageURL = docs.appendingPathComponent("talktimer-library.json")
    }
    load()
  }

  func talk(for id: UUID) -> TalkPlan? {
    talks.first { $0.id == id }
  }

  func runs(for talkId: UUID) -> [RehearsalRun] {
    runs.filter { $0.talkId == talkId }.sorted { $0.recordedAt > $1.recordedAt }
  }

  @discardableResult
  func createBlankTalk() -> TalkPlan? {
    do {
      let opening = try TalkPart.makeWithDefaults(
        id: UUID(),
        title: "Opening",
        notes: "Set the context and hook the room",
        plannedSeconds: 120,
        accent: .indigo
      )
      let main = try TalkPart.makeWithDefaults(
        id: UUID(),
        title: "Main Section",
        notes: "Walk through the key idea",
        plannedSeconds: 300,
        accent: .teal
      )
      let wrap = try TalkPart.makeWithDefaults(
        id: UUID(),
        title: "Wrap-Up",
        notes: "Summarize takeaways",
        plannedSeconds: 60,
        accent: .amber
      )
      let plan = try TalkPlan.make(
        id: UUID(),
        title: "New Talk",
        parts: [opening, main, wrap],
        targetSlotSeconds: nil,
        pacingMode: .fixed,
        scheduleToleranceSeconds: 30
      )
      talks.insert(plan, at: 0)
      save()
      return plan
    } catch {
      lastErrorMessage = "Could not create talk: \(error)"
      return nil
    }
  }

  @discardableResult
  func addPreset(_ plan: TalkPlan) -> TalkPlan {
    talks.insert(plan, at: 0)
    save()
    return plan
  }

  func duplicateTalk(_ plan: TalkPlan) {
    do {
      let clonedParts = try plan.parts.map { part in
        try TalkPart.make(
          id: UUID(),
          title: part.title,
          notes: part.notes,
          plannedSeconds: part.plannedSeconds,
          minExpectedSeconds: part.minExpectedSeconds,
          warnBeforeSeconds: part.warnBeforeSeconds,
          accent: part.accent
        )
      }
      let copy = try TalkPlan.make(
        id: UUID(),
        title: "\(plan.title) Copy",
        parts: clonedParts,
        targetSlotSeconds: plan.targetSlotSeconds,
        pacingMode: plan.pacingMode,
        scheduleToleranceSeconds: plan.scheduleToleranceSeconds
      )
      talks.insert(copy, at: 0)
      save()
    } catch {
      lastErrorMessage = "Could not duplicate talk: \(error)"
    }
  }

  func deleteTalks(at offsets: IndexSet) {
    let removedIds = Set(offsets.map { talks[$0].id })
    talks.remove(atOffsets: offsets)
    runs.removeAll { removedIds.contains($0.talkId) }
    for id in removedIds {
      histories.removeValue(forKey: id)
    }
    save()
  }

  func updateTalk(_ updated: TalkPlan, recordHistory: Bool = true) {
    guard let idx = talks.firstIndex(where: { $0.id == updated.id }) else { return }
    let previous = talks[idx]
    if recordHistory {
      var history = histories[updated.id] ?? EditHistory.make(initial: previous, maxDepth: HistoryLimits.defaultDepth)
      history.record(updated)
      histories[updated.id] = history
    }
    talks[idx] = updated
    save()
  }

  func canUndo(talkId: UUID) -> Bool {
    histories[talkId]?.canUndo ?? false
  }

  func canRedo(talkId: UUID) -> Bool {
    histories[talkId]?.canRedo ?? false
  }

  func undoTalk(talkId: UUID) {
    guard var history = histories[talkId], history.undo() else { return }
    histories[talkId] = history
    updateTalk(history.current, recordHistory: false)
  }

  func redoTalk(talkId: UUID) {
    guard var history = histories[talkId], history.redo() else { return }
    histories[talkId] = history
    updateTalk(history.current, recordHistory: false)
  }

  /// Exports a talk's parts using the formally verified ASCII `OutlineCodec.formatOutlineLine`.
  func exportOutline(for talkId: UUID) -> String {
    guard let current = talk(for: talkId) else { return "" }
    var lines: [String] = []
    for part in current.parts {
      let asciiTitle = Self.sanitizeASCIIOutlineTitle(part.title)
      if let line = try? OutlineCodec.formatOutlineLine(title: asciiTitle, plannedSeconds: part.plannedSeconds) {
        lines.append(line)
      }
    }
    return lines.joined(separator: "\n")
  }

  /// Imports a multi-line `"Title | M:SS"` outline via the verified `OutlineCodec.parseOutlineLine`
  /// and verified `TalkPlan.make` smart constructor.
  func importOutline(title: String, outlineText: String) -> Result<TalkPlan, OutlineImportError> {
    let rawLines = outlineText
      .replacingOccurrences(of: "\r\n", with: "\n")
      .replacingOccurrences(of: "\r", with: "\n")
      .components(separatedBy: "\n")
      .map { $0.trimmingCharacters(in: .whitespaces) }
      .filter { !$0.isEmpty }

    if rawLines.isEmpty {
      return .failure(OutlineImportError(message: "Enter at least one line in \"Title | M:SS\" format."))
    }

    var builtParts: [TalkPart] = []
    for (lineIdx, rawLine) in rawLines.enumerated() {
      let asciiLine = Self.sanitizeASCIILine(rawLine)
      guard asciiLine.count <= OutlineCodec.maxLineLength else {
        return .failure(OutlineImportError(message: "Line \(lineIdx + 1) is too long (max \(OutlineCodec.maxLineLength) characters)."))
      }
      do {
        let parsed = try OutlineCodec.parseOutlineLine(asciiLine)
        let accent = PartAccent.allCases[lineIdx % PartAccent.allCases.count]
        let part = try TalkPart.makeWithDefaults(
          id: UUID(),
          title: parsed.title,
          notes: "",
          plannedSeconds: parsed.plannedSeconds,
          accent: accent
        )
        builtParts.append(part)
      } catch let err as OutlineCodecError {
        return .failure(OutlineImportError(message: "Line \(lineIdx + 1): \(Self.describeCodecError(err))"))
      } catch {
        return .failure(OutlineImportError(message: "Line \(lineIdx + 1): Invalid part duration."))
      }
    }

    let cleanTalkTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
    do {
      let plan = try TalkPlan.make(
        id: UUID(),
        title: cleanTalkTitle.isEmpty ? "Imported Talk" : cleanTalkTitle,
        parts: builtParts,
        targetSlotSeconds: nil,
        pacingMode: .fixed,
        scheduleToleranceSeconds: 30
      )
      talks.insert(plan, at: 0)
      save()
      return .success(plan)
    } catch {
      return .failure(OutlineImportError(message: "Could not create talk: \(error)"))
    }
  }

  private static func sanitizeASCIILine(_ input: String) -> String {
    let scalars = input.unicodeScalars.filter { $0.value >= 32 && $0.value <= 126 }
    return String(String.UnicodeScalarView(scalars))
  }

  private static func sanitizeASCIIOutlineTitle(_ input: String) -> String {
    let ascii = sanitizeASCIILine(input)
      .replacingOccurrences(of: "|", with: "-")
      .trimmingCharacters(in: .whitespaces)
    let limited = String(ascii.prefix(OutlineCodec.maxLineLength - 16))
    return limited.isEmpty ? "Part" : limited
  }

  private static func describeCodecError(_ error: OutlineCodecError) -> String {
    switch error {
    case .emptyInput: "Empty line."
    case .missingSeparator: "Missing '|' separator (expected \"Title | M:SS\")."
    case .invalidDurationFormat: "Invalid duration (use \"M:SS\" or seconds)."
    case .durationOutOfRange: "Duration must be between 0:01 and 240:00."
    case .emptyTitle: "Part title cannot be empty."
    case .reservedCharacterInTitle: "Title cannot contain extra '|' characters."
    }
  }

  func updateTalkMetadata(
    talkId: UUID,
    title: String,
    targetSlotSeconds: Int?,
    pacingMode: PacingMode,
    scheduleToleranceSeconds: Int
  ) {
    guard let current = talk(for: talkId) else { return }
    do {
      let updated = try TalkPlan.make(
        id: current.id,
        title: title,
        parts: current.parts,
        targetSlotSeconds: targetSlotSeconds,
        pacingMode: pacingMode,
        scheduleToleranceSeconds: scheduleToleranceSeconds
      )
      updateTalk(updated)
    } catch {
      lastErrorMessage = "Invalid talk settings: \(error)"
    }
  }

  func appendPart(
    to talkId: UUID,
    title: String,
    notes: String,
    plannedSeconds: Int,
    accent: PartAccent
  ) {
    guard let current = talk(for: talkId) else { return }
    do {
      let part = try TalkPart.makeWithDefaults(
        id: UUID(),
        title: title,
        notes: notes,
        plannedSeconds: plannedSeconds,
        accent: accent
      )
      let next = try TalkEditor.appendPart(part, to: current)
      updateTalk(next)
    } catch {
      lastErrorMessage = "Could not add part: \(error)"
    }
  }

  func updatePart(in talkId: UUID, at index: Int, with part: TalkPart) {
    guard let current = talk(for: talkId) else { return }
    do {
      let next = try TalkEditor.updatePart(at: index, with: part, in: current)
      updateTalk(next)
    } catch {
      lastErrorMessage = "Could not update part: \(error)"
    }
  }

  func removePart(in talkId: UUID, at index: Int) {
    guard let current = talk(for: talkId) else { return }
    do {
      let next = try TalkEditor.removePart(at: index, from: current)
      updateTalk(next)
    } catch {
      lastErrorMessage = "A talk must keep at least one part."
    }
  }

  func moveParts(in talkId: UUID, from source: IndexSet, to destination: Int) {
    guard let current = talk(for: talkId), let sourceIndex = source.first else { return }
    let targetIndex = sourceIndex < destination ? destination - 1 : destination
    guard targetIndex >= 0, targetIndex < current.parts.count else { return }
    do {
      let next = try TalkEditor.movePart(from: sourceIndex, to: targetIndex, in: current)
      updateTalk(next)
    } catch {
      lastErrorMessage = "Could not reorder parts: \(error)"
    }
  }

  func recordRehearsalRun(_ run: RehearsalRun) {
    runs.insert(run, at: 0)
    save()
  }

  func syncTargetsToActuals(talkId: UUID, records: [CompletedPartRecord]) {
    guard let current = talk(for: talkId) else { return }
    do {
      let next = try TalkEditor.syncTargetsToActuals(records: records, in: current)
      updateTalk(next)
    } catch {
      lastErrorMessage = "Could not sync targets to actuals: \(error)"
    }
  }

  private func load() {
    guard let data = try? Data(contentsOf: storageURL),
          let decoded = try? JSONDecoder().decode(PersistedLibrary.self, from: data),
          !decoded.talks.isEmpty
    else {
      talks = TalkPresets.starterLibrary()
      runs = []
      save()
      return
    }
    talks = decoded.talks.filter(\.isValid)
    if talks.isEmpty {
      talks = TalkPresets.starterLibrary()
    }
    runs = decoded.runs
  }

  private func save() {
    let payload = PersistedLibrary(talks: talks, runs: runs)
    if let encoded = try? JSONEncoder().encode(payload) {
      try? encoded.write(to: storageURL, options: [.atomic])
    }
  }
}
