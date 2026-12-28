import DecisionCore
import Foundation
import Observation

/// Observable app store managing the user's saved decision library, local JSON persistence,
/// and per-decision formally verified `DecisionHistory` undo/redo stacks.
@MainActor
@Observable
final class DecisionStore {
  private(set) var records: [DecisionRecord] = []
  private var histories: [UUID: DecisionHistory<Decision>] = [:]
  var lastErrorMessage: String?

  private let storageURL: URL

  init(storageURL: URL? = nil) {
    if let storageURL {
      self.storageURL = storageURL
    } else {
      let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        ?? FileManager.default.temporaryDirectory
      let folder = base.appendingPathComponent("Decido", isDirectory: true)
      self.storageURL = folder.appendingPathComponent("decisions.json")
    }
    load()
  }

  // MARK: - Lookup

  func record(for id: UUID) -> DecisionRecord? {
    records.first { $0.id == id }
  }

  func canUndo(_ id: UUID) -> Bool {
    histories[id]?.canUndo ?? false
  }

  func canRedo(_ id: UUID) -> Bool {
    histories[id]?.canRedo ?? false
  }

  // MARK: - Library Management

  @discardableResult
  func createDecision(
    title: String,
    question: String,
    optionAName: String,
    optionASubtitle: String,
    optionBName: String,
    optionBSubtitle: String
  ) -> DecisionRecord {
    let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
    let trimmedA = optionAName.trimmingCharacters(in: .whitespacesAndNewlines)
    let trimmedB = optionBName.trimmingCharacters(in: .whitespacesAndNewlines)
    let decision = Decision(
      id: UUID(),
      title: trimmedTitle.isEmpty ? "Untitled Decision" : trimmedTitle,
      question: question.trimmingCharacters(in: .whitespacesAndNewlines),
      optionA: DecisionOption(
        name: trimmedA.isEmpty ? "Option A" : trimmedA,
        subtitle: optionASubtitle.trimmingCharacters(in: .whitespacesAndNewlines),
        factors: []
      ),
      optionB: DecisionOption(
        name: trimmedB.isEmpty ? "Option B" : trimmedB,
        subtitle: optionBSubtitle.trimmingCharacters(in: .whitespacesAndNewlines),
        factors: []
      )
    )
    let record = DecisionRecord(decision: decision)
    records.insert(record, at: 0)
    histories[decision.id] = DecisionHistory.make(
      initial: decision,
      maxDepth: DecisionLimits.maxHistoryEntries
    )
    save()
    return record
  }

  @discardableResult
  func addPreset(_ decision: Decision) -> DecisionRecord {
    // Re-key IDs so duplicating a preset creates an independent decision.
    let freshA = decision.optionA.factors.map {
      DecisionFactor(id: UUID(), text: $0.text, notes: $0.notes, kind: $0.kind, importance: $0.importance)
    }
    let freshB = decision.optionB.factors.map {
      DecisionFactor(id: UUID(), text: $0.text, notes: $0.notes, kind: $0.kind, importance: $0.importance)
    }
    let copy = Decision(
      id: UUID(),
      title: decision.title,
      question: decision.question,
      optionA: DecisionOption(name: decision.optionA.name, subtitle: decision.optionA.subtitle, factors: freshA),
      optionB: DecisionOption(name: decision.optionB.name, subtitle: decision.optionB.subtitle, factors: freshB)
    )
    let record = DecisionRecord(decision: copy)
    records.insert(record, at: 0)
    histories[copy.id] = DecisionHistory.make(initial: copy, maxDepth: DecisionLimits.maxHistoryEntries)
    save()
    return record
  }

  func duplicateDecision(id: UUID) {
    guard let existing = record(for: id) else { return }
    let freshA = existing.decision.optionA.factors.map {
      DecisionFactor(id: UUID(), text: $0.text, notes: $0.notes, kind: $0.kind, importance: $0.importance)
    }
    let freshB = existing.decision.optionB.factors.map {
      DecisionFactor(id: UUID(), text: $0.text, notes: $0.notes, kind: $0.kind, importance: $0.importance)
    }
    let copy = Decision(
      id: UUID(),
      title: "\(existing.decision.title) Copy",
      question: existing.decision.question,
      optionA: DecisionOption(
        name: existing.decision.optionA.name,
        subtitle: existing.decision.optionA.subtitle,
        factors: freshA
      ),
      optionB: DecisionOption(
        name: existing.decision.optionB.name,
        subtitle: existing.decision.optionB.subtitle,
        factors: freshB
      )
    )
    let record = DecisionRecord(decision: copy)
    records.insert(record, at: 0)
    histories[copy.id] = DecisionHistory.make(initial: copy, maxDepth: DecisionLimits.maxHistoryEntries)
    save()
  }

  func deleteDecision(id: UUID) {
    records.removeAll { $0.id == id }
    histories.removeValue(forKey: id)
    save()
  }

  func deleteDecisions(at offsets: IndexSet) {
    let ids = offsets.compactMap { idx in records.indices.contains(idx) ? records[idx].id : nil }
    for id in ids {
      histories.removeValue(forKey: id)
    }
    records.remove(atOffsets: offsets)
    save()
  }

  // MARK: - Verified Decision Edits

