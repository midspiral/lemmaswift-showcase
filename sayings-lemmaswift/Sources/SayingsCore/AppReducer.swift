// Pure Elm/TCA-style application state and reducer for Sayings.

public enum AppAction: Equatable, Sendable {
  case addSaying(text: String, author: String, tags: Set<String>)
  case editSaying(id: Int, text: String, author: String, tags: Set<String>)
  case toggleArchive(id: Int)
  case deleteSaying(id: Int)
  case updatePolicy(SchedulePolicy)
  case scheduleNext(nowMinute: Int)
  case planBatch(nowMinute: Int, count: Int)
  case markDelivered(reminderId: Int, nowMinute: Int)
  case snooze(reminderId: Int, delayMinutes: Int)
}

public enum AppEffect: Equatable, Sendable {
  case syncNotifications([ScheduledReminder])
  case toast(String)
}

public struct AppState: Codable, Equatable, Hashable, Sendable {
  public var sayings: Dictionary<Int, Saying>
  public var order: [Int]
  public var nextSayingId: Int
  public var nextReminderId: Int
  public var policy: SchedulePolicy
  public var deck: [Int]
  public var upcoming: [ScheduledReminder]
  public var lastShownId: Int?
  public var lastScheduledAt: Int?
  public var anchorMinute: Int
  public var windowIndex: Int
  public var rngSeed: Int

  public init(
    sayings: Dictionary<Int, Saying>,
    order: [Int],
    nextSayingId: Int,
    nextReminderId: Int,
    policy: SchedulePolicy,
    deck: [Int],
    upcoming: [ScheduledReminder],
    lastShownId: Int?,
    lastScheduledAt: Int?,
    anchorMinute: Int,
    windowIndex: Int,
    rngSeed: Int
  ) {
    self.sayings = sayings
    self.order = order
    self.nextSayingId = nextSayingId
    self.nextReminderId = nextReminderId
    self.policy = policy
    self.deck = deck
    self.upcoming = upcoming
    self.lastShownId = lastShownId
    self.lastScheduledAt = lastScheduledAt
    self.anchorMinute = anchorMinute
    self.windowIndex = windowIndex
    self.rngSeed = rngSeed
  }

  //@ verify
  //@ pure
  public var isValid: Bool {
    nextSayingId >= 1
      && nextReminderId >= 1
      && anchorMinute >= 0
      && windowIndex >= 0
      && policy.isValid
      && allIdsDistinct(order)
      && order.allSatisfy { id in
        if let saying = sayings[id] {
          return saying.isValid && saying.id == id && id < nextSayingId
        } else {
          return false
        }
      }
      && allIdsDistinct(deck)
      && deck.allSatisfy { id in order.contains(id) && sayings.keys.contains(id) }
      && upcoming.allSatisfy { rem in
        rem.id > 0 && rem.id < nextReminderId
          && order.contains(rem.sayingId)
          && sayings.keys.contains(rem.sayingId)
          && rem.fireAtMinute >= 0
          && !policy.quietWindow.contains(minuteOfDay: minuteOfDay(rem.fireAtMinute))
      }
  }

  //@ verify
  //@ pure
  //@ requires quiet.isValid
  //@ requires upcoming.allSatisfy { $0.fireAtMinute >= 0 }
  public static func reprojectUpcoming(
    _ upcoming: [ScheduledReminder],
    quiet: QuietWindow
  ) -> [ScheduledReminder] {
    upcoming.map { rem in
      ScheduledReminder(
        id: rem.id,
        sayingId: rem.sayingId,
        fireAtMinute: projectOutOfQuietHours(rem.fireAtMinute, quiet: quiet),
        windowIndex: rem.windowIndex
      )
    }
  }

  //@ verify
  //@ pure
  public static func snoozeUpcoming(
    _ upcoming: [ScheduledReminder],
    reminderId: Int,
    newFireMinute: Int
  ) -> [ScheduledReminder] {
    upcoming.map { rem in
      rem.id == reminderId
        ? ScheduledReminder(id: rem.id, sayingId: rem.sayingId, fireAtMinute: newFireMinute, windowIndex: rem.windowIndex)
        : rem
    }
  }

