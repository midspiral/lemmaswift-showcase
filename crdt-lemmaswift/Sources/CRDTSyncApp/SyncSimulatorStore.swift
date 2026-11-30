import CRDTCore
import Foundation
import SwiftUI

enum Replica: Int, CaseIterable, Identifiable, Sendable {
  case iphone = 0
  case mac = 1
  case ipad = 2

  var id: Int { rawValue }

  var name: String {
    switch self {
    case .iphone: return "iPhone"
    case .mac: return "Mac"
    case .ipad: return "iPad"
    }
  }

  var icon: String {
    switch self {
    case .iphone: return "iphone"
    case .mac: return "laptopcomputer"
    case .ipad: return "ipad"
    }
  }

  var accent: Color {
    switch self {
    case .iphone: return Color(red: 0.28, green: 0.56, blue: 0.98)
    case .mac: return Color(red: 0.18, green: 0.78, blue: 0.64)
    case .ipad: return Color(red: 0.95, green: 0.62, blue: 0.22)
    }
  }
}

enum NetworkLink: String, CaseIterable, Identifiable {
  case iphoneMac = "iPhone ↔ Mac"
  case macIpad = "Mac ↔ iPad"
  case iphoneIpad = "iPhone ↔ iPad"

  var id: String { rawValue }

  var endpoints: (Replica, Replica) {
    switch self {
    case .iphoneMac: return (.iphone, .mac)
    case .macIpad: return (.mac, .ipad)
    case .iphoneIpad: return (.iphone, .ipad)
    }
  }
}

struct SyncEvent: Identifiable {
  let id = UUID()
  let timestamp: Date
  let badge: String
  let message: String
  let tint: Color
}

@MainActor
@Observable
final class SyncSimulatorStore {
  var libraries: [Replica: SyncedLibrary] = [:]
  var onlineLinks: Set<NetworkLink> = Set(NetworkLink.allCases)
  var events: [SyncEvent] = []
  var lastSixOrderCheck: String? = nil
  var nextNoteId: Int = 2

  init() {
    loadOfflineConflictScenario()
  }

  func library(for replica: Replica) -> SyncedLibrary {
    libraries[replica] ?? SyncedLibrary.empty(replicaId: replica.rawValue)
  }

  var isConverged: Bool {
    let a = library(for: .iphone)
    let b = library(for: .mac)
    let c = library(for: .ipad)
    return a == b && b == c
  }

  var convergedPairsCount: Int {
    let a = library(for: .iphone)
    let b = library(for: .mac)
    let c = library(for: .ipad)
    var count = 0
    if a == b { count += 1 }
    if b == c { count += 1 }
    if a == c { count += 1 }
    return count
  }

  func isDeviceOnline(_ replica: Replica) -> Bool {
    NetworkLink.allCases.contains { link in
      let (l, r) = link.endpoints
      return (l == replica || r == replica) && onlineLinks.contains(link)
    }
  }

  func toggleDeviceOnline(_ replica: Replica) {
    let links = NetworkLink.allCases.filter {
      let (l, r) = $0.endpoints
      return l == replica || r == replica
    }
    if isDeviceOnline(replica) {
      for link in links { onlineLinks.remove(link) }
      log(replica.name, "went offline (airplane mode)", tint: .orange)
    } else {
      for link in links { onlineLinks.insert(link) }
      log(replica.name, "reconnected to mesh", tint: .green)
    }
  }

  func toggleLink(_ link: NetworkLink) {
    if onlineLinks.contains(link) {
      onlineLinks.remove(link)
      log("Mesh", "partitioned \(link.rawValue)", tint: .orange)
    } else {
      onlineLinks.insert(link)
      log("Mesh", "restored \(link.rawValue)", tint: .green)
    }
  }

  // MARK: - Local Replica Mutations (all verified CRDTCore pure functions)

  func createNote(on replica: Replica, text: String, author: String) {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    let id = nextNoteId
    nextNoteId += 1
    let current = library(for: replica)
    libraries[replica] = current.createNote(
      id: id,
      text: trimmed,
      author: author.isEmpty ? replica.name : author,
      replicaId: replica.rawValue
    )
    lastSixOrderCheck = nil
    log(replica.name, "created note #\(id) at t=\(library(for: replica).clock.logical)", tint: replica.accent)
  }

