import Foundation
import Observation
import SayingsCore

@MainActor
@Observable
public final class SayingsStore {
  public private(set) var state: AppState
  public var lastToast: String?
  public var deliveredSpotlight: Saying?
  public var notificationsAuthorized = false

  private let storageURL: URL?
  private let notificationScheduler: any NotificationSyncing
  private var toastClearTask: Task<Void, Never>?

  public init(
    storageURL: URL? = SayingsStore.defaultStorageURL(),
    notificationScheduler: any NotificationSyncing = LocalNotificationScheduler(),
    now: Date = Date()
  ) {
    self.storageURL = storageURL
    self.notificationScheduler = notificationScheduler
    let nowMinute = Self.epochMinute(for: now)
    if let storageURL,
      let data = try? Data(contentsOf: storageURL),
      let decoded = try? JSONDecoder().decode(AppState.self, from: data),
      decoded.isValid {
      self.state = decoded
    } else {
      var initial = AppState.initial(anchorMinute: nowMinute, seed: max(1, nowMinute % 1_000_003))
      let starters: [(String, String, Set<String>)] = [
        ("“We suffer more often in imagination than in reality.”", "Seneca", ["stoic", "calm"]),
        ("How we spend our days is, of course, how we spend our lives.", "Annie Dillard", ["focus", "craft"]),
        ("一期一会 — Treasure every encounter, for it will never recur.", "Sen no Rikyū", ["mindfulness", "✨"]),
        ("What stands in the way becomes the way.", "Marcus Aurelius", ["stoic", "focus"]),
        ("Simplicity is prerequisite for reliability.", "Edsger Dijkstra", ["craft", "engineering"]),
      ]
      for (text, author, tags) in starters {
        initial = initial.reduce(action: .addSaying(text: text, author: author, tags: tags)).0
      }
      self.state = initial.planUpcomingBatch(nowMinute: nowMinute, count: 8)
    }
  }

  public var orderedSayings: [Saying] {
    state.order.compactMap { state.sayings[$0] }
  }

  public var allTags: [String] {
    var tags = Set<String>()
    for saying in orderedSayings {
      tags.formUnion(saying.tags)
    }
    return tags.sorted()
  }

  public var eligibleCount: Int {
    eligibleSayingIds(
      order: state.order,
      sayings: state.sayings,
      activeTags: state.policy.activeTags
    ).count
  }

  public var nextReminder: ScheduledReminder? {
    state.upcoming.first
  }

  public var nextSaying: Saying? {
    guard let nextReminder else { return nil }
    return state.sayings[nextReminder.sayingId]
  }

  public var averageUpcomingGapMinutes: Double? {
    guard state.upcoming.count >= 2 else { return nil }
    var total = 0
    for i in 1..<state.upcoming.count {
      total += state.upcoming[i].fireAtMinute - state.upcoming[i - 1].fireAtMinute
    }
    return Double(total) / Double(state.upcoming.count - 1)
  }

  public func filteredSayings(searchText: String, selectedTag: String?, showArchived: Bool) -> [Saying] {
    let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    return orderedSayings.filter { saying in
      if !showArchived && saying.archived { return false }
      if let selectedTag, !saying.tags.contains(selectedTag) { return false }
      if query.isEmpty { return true }
      return saying.text.lowercased().contains(query)
        || saying.author.lowercased().contains(query)
        || saying.tags.contains(where: { $0.lowercased().contains(query) })
    }
  }

  public func enableNotifications() {
    Task {
      let granted = await notificationScheduler.requestAuthorizationIfAvailable()
      notificationsAuthorized = granted
      if granted {
        await notificationScheduler.sync(reminders: state.upcoming, sayings: state.sayings)
        showToast("Local notifications enabled")
      } else {
        showToast("Notifications require .app bundle & permission")
      }
    }
  }

  public func send(_ action: AppAction) {
    switch action {
    case .planBatch(let nowMinute, let count):
      guard count >= 0 else { return }
      state = state.planUpcomingBatch(nowMinute: nowMinute, count: count)
      syncNotifications()
      persist()
    default:
      let (next, effects) = state.reduce(action: action)
      state = next
      for effect in effects {
        switch effect {
        case .toast(let message):
          showToast(message)
        case .syncNotifications:
          syncNotifications()
        }
      }
      persist()
    }
  }

  public func addSaying(text: String, author: String, tags: Set<String>) {
    let cleanedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
    let cleanedAuthor = author.trimmingCharacters(in: .whitespacesAndNewlines)
    let cleanedTags = Set(
      tags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        .filter { !$0.isEmpty }
    )
    send(.addSaying(text: cleanedText, author: cleanedAuthor, tags: cleanedTags))
    if state.upcoming.isEmpty {
      planMore(count: 6)
    }
  }

