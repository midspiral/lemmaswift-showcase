import Foundation
import CRDTCore

@main
struct CRDTCoreTests {
  static func main() throws {
    // 1. Offline 3-device partition scenario: iPhone (1), Mac (2), iPad (3).
    var base = SyncedLibrary.empty(replicaId: 1)
    base = base.createNote(
      id: 100,
      text: "“We suffer more often in imagination than in reality.”",
      author: "Seneca",
      replicaId: 1
    )
    base = base.addTag(id: 100, tag: "stoic", replicaId: 1)
    base = base.addTag(id: 100, tag: "draft", replicaId: 1)

    // Fork into 3 offline devices.
    var iphone = base
    var mac = base
    var ipad = base

    // iPhone edits text, adds a Unicode tag, records 2 views, and creates a second note.
    iphone = iphone.editText(
      id: 100,
      text: "“We suffer more often in imagination than in reality.” — Letters from a Stoic",
      replicaId: 1
    )
    iphone = iphone.addTag(id: 100, tag: "✨", replicaId: 1)
    iphone = iphone.recordView(id: 100, replicaId: 1)
    iphone = iphone.recordView(id: 100, replicaId: 1)
    iphone = iphone.createNote(id: 200, text: "一期一会", author: "Sen no Rikyū", replicaId: 1)

    // Mac concurrently removes "draft", re-adds "stoic" (concurrent add-wins!), records 1 view.
    mac = mac.removeTag(id: 100, tag: "draft")
    mac = mac.removeTag(id: 100, tag: "stoic")
    mac = mac.addTag(id: 100, tag: "calm", replicaId: 2)
    mac = mac.recordView(id: 100, replicaId: 2)

    // iPad concurrently adds "stoic" with a fresh tag (must WIN over Mac's remove!) and records 3 views.
    ipad = ipad.addTag(id: 100, tag: "stoic", replicaId: 3)
    ipad = ipad.recordView(id: 100, replicaId: 3)
    ipad = ipad.recordView(id: 100, replicaId: 3)
    ipad = ipad.recordView(id: 100, replicaId: 3)

    // 2. Test ALL 6 merge orderings + duplicate merges for exact Strong Eventual Consistency!
    let m1 = iphone.merge(with: mac).merge(with: ipad)
    let m2 = iphone.merge(with: ipad).merge(with: mac)
    let m3 = mac.merge(with: iphone).merge(with: ipad)
    let m4 = mac.merge(with: ipad).merge(with: iphone)
    let m5 = ipad.merge(with: iphone).merge(with: mac)
    let m6 = ipad.merge(with: mac).merge(with: iphone)
    let mAssoc = iphone.merge(with: mac.merge(with: ipad))
    let mDup = m1.merge(with: mac).merge(with: ipad).merge(with: m1)

    precondition(m1 == m2 && m2 == m3 && m3 == m4 && m4 == m5 && m5 == m6, "Merge order changed state!")
    precondition(m1 == mAssoc, "Merge associativity violated!")
    precondition(m1 == mDup, "Merge idempotence violated!")

    // 3. Check converged note semantics.
    let note100 = m1.notes[100]!
    precondition(note100.isLive)
    precondition(note100.tags.contains("stoic"), "Add-wins failed for concurrent add + remove of 'stoic'")
    precondition(!note100.tags.contains("draft"), "Remove failed for 'draft'")
    precondition(note100.tags.contains("calm") && note100.tags.contains("✨"))
    let totalViews = note100.views.count(for: 1) + note100.views.count(for: 2) + note100.views.count(for: 3)
    precondition(totalViews == 6, "Expected 6 cross-device views (2+1+3), got \(totalViews)")
    precondition(m1.notes[200]?.text.value == "一期一会")

    // 4. Codable JSON sync wire-format round-trip.
    let wire = try JSONEncoder().encode(m1)
    let decoded = try JSONDecoder().decode(SyncedLibrary.self, from: wire)
    precondition(decoded == m1)

    // 5. PNCounter semilattice checks.
    let p1 = PNCounter.zero.increment(replicaId: 1, by: 5).decrement(replicaId: 2, by: 2)
    let p2 = PNCounter.zero.increment(replicaId: 2, by: 4).decrement(replicaId: 1, by: 1)
    precondition(p1.merge(with: p2) == p2.merge(with: p1))
    precondition(p1.merge(with: p1) == p1)

    print("CRDTCoreTests passed! All 6 merge orders + associative + idempotent merges converged identically; Add-Wins ORSet, 6 cross-device GCounter views, Unicode opaque text, and Codable round-trip OK.")
  }
}