  func editText(on replica: Replica, noteId: Int, newText: String) {
    let trimmed = newText.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    let current = library(for: replica)
    libraries[replica] = current.editText(id: noteId, text: trimmed, replicaId: replica.rawValue)
    lastSixOrderCheck = nil
    log(replica.name, "edited note #\(noteId) (LWW t=\(library(for: replica).clock.logical), r=\(replica.rawValue))", tint: replica.accent)
  }

  func addTag(on replica: Replica, noteId: Int, tag: String) {
    let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    let current = library(for: replica)
    libraries[replica] = current.addTag(id: noteId, tag: trimmed, replicaId: replica.rawValue)
    lastSixOrderCheck = nil
    log(replica.name, "added tag “\(trimmed)” to #\(noteId) (ORSet tag t=\(library(for: replica).clock.logical))", tint: replica.accent)
  }

  func removeTag(on replica: Replica, noteId: Int, tag: String) {
    let current = library(for: replica)
    libraries[replica] = current.removeTag(id: noteId, tag: tag)
    lastSixOrderCheck = nil
    log(replica.name, "tombstoned observed tags for “\(tag)” on #\(noteId)", tint: replica.accent)
  }

  func recordView(on replica: Replica, noteId: Int) {
    let current = library(for: replica)
    libraries[replica] = current.recordView(id: noteId, replicaId: replica.rawValue)
    lastSixOrderCheck = nil
    log(replica.name, "recorded +1 view on #\(noteId) (GCounter[\(replica.rawValue)])", tint: replica.accent)
  }

  // MARK: - Sync & Convergence Actions

  func syncLink(_ link: NetworkLink) {
    guard onlineLinks.contains(link) else {
      log("Blocked", "\(link.rawValue) is partitioned — restore link to sync", tint: .red)
      return
    }
    let (a, b) = link.endpoints
    let la = library(for: a)
    let lb = library(for: b)
    let mergedAB = la.merge(with: lb)
    let mergedBA = lb.merge(with: la)
    libraries[a] = mergedAB
    libraries[b] = mergedBA
    let sym = mergedAB == mergedBA ? "exact match" : "mismatch"
    log("Sync", "\(a.name) ⇄ \(b.name) merged (\(sym))", tint: .teal)
  }

  func pushOneWay(from source: Replica, to target: Replica) {
    let src = library(for: source)
    let dst = library(for: target)
    libraries[target] = dst.merge(with: src)
    log("Push", "\(source.name) → \(target.name) merged", tint: .cyan)
  }

  func syncAllRandomOrder() {
    onlineLinks = Set(NetworkLink.allCases)
    let perms: [(String, [Replica])] = [
      ("(iPhone ⊔ Mac) ⊔ iPad", [.iphone, .mac, .ipad]),
      ("(iPhone ⊔ iPad) ⊔ Mac", [.iphone, .ipad, .mac]),
      ("(Mac ⊔ iPhone) ⊔ iPad", [.mac, .iphone, .ipad]),
      ("(Mac ⊔ iPad) ⊔ iPhone", [.mac, .ipad, .iphone]),
      ("(iPad ⊔ iPhone) ⊔ Mac", [.ipad, .iphone, .mac]),
      ("(iPad ⊔ Mac) ⊔ iPhone", [.ipad, .mac, .iphone]),
    ]
    let chosen = perms.randomElement()!
    let r0 = library(for: chosen.1[0])
    let r1 = library(for: chosen.1[1])
    let r2 = library(for: chosen.1[2])
    let converged = r0.merge(with: r1).merge(with: r2)
    for replica in Replica.allCases {
      libraries[replica] = converged
    }
    verifyAllSixPermutations(logResult: false)
    log("Converged", "Synced via \(chosen.0) — all 3 devices identical ✓", tint: .green)
  }

  @discardableResult
  func verifyAllSixPermutations(logResult: Bool = true) -> Bool {
    let a = library(for: .iphone)
    let b = library(for: .mac)
    let c = library(for: .ipad)
    let p1 = a.merge(with: b).merge(with: c)
    let p2 = a.merge(with: c).merge(with: b)
    let p3 = b.merge(with: a).merge(with: c)
    let p4 = b.merge(with: c).merge(with: a)
    let p5 = c.merge(with: a).merge(with: b)
    let p6 = c.merge(with: b).merge(with: a)
    let assoc = a.merge(with: b.merge(with: c))
    let idem = p1.merge(with: p1)
    let ok = (p1 == p2 && p1 == p3 && p1 == p4 && p1 == p5 && p1 == p6 && p1 == assoc && p1 == idem)
    lastSixOrderCheck = ok
      ? "6/6 Permutations + Assoc + Idem Identical ✓"
      : "Divergent tie-break detected"
    if logResult {
      log("SEC Check", lastSixOrderCheck!, tint: ok ? .green : .red)
    }
    return ok
  }

