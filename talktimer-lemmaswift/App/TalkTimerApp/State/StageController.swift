import AudioToolbox
import Foundation
import Observation
import TalkTimerCore
import UIKit

/// Transient stage toast shown when an alert fires (especially rushing / under-time).
struct StageBanner: Equatable, Identifiable {
  enum Kind: Equatable {
    case underTime
    case wrapUp
    case overtime
    case info
  }

  let id = UUID()
  let kind: Kind
  let title: String
  let subtitle: String
}

/// Thin imperative shell bridging iPhone wall-clock ticks, haptics, chimes,
/// and idle-timer management to the formally verified `PlaybackSession`.
@MainActor
@Observable
final class StageController {
  private(set) var session: PlaybackSession
  var chimesEnabled: Bool = false
  var showElapsedReadout: Bool = false
  var activeBanner: StageBanner?

  @ObservationIgnored private let clock = ContinuousClock()
  @ObservationIgnored private var originInstant: ContinuousClock.Instant?
  @ObservationIgnored private var tickTask: Task<Void, Never>?
  @ObservationIgnored private var bannerDismissTask: Task<Void, Never>?

  @ObservationIgnored private var supportsHaptics: Bool {
    #if targetEnvironment(simulator)
    return false
    #else
    return !ProcessInfo.processInfo.isiOSAppOnMac
    #endif
  }