  //@ contract Creates a valid initial AppState anchored at non-negative anchorMinute with empty sayings, order, deck, and upcoming lists.
  //@ verify
  //@ pure
  //@ requires anchorMinute >= 0
  //@ ensures \result.isValid
  //@ ensures \result.anchorMinute == anchorMinute
  //@ ensures \result.sayings.isEmpty && \result.order.isEmpty && \result.deck.isEmpty && \result.upcoming.isEmpty
  public static func initial(anchorMinute: Int, seed: Int) -> AppState {
    AppState(
      sayings: [:],
      order: [],
      nextSayingId: 1,
      nextReminderId: 1,
      policy: SchedulePolicy.defaultPolicy,
      deck: [],
      upcoming: [],
      lastShownId: nil,
      lastScheduledAt: nil,
      anchorMinute: anchorMinute,
      windowIndex: 0,
      rngSeed: nextPrngSeed(seed)
    )
  }

  //@ contract Schedules one upcoming reminder from a valid AppState, returning a valid state: either nil (leaving state unchanged when no saying is drawn) or a newly scheduled reminder appended to upcoming.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result.0.isValid
  //@ ensures switch \result.1 { case .some(let rem): \result.0.upcoming.count == upcoming.count + 1 && Array(\result.0.upcoming[0 ..< upcoming.count]) == upcoming && \result.0.upcoming[upcoming.count] == rem; case .none: \result.0 == self }
  public func scheduleOne(nowMinute: Int) -> (AppState, ScheduledReminder?) {
    let draw = drawNextSaying(
      deck: deck,
      order: order,
      sayings: sayings,
      activeTags: policy.activeTags,
      lastShownId: lastShownId,
      seed: rngSeed
    )
    guard let chosenId = draw.0 else {
      return (self, nil)
    }
    let effectiveLast: Int?
    if let prev = lastScheduledAt {
      effectiveLast = prev > nowMinute ? prev : nowMinute
    } else if nowMinute > 0 {
      effectiveLast = nowMinute
    } else {
      effectiveLast = nil
    }
    let timing = computeWindowFireMinute(
      anchorMinute: anchorMinute,
      windowIndex: windowIndex,
      policy: policy,
      lastScheduledAt: effectiveLast,
      seed: draw.2
    )
    let reminder = ScheduledReminder(
      id: nextReminderId,
      sayingId: chosenId,
      fireAtMinute: timing.0,
      windowIndex: windowIndex
    )
    var next = self
    next.deck = draw.1
    next.upcoming = upcoming + [reminder]
    next.nextReminderId = nextReminderId + 1
    next.lastShownId = chosenId
    next.lastScheduledAt = timing.0
    next.windowIndex = windowIndex + 1
    next.rngSeed = timing.1
    return (next, reminder)
  }

  //@ contract Plans up to count (non-negative) upcoming reminders from a valid AppState, preserving validity and all existing upcoming reminders as a prefix while appending between 0 and count reminders.
  //@ verify
  //@ requires isValid
  //@ requires count >= 0
  //@ ensures \result.isValid
  //@ ensures \result.upcoming.count >= upcoming.count
  //@ ensures \result.upcoming.count <= upcoming.count + count
  //@ ensures Array(\result.upcoming[0 ..< upcoming.count]) == upcoming
  public func planUpcomingBatch(nowMinute: Int, count: Int) -> AppState {
    var current = self
    //@ ghost let baseCount = upcoming.count
    for step in 0..<count {
      //@ invariant current.isValid
      //@ invariant current.upcoming.count >= baseCount
      //@ invariant current.upcoming.count <= baseCount + step
      //@ invariant Array(current.upcoming[0 ..< baseCount]) == upcoming
      let stepped = current.scheduleOne(nowMinute: nowMinute)
      current = stepped.0
    }
    return current
  }

