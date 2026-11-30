import Foundation
import SayingsCore

@main
struct SayingsCoreTests {
  static func main() throws {
    // 1. Quiet window behavior (overnight 22:00..08:00 and daytime 12:00..13:00).
    let overnight = QuietWindow(startMinute: 22 * 60, endMinute: 8 * 60)
    precondition(overnight.isValid && overnight.isEnabled)
    precondition(overnight.contains(minuteOfDay: 23 * 60))
    precondition(overnight.contains(minuteOfDay: 2 * 60))
    precondition(!overnight.contains(minuteOfDay: 8 * 60))
    precondition(!overnight.contains(minuteOfDay: 14 * 60))
    precondition(overnight.quietLengthMinutes == 600)

    let pushed = projectOutOfQuietHours(23 * 60 + 15, quiet: overnight)
    precondition(minuteOfDay(pushed) == 8 * 60)
    precondition(!overnight.contains(minuteOfDay: minuteOfDay(pushed)))

    // 2. End-to-end app state: add sayings, schedule 200 reminders, verify statistical + hard invariants.
    let anchor = 10_000 * 1440 + 9 * 60 // 09:00 on an arbitrary day
    var state = AppState.initial(anchorMinute: anchor, seed: 42)
    precondition(state.isValid)

    let sayingsData: [(String, String, Set<String>)] = [
      ("“We suffer more often in imagination than in reality.”", "Seneca", ["stoic"]),
      ("Simplicity is prerequisite for reliability.", "Edsger Dijkstra", ["craft"]),
      ("一期一会 — Treasure every encounter.", "Sen no Rikyū", ["focus", "café"]),
      ("What stands in the way becomes the way.", "Marcus Aurelius", ["stoic", "focus"]),
      ("L’homme est né libre ✨", "José / Rousseau", ["craft", "✨"]),
    ]
    for (text, author, tags) in sayingsData {
      let (next, _) = state.reduce(action: .addSaying(text: text, author: author, tags: tags))
      state = next
    }
    precondition(state.isValid && state.order.count == 5)
    // Verify Unicode canonical equivalence on tags ("café" vs "cafe\u{0301}") matches opaque profile semantics.
    let decomposedTagSet: Set<String> = ["cafe\u{0301}"]
    precondition(state.sayings[3]?.matchesTags(decomposedTagSet) == true)

    // Configure 4-hour interval (240 min), 40% jitter, 45-min min gap, overnight quiet hours.
    let policy = SchedulePolicy(
      intervalMinutes: 240,
      jitterPercent: 40,
      minGapMinutes: 45,
      quietWindow: overnight,
      activeTags: []
    )
    state = state.reduce(action: .updatePolicy(policy)).0
    precondition(state.isValid)

    // Plan 200 upcoming reminders.
    state = state.planUpcomingBatch(nowMinute: anchor, count: 200)
    precondition(state.isValid && state.upcoming.count == 200)

    // Check every hard guarantee on all 200 scheduled reminders:
    // - Never in quiet hours
    // - Strictly separated by >= minGapMinutes
    // - Never repeats the same saying back-to-back
    // - Truly randomized (distinct offsets across windows, not constant spacing)
    // - Balanced fairness across all 5 sayings (each appears ~40 times in 200 draws!)
    var countsBySaying: [Int: Int] = [:]
    var gaps: [Int] = []
    for i in 0..<state.upcoming.count {
      let rem = state.upcoming[i]
      precondition(!overnight.contains(minuteOfDay: minuteOfDay(rem.fireAtMinute)))
      precondition(rem.fireAtMinute >= anchor + rem.windowIndex * policy.intervalMinutes)
      countsBySaying[rem.sayingId, default: 0] += 1
      if i > 0 {
        let prev = state.upcoming[i - 1]
        let gap = rem.fireAtMinute - prev.fireAtMinute
        precondition(gap >= policy.minGapMinutes, "Min gap violated: \(gap)")
        precondition(rem.sayingId != prev.sayingId, "Back-to-back repeat at \(i)")
        gaps.append(gap)
      }
    }
    for id in state.order {
      precondition(countsBySaying[id] == 40, "Shuffle-bag fairness broken for \(id): \(countsBySaying[id] ?? 0)")
    }
    let uniqueGaps = Set(gaps)
    precondition(uniqueGaps.count > 10, "Schedule was not genuinely randomized: \(uniqueGaps.count) distinct gaps")
    let meanGap = Double(gaps.reduce(0, +)) / Double(gaps.count)
    // Over 200 windows with 240-min interval, stratified mean spacing stays tightly anchored near 240 min!
    precondition(abs(meanGap - 240.0) < 10.0, "Mean gap drifted from 240 min: \(meanGap)")

    // 3. Test snooze, delivery, tag filtering, archive, delete, and Codable round-trip.
    let firstId = state.upcoming[0].id
    let firstFire = state.upcoming[0].fireAtMinute
    state = state.reduce(action: .snooze(reminderId: firstId, delayMinutes: 60)).0
    precondition(state.isValid && state.upcoming[0].fireAtMinute >= firstFire + 60)

    let deliveredSayingId = state.upcoming[0].sayingId
    state = state.reduce(action: .markDelivered(reminderId: firstId, nowMinute: state.upcoming[0].fireAtMinute)).0
    precondition(state.isValid && state.sayings[deliveredSayingId]?.shownCount == 1)
    precondition(state.upcoming.count == 199)

    let deletedId = state.order[0]
    state = state.reduce(action: .deleteSaying(id: deletedId)).0
    precondition(state.isValid && state.sayings[deletedId] == nil && !state.order.contains(deletedId))
    precondition(!state.deck.contains(deletedId))
    precondition(state.upcoming.allSatisfy { $0.sayingId != deletedId })

    let encoded = try JSONEncoder().encode(state)
    let decoded = try JSONDecoder().decode(AppState.self, from: encoded)
    precondition(decoded == state && decoded.isValid)

    print(String(format: "SayingsCoreTests passed! 200 reminders verified: mean interval = %.1f min (target 240.0), %d distinct randomized gaps, exact 40/40/40/40/40 fairness, 0 quiet-hour or min-gap violations, Codable round-trip OK.", meanGap, uniqueGaps.count))
  }
}
