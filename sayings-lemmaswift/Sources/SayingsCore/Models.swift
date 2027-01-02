// Domain models for Sayings — a mobile app for recording important sayings
// and scheduling randomized reminders that adhere to defined overall intervals.

public enum CadencePreset: String, Codable, Equatable, Hashable, Sendable, CaseIterable {
  case hourly
  case fewHours
  case daily
  case fewDays
  case weekly

  //@ contract Returns a strictly positive default reminder interval in minutes for this cadence preset.
  //@ verify
  //@ pure
  //@ ensures \result > 0
  public var defaultIntervalMinutes: Int {
    switch self {
    case .hourly: 60
    case .fewHours: 240
    case .daily: 1440
    case .fewDays: 4320
    case .weekly: 10080
    }
  }
}

public struct Saying: Identifiable, Codable, Equatable, Hashable, Sendable {
  public let id: Int
  public var text: String
  public var author: String
  public var tags: Set<String>
  public var archived: Bool
  public var shownCount: Int
  public var lastShownAt: Int?

  public init(
    id: Int,
    text: String,
    author: String,
    tags: Set<String>,
    archived: Bool,
    shownCount: Int,
    lastShownAt: Int?
  ) {
    self.id = id
    self.text = text
    self.author = author
    self.tags = tags
    self.archived = archived
    self.shownCount = shownCount
    self.lastShownAt = lastShownAt
  }

  //@ verify
  //@ pure
  public var isValid: Bool {
    id > 0 && !text.isEmpty && shownCount >= 0
  }

  //@ verify
  //@ pure
  public func matchesTags(_ activeTags: Set<String>) -> Bool {
    if activeTags.isEmpty {
      return true
    }
    return !tags.intersection(activeTags).isEmpty
  }

  //@ verify
  //@ pure
  public func isEligible(for activeTags: Set<String>) -> Bool {
    !archived && matchesTags(activeTags)
  }

  //@ contract Records a delivery at nowMinute on a valid saying, returning a valid saying with shownCount incremented by 1 and lastShownAt set to nowMinute.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result.isValid
  //@ ensures \result.shownCount == shownCount + 1
  //@ ensures \result.lastShownAt == nowMinute
  public func recordedDelivery(at nowMinute: Int) -> Saying {
    var copy = self
    copy.shownCount += 1
    copy.lastShownAt = nowMinute
    return copy
  }
}

public struct QuietWindow: Codable, Equatable, Hashable, Sendable {
  // Minutes since midnight in [0, 1440).
  // When startMinute == endMinute, quiet hours are disabled.
  // When startMinute > endMinute (e.g. 22:00..08:00), the window wraps overnight.
  public var startMinute: Int
  public var endMinute: Int

  public init(startMinute: Int, endMinute: Int) {
    self.startMinute = startMinute
    self.endMinute = endMinute
  }

  //@ verify
  //@ pure
  public var isValid: Bool {
    0 <= startMinute && startMinute < 1440 && 0 <= endMinute && endMinute < 1440
  }

  //@ verify
  //@ pure
  public var isEnabled: Bool {
    startMinute != endMinute
  }

  //@ verify
  //@ pure
  //@ requires isValid
  //@ requires 0 <= minuteOfDay && minuteOfDay < 1440
  public func contains(minuteOfDay: Int) -> Bool {
    if startMinute == endMinute {
      return false
    } else if startMinute < endMinute {
      return startMinute <= minuteOfDay && minuteOfDay < endMinute
    } else {
      return minuteOfDay >= startMinute || minuteOfDay < endMinute
    }
  }

  //@ contract Returns the duration in minutes of a valid quiet window in [0, 1440): 0 if startMinute == endMinute, endMinute - startMinute if startMinute < endMinute, and (1440 - startMinute) + endMinute if wrapping overnight.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures 0 <= \result && \result < 1440
  //@ ensures startMinute == endMinute ==> \result == 0
  //@ ensures startMinute < endMinute ==> \result == endMinute - startMinute
  //@ ensures startMinute > endMinute ==> \result == (1440 - startMinute) + endMinute
  public var quietLengthMinutes: Int {
    if startMinute == endMinute {
      return 0
    } else if startMinute < endMinute {
      return endMinute - startMinute
    } else {
      return (1440 - startMinute) + endMinute
    }
  }
}

public struct SchedulePolicy: Codable, Equatable, Hashable, Sendable {
  public var intervalMinutes: Int
  public var jitterPercent: Int
  public var minGapMinutes: Int
  public var quietWindow: QuietWindow
  public var activeTags: Set<String>

  public init(
    intervalMinutes: Int,
    jitterPercent: Int,
    minGapMinutes: Int,
    quietWindow: QuietWindow,
    activeTags: Set<String>
  ) {
    self.intervalMinutes = intervalMinutes
    self.jitterPercent = jitterPercent
    self.minGapMinutes = minGapMinutes
    self.quietWindow = quietWindow
    self.activeTags = activeTags
  }

  //@ verify
  //@ pure
  public var isValid: Bool {
    intervalMinutes >= 15
      && 0 <= jitterPercent && jitterPercent <= 50
      && 0 <= minGapMinutes && minGapMinutes <= intervalMinutes
      && quietWindow.isValid
  }

  //@ contract Returns a valid default SchedulePolicy.
  //@ verify
  //@ pure
  //@ ensures \result.isValid
  public static var defaultPolicy: SchedulePolicy {
    SchedulePolicy(
      intervalMinutes: 240,
      jitterPercent: 40,
      minGapMinutes: 30,
      quietWindow: QuietWindow(startMinute: 1320, endMinute: 480),
      activeTags: []
    )
  }
}

public struct ScheduledReminder: Identifiable, Codable, Equatable, Hashable, Sendable {
  public let id: Int
  public let sayingId: Int
  public let fireAtMinute: Int
  public let windowIndex: Int

  public init(id: Int, sayingId: Int, fireAtMinute: Int, windowIndex: Int) {
    self.id = id
    self.sayingId = sayingId
    self.fireAtMinute = fireAtMinute
    self.windowIndex = windowIndex
  }
}