  // MARK: - Built-in Scenarios

  func loadOfflineConflictScenario() {
    var base = SyncedLibrary.empty(replicaId: Replica.iphone.rawValue)
    base = base.createNote(
      id: 1,
      text: "The obstacle is the way — café draft",
      author: "Marcus Aurelius",
      replicaId: Replica.iphone.rawValue
    )
    base = base.addTag(id: 1, tag: "stoic", replicaId: Replica.iphone.rawValue)
    base = base.addTag(id: 1, tag: "draft", replicaId: Replica.iphone.rawValue)

    // Partition all 3 devices offline
    var iphone = base
    var mac = base
    var ipad = base

    // iPhone edits + adds tag + views ×2
    iphone = iphone.editText(id: 1, text: "The obstacle is the way (iPhone offline edit)", replicaId: 0)
    iphone = iphone.addTag(id: 1, tag: "crdt", replicaId: 0)
    iphone = iphone.recordView(id: 1, replicaId: 0)
    iphone = iphone.recordView(id: 1, replicaId: 0)

    // Mac removes "draft", edits twice (wins LWW), views ×3
    mac = mac.removeTag(id: 1, tag: "draft")
    mac = mac.editText(id: 1, text: "The obstacle is the way — first polish", replicaId: 1)
    mac = mac.editText(id: 1, text: "The obstacle is the way — Mac final polish ✨", replicaId: 1)
    mac = mac.recordView(id: 1, replicaId: 1)
    mac = mac.recordView(id: 1, replicaId: 1)
    mac = mac.recordView(id: 1, replicaId: 1)

    // iPad concurrently re-adds "draft" (Add-Wins!), adds Unicode tag, views ×1
    ipad = ipad.addTag(id: 1, tag: "draft", replicaId: 2)
    ipad = ipad.addTag(id: 1, tag: "café", replicaId: 2)
    ipad = ipad.recordView(id: 1, replicaId: 2)

    libraries = [.iphone: iphone, .mac: mac, .ipad: ipad]
    onlineLinks = []
    nextNoteId = 2
    events = []
    lastSixOrderCheck = nil
    log("Scenario", "Offline 3-device conflict staged (Mac removes “draft”, iPad concurrently adds “draft”)", tint: .purple)
  }

  func loadAddWinsScenario() {
    var base = SyncedLibrary.empty(replicaId: 0)
    base = base.createNote(
      id: 1,
      text: "Release checklist — offline sync engine",
      author: "Team",
      replicaId: 0
    )
    base = base.addTag(id: 1, tag: "urgent", replicaId: 0)

    let iphone = base.removeTag(id: 1, tag: "urgent")
    let mac = base.recordView(id: 1, replicaId: 1)
    let ipad = base.addTag(id: 1, tag: "urgent", replicaId: 2)

    libraries = [.iphone: iphone, .mac: mac, .ipad: ipad]
    onlineLinks = [.iphoneMac, .macIpad]
    nextNoteId = 2
    events = []
    lastSixOrderCheck = nil
    log("Scenario", "Add-Wins race: iPhone removes “urgent” while iPad concurrently adds “urgent”", tint: .purple)
  }

  func resetClean() {
    var base = SyncedLibrary.empty(replicaId: 0)
    base = base.createNote(id: 1, text: "Hello from verified CRDTCore", author: "LemmaSwift", replicaId: 0)
    libraries = [.iphone: base, .mac: base, .ipad: base]
    onlineLinks = Set(NetworkLink.allCases)
    nextNoteId = 2
    events = []
    lastSixOrderCheck = nil
    log("Reset", "All 3 devices initialized to identical state", tint: .secondary)
  }

  private func log(_ badge: String, _ message: String, tint: Color) {
    events.insert(SyncEvent(timestamp: Date(), badge: badge, message: message, tint: tint), at: 0)
    if events.count > 40 { events.removeLast() }
  }
}

extension GCounter {
  var totalViews: Int {
    counts.values.reduce(0, +)
  }
}

extension ORSet where Element == String {
  var activeElements: [String] {
    entries.keys.filter { contains($0) }.sorted()
  }
}