  public func editSaying(id: Int, text: String, author: String, tags: Set<String>) {
    let cleanedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
    let cleanedAuthor = author.trimmingCharacters(in: .whitespacesAndNewlines)
    let cleanedTags = Set(
      tags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        .filter { !$0.isEmpty }
    )
    send(.editSaying(id: id, text: cleanedText, author: cleanedAuthor, tags: cleanedTags))
  }

  public func updatePolicy(_ policy: SchedulePolicy) {
    send(.updatePolicy(policy))
  }

  public func togglePolicyTag(_ tag: String) {
    var policy = state.policy
    if policy.activeTags.contains(tag) {
      policy.activeTags.remove(tag)
    } else {
      policy.activeTags.insert(tag)
    }
    send(.updatePolicy(policy))
  }

  public func clearPolicyTags() {
    var policy = state.policy
    policy.activeTags = []
    send(.updatePolicy(policy))
  }

  public func planMore(count: Int = 6, now: Date = Date()) {
    send(.planBatch(nowMinute: Self.epochMinute(for: now), count: count))
    showToast("Planned +\(count) reminders")
  }

  public func deliverNext(now: Date = Date(), showSpotlight: Bool = true) {
    guard let first = state.upcoming.first else { return }
    let saying = state.sayings[first.sayingId]
    send(.markDelivered(reminderId: first.id, nowMinute: Self.epochMinute(for: now)))
    if showSpotlight, let saying {
      deliveredSpotlight = saying
    }
    if state.upcoming.count < 3 && eligibleCount > 0 {
      state = state.planUpcomingBatch(nowMinute: Self.epochMinute(for: now), count: 5)
      syncNotifications()
      persist()
    }
  }

  public func snooze(_ reminder: ScheduledReminder, minutes: Int) {
    send(.snooze(reminderId: reminder.id, delayMinutes: minutes))
    showToast("Snoozed +\(minutes) min (quiet-safe)")
  }

  private func showToast(_ message: String) {
    lastToast = message
    toastClearTask?.cancel()
    toastClearTask = Task {
      try? await Task.sleep(for: .seconds(2.4))
      if !Task.isCancelled {
        lastToast = nil
      }
    }
  }

  private func syncNotifications() {
    let reminders = state.upcoming
    let sayings = state.sayings
    Task {
      await notificationScheduler.sync(reminders: reminders, sayings: sayings)
    }
  }

  private func persist() {
    guard let storageURL else { return }
    let directory = storageURL.deletingLastPathComponent()
    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    if let data = try? JSONEncoder().encode(state) {
      try? data.write(to: storageURL, options: .atomic)
    }
  }

  public static func defaultStorageURL() -> URL? {
    FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
      .first?
      .appendingPathComponent("Sayings", isDirectory: true)
      .appendingPathComponent("state.json")
  }

  public static func epochMinute(for date: Date) -> Int {
    max(0, Int(date.timeIntervalSince1970 / 60.0))
  }

  public static func date(forEpochMinute minute: Int) -> Date {
    Date(timeIntervalSince1970: TimeInterval(minute) * 60.0)
  }

  public static func formatInterval(_ minutes: Int) -> String {
    if minutes < 60 { return "\(minutes)m" }
    if minutes % 1440 == 0 {
      let days = minutes / 1440
      return days == 1 ? "1 day" : "\(days) days"
    }
    let hours = minutes / 60
    let rem = minutes % 60
    return rem == 0 ? "\(hours)h" : "\(hours)h \(rem)m"
  }

  public static func formatClock(_ minuteOfDay: Int) -> String {
    let clamped = ((minuteOfDay % 1440) + 1440) % 1440
    let h = clamped / 60
    let m = clamped % 60
    return String(format: "%02d:%02d", h, m)
  }

  public static func relativeTimeString(toEpochMinute target: Int, from now: Date = Date()) -> String {
    let diff = target - epochMinute(for: now)
    if diff <= 0 { return "Due now" }
    if diff < 60 { return "in \(diff)m" }
    if diff < 1440 {
      let h = diff / 60
      let m = diff % 60
      return m == 0 ? "in \(h)h" : "in \(h)h \(m)m"
    }
    let d = diff / 1440
    let h = (diff % 1440) / 60
    return h == 0 ? "in \(d)d" : "in \(d)d \(h)h"
  }
}
