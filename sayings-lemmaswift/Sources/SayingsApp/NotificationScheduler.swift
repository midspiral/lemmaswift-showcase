import Foundation
import SayingsCore
#if canImport(UserNotifications)
import UserNotifications
#endif

@MainActor
public protocol NotificationSyncing {
  func requestAuthorizationIfAvailable() async -> Bool
  func sync(reminders: [ScheduledReminder], sayings: [Int: Saying]) async
}

@MainActor
public final class LocalNotificationScheduler: NotificationSyncing {
  public init() {}

  private var hasAppBundle: Bool {
    Bundle.main.bundleIdentifier != nil && Bundle.main.bundleURL.pathExtension == "app"
  }

  public func requestAuthorizationIfAvailable() async -> Bool {
    #if canImport(UserNotifications)
    guard hasAppBundle else { return false }
    do {
      return try await UNUserNotificationCenter.current()
        .requestAuthorization(options: [.alert, .sound, .badge])
    } catch {
      return false
    }
    #else
    return false
    #endif
  }

  public func sync(reminders: [ScheduledReminder], sayings: [Int: Saying]) async {
    #if canImport(UserNotifications)
    guard hasAppBundle else { return }
    let center = UNUserNotificationCenter.current()
    let settings = await center.notificationSettings()
    guard settings.authorizationStatus == .authorized
      || settings.authorizationStatus == .provisional else {
      return
    }
    center.removeAllPendingNotificationRequests()

    // iOS caps pending local notifications at 64; schedule the soonest future reminders.
    let now = Date()
    let upcoming = reminders
      .filter { SayingsStore.date(forEpochMinute: $0.fireAtMinute) > now }
      .prefix(60)

    for reminder in upcoming {
      guard let saying = sayings[reminder.sayingId] else { continue }
      let content = UNMutableNotificationContent()
      content.title = saying.author.isEmpty ? "Saying to Remember" : saying.author
      content.body = saying.text
      content.sound = .default

      let fireDate = SayingsStore.date(forEpochMinute: reminder.fireAtMinute)
      let components = Calendar.current.dateComponents(
        [.year, .month, .day, .hour, .minute],
        from: fireDate
      )
      let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
      let request = UNNotificationRequest(
        identifier: "sayings.reminder.\(reminder.id)",
        content: content,
        trigger: trigger
      )
      try? await center.add(request)
    }
    #endif
  }
}
