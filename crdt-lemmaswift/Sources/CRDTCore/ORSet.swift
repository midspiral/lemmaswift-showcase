// Generic Observed-Remove Set (OR-Set / Add-Wins Set) CRDT.
// Each added element is tagged with a unique Timestamp. Removing an element
// tombstones only the tags currently observed locally, so a concurrent `add`
// with a fresh tag on another replica wins cleanly on merge.

public struct ORSet<Element: Hashable>: Equatable {
  public let entries: Dictionary<Element, Set<Timestamp>>
  public let tombstones: Set<Timestamp>

  public init(entries: Dictionary<Element, Set<Timestamp>>, tombstones: Set<Timestamp>) {
    self.entries = entries
    self.tombstones = tombstones
  }

  //@ verify
  //@ pure
  public static var empty: ORSet<Element> {
    ORSet(entries: [:], tombstones: [])
  }

  //@ verify
  //@ pure
  public func contains(_ element: Element) -> Bool {
    if let tags = entries[element] {
      return !tags.subtracting(tombstones).isEmpty
    } else {
      return false
    }
  }

  //@ verify
  //@ pure
  public func add(_ element: Element, tag: Timestamp) -> ORSet<Element> {
    var updated = entries
    let existing = entries[element] ?? []
    var nextTags = existing
    nextTags.insert(tag)
    updated[element] = nextTags
    return ORSet(entries: updated, tombstones: tombstones)
  }

  //@ verify
  //@ pure
  public func remove(_ element: Element) -> ORSet<Element> {
    guard let observed = entries[element] else {
      return self
    }
    return ORSet(entries: entries, tombstones: tombstones.union(observed))
  }

  //@ verify
  //@ pure
  public func merge(with other: ORSet<Element>) -> ORSet<Element> {
    ORSet(
      entries: entries.merging(other.entries) { a, b in a.union(b) },
      tombstones: tombstones.union(other.tombstones)
    )
  }
}

extension ORSet: Codable where Element: Codable {}
extension ORSet: Hashable {}
extension ORSet: Sendable where Element: Sendable {}