  private func fireNotificationHaptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
    guard supportsHaptics else { return }
    let generator = UINotificationFeedbackGenerator()
    generator.notificationOccurred(type)
  }

  private func fireImpactHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
    guard supportsHaptics else { return }
    let generator = UIImpactFeedbackGenerator(style: style)
    generator.impactOccurred()
  }

  init(plan: TalkPlan) {
    let total = plan.totalPlannedSeconds()
    let talkWarn = min(60, max(10, total / 10))
    self.session = PlaybackSession.make(plan: plan, talkWarnBeforeSeconds: talkWarn)
  }

  var activePart: TalkPart? {
    guard session.phase != .finished,
          session.activePartIndex >= 0,
          session.activePartIndex < session.plan.parts.count
    else { return nil }
    return session.plan.parts[session.activePartIndex]
  }

  var nextPart: TalkPart? {
    guard session.phase != .finished,
          session.activePartIndex + 1 < session.plan.parts.count
    else { return nil }
    return session.plan.parts[session.activePartIndex + 1]
  }

  var effectiveBudgetSeconds: Int {
    session.currentPartEffectiveBudget() ?? activePart?.plannedSeconds ?? 1
  }

  var partRemainingSeconds: Int {
    PacingEngine.partRemainingSeconds(
      elapsedSeconds: session.currentPartElapsedSeconds,
      effectiveBudgetSeconds: effectiveBudgetSeconds
    )
  }

  var partPaceStatus: PartPaceStatus {
    session.currentPartPaceStatus()
  }

  var schedulePaceStatus: SchedulePaceStatus {
    session.currentSchedulePaceStatus()
  }

  var projectedTotalSeconds: Int {
    session.currentProjectedTotalSeconds()
  }

  var projectedDeltaSeconds: Int {
    projectedTotalSeconds - session.totalPlannedSeconds
  }

  var canRewind: Bool {
    (session.phase == .running || session.phase == .paused) && session.activePartIndex > 0
  }

  var isFinalPart: Bool {
    session.phase != .finished && session.activePartIndex + 1 == session.plan.parts.count
  }

  func start() {
    guard session.phase == .idle else { return }
    fireImpactHaptic(.medium)
    originInstant = clock.now
    session.start(at: 0)
    setScreenAwake(true)
    startTicker()
  }

  func togglePause() {
    let nowSec = currentMonotonicSeconds()
    if session.phase == .running {
      let alerts = session.pause(at: nowSec)
      handleAlerts(alerts)
      stopTicker()
      fireImpactHaptic(.light)
    } else if session.phase == .paused {
      session.resume(at: nowSec)
      startTicker()
      fireImpactHaptic(.medium)
    }
  }

  func advancePart() {
    let nowSec = currentMonotonicSeconds()
    let completedTitle = activePart?.title ?? "Part"
    let alerts = session.advancePart(at: nowSec)
    fireImpactHaptic(.medium)
    handleAlerts(alerts, completedPartTitle: completedTitle)
    if session.phase == .finished {
      stopTicker()
      setScreenAwake(false)
    }
  }

  func rewindPart() {
    guard canRewind else { return }
    let nowSec = currentMonotonicSeconds()
    session.rewindPart(at: nowSec)
    fireImpactHaptic(.light)
    showBanner(
      StageBanner(
        kind: .info,
        title: "Returned to Previous Part",
        subtitle: "Elapsed time conserved cleanly"
      )
    )
  }

  func extendBy30Seconds() {
    session.extendCurrentPart(by: 30)
    fireImpactHaptic(.light)
    showBanner(
      StageBanner(
        kind: .info,
        title: "+0:30 Added",
        subtitle: "Part budget extended"
      )
    )
  }

  func finishEarly() {
    let nowSec = currentMonotonicSeconds()
    let completedTitle = activePart?.title ?? "Part"
    let alerts = session.finishEarly(at: nowSec)
    handleAlerts(alerts, completedPartTitle: completedTitle)
    stopTicker()
    setScreenAwake(false)
  }

  func resetForReplay() {
    stopTicker()
    session.reset()
    originInstant = nil
    activeBanner = nil
    setScreenAwake(false)
  }

  func teardown() {
    stopTicker()
    bannerDismissTask?.cancel()
    setScreenAwake(false)
  }

  private func currentMonotonicSeconds() -> Int {
    guard let origin = originInstant else { return 0 }
    let elapsed = origin.duration(to: clock.now)
    return max(0, Int(elapsed.components.seconds))
  }

  private func startTicker() {
    stopTicker()
    tickTask = Task { [weak self] in
      while !Task.isCancelled {
        try? await Task.sleep(for: .milliseconds(250))
        guard !Task.isCancelled, let self else { break }
        let nowSec = self.currentMonotonicSeconds()
        let alerts = self.session.tick(at: nowSec)
        if !alerts.isEmpty {
          self.handleAlerts(alerts)
        }
      }
    }
  }

  private func stopTicker() {
    tickTask?.cancel()
    tickTask = nil
  }

  private func setScreenAwake(_ awake: Bool) {
    UIApplication.shared.isIdleTimerDisabled = awake
  }

  private func handleAlerts(_ alerts: [PlaybackAlert], completedPartTitle: String? = nil) {
    for alert in alerts {
      switch alert {
      case .partWrapUp(_, let remaining):
        fireNotificationHaptic(.warning)
        playChimeIfEnabled(1057)
        showBanner(
          StageBanner(
            kind: .wrapUp,
            title: "Wrap Up Soon",
            subtitle: "\(DurationFormat.clock(remaining)) left in this part"
          )
        )
      case .partOvertime(_, let over):
        fireNotificationHaptic(.error)
        playChimeIfEnabled(1073)
        showBanner(
          StageBanner(
            kind: .overtime,
            title: "Part Overtime",
            subtitle: over > 0 ? "+\(DurationFormat.clock(over)) past target" : "Time's up for this part"
          )
        )
      case .partUnderTime(_, let shortBy):
        // Distinct light double-tap cue for rushing / talking too little.
        fireImpactHaptic(.light)
        Task { @MainActor [weak self] in
          try? await Task.sleep(for: .milliseconds(130))
          self?.fireImpactHaptic(.light)
        }
        playChimeIfEnabled(1104)
        let label = completedPartTitle ?? "Previous part"
        showBanner(
          StageBanner(
            kind: .underTime,
            title: "Running Fast · Slow Down",
            subtitle: "Finished \"\(label)\" \(DurationFormat.clock(shortBy)) under minimum"
          )
        )
      case .talkWrapUp(let remaining):
        fireNotificationHaptic(.warning)
        playChimeIfEnabled(1057)
        showBanner(
          StageBanner(
            kind: .wrapUp,
            title: "Talk Ending Soon",
            subtitle: "\(DurationFormat.clock(remaining)) left in total talk"
          )
        )
      case .talkOvertime(let over):
        fireNotificationHaptic(.error)
        playChimeIfEnabled(1073)
        showBanner(
          StageBanner(
            kind: .overtime,
            title: "Total Talk Overtime",
            subtitle: over > 0 ? "+\(DurationFormat.clock(over)) over talk budget" : "Total talk budget reached"
          )
        )
      }
    }
  }

  private func playChimeIfEnabled(_ soundId: SystemSoundID) {
    guard chimesEnabled else { return }
    AudioServicesPlaySystemSound(soundId)
  }

  private func showBanner(_ banner: StageBanner) {
    activeBanner = banner
    bannerDismissTask?.cancel()
    bannerDismissTask = Task { @MainActor [weak self] in
      try? await Task.sleep(for: .seconds(4))
      guard !Task.isCancelled else { return }
      if self?.activeBanner?.id == banner.id {
        self?.activeBanner = nil
      }
    }
  }
}
