// Offline-first multi-device CRDT document store for synced sayings/notes.
// Composes LWWRegister<String> (text & author), ORSet<String> (tags),
// LWWBool (deletion tombstone), and GCounter (cross-device view counter).

public struct SyncedNote: Codable, Equatable, Hashable, Sendable {
  public let id: Int
  public let text: LWWRegister<String>
  public let author: LWWRegister<String>
  public let tags: ORSet<String>
  public let deleted: LWWBool
  public let views: GCounter

  public init(
    id: Int,
    text: LWWRegister<String>,
    author: LWWRegister<String>,
    tags: ORSet<String>,
    deleted: LWWBool,
    views: GCounter
  ) {
    self.id = id
    self.text = text
    self.author = author
    self.tags = tags
    self.deleted = deleted
    self.views = views
  }

  //@ verify
  //@ pure
  public var isLive: Bool {
    !deleted.value
  }

  //@ verify
  //@ pure
  public func merge(with other: SyncedNote) -> SyncedNote {
    SyncedNote(
      id: id,
      text: text.merge(with: other.text),
      author: author.merge(with: other.author),
      tags: tags.merge(with: other.tags),
      deleted: deleted.merge(with: other.deleted),
      views: views.merge(with: other.views)
    )
  }
}

public struct SyncedLibrary: Codable, Equatable, Hashable, Sendable {
  public let notes: Dictionary<Int, SyncedNote>
  public let clock: Timestamp

  public init(notes: Dictionary<Int, SyncedNote>, clock: Timestamp) {
    self.notes = notes
    self.clock = clock
  }

  //@ verify
  //@ pure
  //@ requires replicaId >= 0
  public static func empty(replicaId: Int) -> SyncedLibrary {
    SyncedLibrary(notes: [:], clock: Timestamp(logical: 0, replicaId: replicaId))
  }

  //@ verify
  //@ pure
  //@ requires clock.isValid && replicaId >= 0
  public func createNote(
    id: Int,
    text: String,
    author: String,
    replicaId: Int
  ) -> SyncedLibrary {
    let ts = clock.next(for: replicaId)
    let note = SyncedNote(
      id: id,
      text: LWWRegister(value: text, timestamp: ts),
      author: LWWRegister(value: author, timestamp: ts),
      tags: ORSet<String>.empty,
      deleted: LWWBool(value: false, timestamp: ts),
      views: GCounter.zero
    )
    var updated = notes
    updated[id] = note
    return SyncedLibrary(notes: updated, clock: ts)
  }

  //@ verify
  //@ pure
  //@ requires clock.isValid && replicaId >= 0
  public func editText(id: Int, text: String, replicaId: Int) -> SyncedLibrary {
    guard let existing = notes[id] else { return self }
    let ts = clock.next(for: replicaId)
    let updatedNote = SyncedNote(
      id: existing.id,
      text: existing.text.updated(to: text, at: ts),
      author: existing.author,
      tags: existing.tags,
      deleted: existing.deleted,
      views: existing.views
    )
    var updated = notes
    updated[id] = updatedNote
    return SyncedLibrary(notes: updated, clock: ts)
  }

  //@ verify
  //@ pure
  //@ requires clock.isValid && replicaId >= 0
  public func addTag(id: Int, tag: String, replicaId: Int) -> SyncedLibrary {
    guard let existing = notes[id] else { return self }
    let ts = clock.next(for: replicaId)
    let updatedNote = SyncedNote(
      id: existing.id,
      text: existing.text,
      author: existing.author,
      tags: existing.tags.add(tag, tag: ts),
      deleted: existing.deleted,
      views: existing.views
    )
    var updated = notes
    updated[id] = updatedNote
    return SyncedLibrary(notes: updated, clock: ts)
  }

  //@ verify
  //@ pure
  public func removeTag(id: Int, tag: String) -> SyncedLibrary {
    guard let existing = notes[id] else { return self }
    let updatedNote = SyncedNote(
      id: existing.id,
      text: existing.text,
      author: existing.author,
      tags: existing.tags.remove(tag),
      deleted: existing.deleted,
      views: existing.views
    )
    var updated = notes
    updated[id] = updatedNote
    return SyncedLibrary(notes: updated, clock: clock)
  }

  //@ verify
  //@ pure
  //@ requires replicaId >= 0
  public func recordView(id: Int, replicaId: Int) -> SyncedLibrary {
    guard let existing = notes[id] else { return self }
    let updatedNote = SyncedNote(
      id: existing.id,
      text: existing.text,
      author: existing.author,
      tags: existing.tags,
      deleted: existing.deleted,
      views: existing.views.increment(replicaId: replicaId, by: 1)
    )
    var updated = notes
    updated[id] = updatedNote
    return SyncedLibrary(notes: updated, clock: clock)
  }

  //@ verify
  //@ pure
  public func merge(with other: SyncedLibrary) -> SyncedLibrary {
    SyncedLibrary(
      notes: notes.merging(other.notes) { a, b in a.merge(with: b) },
      clock: clock.join(other.clock)
    )
  }
}