  //@ contract Applies an AppAction to a valid AppState and returns a valid next state together with its side effects.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result.0.isValid
  public func reduce(action: AppAction) -> (AppState, [AppEffect]) {
    switch action {
    case .addSaying(let text, let author, let tags):
      if text.isEmpty {
        return (self, [.toast("Saying text cannot be empty")])
      }
      let id = nextSayingId
      let saying = Saying(
        id: id,
        text: text,
        author: author,
        tags: tags,
        archived: false,
        shownCount: 0,
        lastShownAt: nil
      )
      var next = self
      var updatedSayings = sayings
      updatedSayings[id] = saying
      next.sayings = updatedSayings
      next.order = order + [id]
      next.nextSayingId = id + 1
      if saying.isEligible(for: policy.activeTags) {
        next.deck = deck + [id]
      }
      return (next, [.toast("Saved saying")])

    case .editSaying(let id, let text, let author, let tags):
      guard !text.isEmpty, var existing = sayings[id] else {
        return (self, [.toast("Unable to edit saying")])
      }
      existing.text = text
      existing.author = author
      existing.tags = tags
      var next = self
      var updatedSayings = sayings
      updatedSayings[id] = existing
      next.sayings = updatedSayings
      next.deck = pruneDeck(deck, sayings: updatedSayings, activeTags: policy.activeTags)
      return (next, [.toast("Updated saying")])

    case .toggleArchive(let id):
      guard var existing = sayings[id] else {
        return (self, [.toast("Saying not found")])
      }
      existing.archived = !existing.archived
      var next = self
      var updatedSayings = sayings
      updatedSayings[id] = existing
      next.sayings = updatedSayings
      next.deck = pruneDeck(deck, sayings: updatedSayings, activeTags: policy.activeTags)
      return (next, [.syncNotifications(next.upcoming)])

    case .deleteSaying(let id):
      guard sayings[id] != nil else {
        return (self, [.toast("Saying not found")])
      }
      var next = self
      var updatedSayings = sayings
      updatedSayings[id] = nil
      next.sayings = updatedSayings
      next.order = order.filter { $0 != id }
      next.deck = deck.filter { $0 != id }
      next.upcoming = upcoming.filter { $0.sayingId != id }
      if next.lastShownId == id {
        next.lastShownId = nil
      }
      return (next, [.syncNotifications(next.upcoming)])

    case .updatePolicy(let newPolicy):
      if !newPolicy.isValid {
        return (self, [.toast("Invalid schedule policy")])
      }
      var next = self
      next.policy = newPolicy
      next.deck = pruneDeck(deck, sayings: sayings, activeTags: newPolicy.activeTags)
      // Re-project existing reminders out of any newly expanded quiet window.
      next.upcoming = AppState.reprojectUpcoming(upcoming, quiet: newPolicy.quietWindow)
      return (next, [.syncNotifications(next.upcoming)])

    case .scheduleNext(let nowMinute):
      let stepped = scheduleOne(nowMinute: nowMinute)
      return (stepped.0, [.syncNotifications(stepped.0.upcoming)])

    case .planBatch:
      // Batch planning is handled by the imperative `planUpcomingBatch(nowMinute:count:)` method.
      return (self, [.syncNotifications(upcoming)])

    case .markDelivered(let reminderId, let nowMinute):
      guard let delivered = upcoming.first(where: { $0.id == reminderId }) else {
        return (self, [.toast("Reminder not found")])
      }
      var next = self
      next.upcoming = upcoming.filter { $0.id != reminderId }
      if let saying = sayings[delivered.sayingId] {
        var updatedSayings = sayings
        updatedSayings[delivered.sayingId] = saying.recordedDelivery(at: nowMinute)
        next.sayings = updatedSayings
      }
      return (next, [.syncNotifications(next.upcoming)])

    case .snooze(let reminderId, let delayMinutes):
      guard delayMinutes > 0,
        let target = upcoming.first(where: { $0.id == reminderId }) else {
        return (self, [.toast("Cannot snooze reminder")])
      }
      let newFire = projectOutOfQuietHours(target.fireAtMinute + delayMinutes, quiet: policy.quietWindow)
      var next = self
      next.upcoming = AppState.snoozeUpcoming(upcoming, reminderId: reminderId, newFireMinute: newFire)
      return (next, [.syncNotifications(next.upcoming)])
    }
  }
}