  func updateMetadata(
    id: UUID,
    title: String,
    question: String,
    optionAName: String,
    optionASubtitle: String,
    optionBName: String,
    optionBSubtitle: String
  ) {
    mutate(id: id) { current in
      let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
      let trimmedA = optionAName.trimmingCharacters(in: .whitespacesAndNewlines)
      let trimmedB = optionBName.trimmingCharacters(in: .whitespacesAndNewlines)
      return Decision(
        id: current.id,
        title: trimmedTitle.isEmpty ? current.title : trimmedTitle,
        question: question.trimmingCharacters(in: .whitespacesAndNewlines),
        optionA: DecisionOption(
          name: trimmedA.isEmpty ? "Option A" : trimmedA,
          subtitle: optionASubtitle.trimmingCharacters(in: .whitespacesAndNewlines),
          factors: current.optionA.factors
        ),
        optionB: DecisionOption(
          name: trimmedB.isEmpty ? "Option B" : trimmedB,
          subtitle: optionBSubtitle.trimmingCharacters(in: .whitespacesAndNewlines),
          factors: current.optionB.factors
        )
      )
    }
  }

  func appendFactor(
    text: String,
    notes: String = "",
    kind: FactorKind,
    importance: Importance,
    to side: OptionSide,
    in id: UUID
  ) {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    let raw = DecisionFactor(
      id: UUID(),
      text: trimmed,
      notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
      kind: kind,
      importance: importance
    )
    let canonical = raw.withImportance(importance)
    mutateThrowing(id: id) { current in
      try DecisionEditor.appendFactor(canonical, to: side, in: current)
    }
  }

  func updateFactor(
    at index: Int,
    on side: OptionSide,
    with factor: DecisionFactor,
    in id: UUID
  ) {
    let canonical = factor.withImportance(factor.importance)
    mutateThrowing(id: id) { current in
      try DecisionEditor.updateFactor(at: index, on: side, with: canonical, in: current)
    }
  }

  func setImportance(
    at index: Int,
    on side: OptionSide,
    to importance: Importance,
    in id: UUID
  ) {
    mutateThrowing(id: id) { current in
      try DecisionEditor.setImportance(at: index, on: side, to: importance, in: current)
    }
  }

  func toggleKind(at index: Int, on side: OptionSide, in id: UUID) {
    mutateThrowing(id: id) { current in
      try DecisionEditor.toggleKind(at: index, on: side, in: current)
    }
  }

  func removeFactor(at index: Int, from side: OptionSide, in id: UUID) {
    mutateThrowing(id: id) { current in
      try DecisionEditor.removeFactor(at: index, from: side, in: current)
    }
  }

  func moveFactor(from sourceIndex: Int, to destinationIndex: Int, on side: OptionSide, in id: UUID) {
    mutateThrowing(id: id) { current in
      try DecisionEditor.moveFactor(from: sourceIndex, to: destinationIndex, on: side, in: current)
    }
  }

  func swapOptions(in id: UUID) {
    mutate(id: id) { current in
      DecisionEditor.swapOptions(in: current)
    }
  }

  func undo(id: UUID) {
    guard var history = histories[id], history.undo() else { return }
    histories[id] = history
    applyDecision(history.current)
  }

  func redo(id: UUID) {
    guard var history = histories[id], history.redo() else { return }
    histories[id] = history
    applyDecision(history.current)
  }

  // MARK: - Internal Helpers

  private func mutate(id: UUID, transform: (Decision) -> Decision) {
    guard let index = records.firstIndex(where: { $0.id == id }) else { return }
    let current = records[index].decision
    let next = transform(current)
    commit(next, at: index)
  }

  private func mutateThrowing(id: UUID, transform: (Decision) throws -> Decision) {
    guard let index = records.firstIndex(where: { $0.id == id }) else { return }
    let current = records[index].decision
    do {
      let next = try transform(current)
      commit(next, at: index)
    } catch let error as DecisionError {
      lastErrorMessage = describe(error)
    } catch {
      lastErrorMessage = error.localizedDescription
    }
  }

  private func commit(_ next: Decision, at index: Int) {
    let id = next.id
    var history = histories[id] ?? DecisionHistory.make(
      initial: records[index].decision,
      maxDepth: DecisionLimits.maxHistoryEntries
    )
    history.record(next)
    histories[id] = history
    records[index].decision = next
    records[index].updatedAt = Date()
    save()
  }

  private func applyDecision(_ decision: Decision) {
    guard let index = records.firstIndex(where: { $0.id == decision.id }) else { return }
    records[index].decision = decision
    records[index].updatedAt = Date()
    save()
  }

  private func describe(_ error: DecisionError) -> String {
    switch error {
    case .tooManyFactors:
      return "Each option supports up to \(DecisionLimits.maxFactorsPerOption) factors."
    case .duplicateFactorId:
      return "That factor already exists in this option."
    case .indexOutOfBounds, .invalidTargetIndex:
      return "Unable to update that factor position."
    }
  }

  // MARK: - Persistence

  private func load() {
    guard FileManager.default.fileExists(atPath: storageURL.path) else {
      records = DecisionPresets.defaultLibrary()
      for record in records {
        histories[record.id] = DecisionHistory.make(
          initial: record.decision,
          maxDepth: DecisionLimits.maxHistoryEntries
        )
      }
      save()
      return
    }
    do {
      let data = try Data(contentsOf: storageURL)
      let decoded = try JSONDecoder().decode([DecisionRecord].self, from: data)
      records = decoded
      for record in records {
        histories[record.id] = DecisionHistory.make(
          initial: record.decision,
          maxDepth: DecisionLimits.maxHistoryEntries
        )
      }
    } catch {
      records = DecisionPresets.defaultLibrary()
      for record in records {
        histories[record.id] = DecisionHistory.make(
          initial: record.decision,
          maxDepth: DecisionLimits.maxHistoryEntries
        )
      }
    }
  }

  private func save() {
    do {
      let folder = storageURL.deletingLastPathComponent()
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      let encoder = JSONEncoder()
      encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
      let data = try encoder.encode(records)
      try data.write(to: storageURL, options: [.atomic])
    } catch {
      lastErrorMessage = "Could not save decisions: \(error.localizedDescription)"
    }
  }
}
