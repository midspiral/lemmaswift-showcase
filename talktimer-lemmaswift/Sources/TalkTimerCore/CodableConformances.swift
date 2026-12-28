import Foundation

/// A saved rehearsal summary stored by the iPhone app alongside a `TalkPlan`.
/// Kept in `compilationSources` because it carries wall-clock `Date` metadata
/// outside the pure deterministic verification boundary.
public struct RehearsalRun: Codable, Equatable, Hashable, Identifiable, Sendable {
  public let id: UUID
  public let talkId: UUID
  public let recordedAt: Date
  public let pacingMode: PacingMode
  public let totalPlannedSeconds: Int
  public let totalActualSeconds: Int
  public let completedParts: [CompletedPartRecord]

  public init(
    id: UUID = UUID(),
    talkId: UUID,
    recordedAt: Date = Date(),
    pacingMode: PacingMode,
    totalPlannedSeconds: Int,
    totalActualSeconds: Int,
    completedParts: [CompletedPartRecord]
  ) {
    self.id = id
    self.talkId = talkId
    self.recordedAt = recordedAt
    self.pacingMode = pacingMode
    self.totalPlannedSeconds = totalPlannedSeconds
    self.totalActualSeconds = totalActualSeconds
    self.completedParts = completedParts
  }

  /// Signed variance (`actual - planned`): negative = finished early, positive = ran over.
  public var netVarianceSeconds: Int {
    totalActualSeconds - totalPlannedSeconds
  }
}

public extension PlaybackSession {
  /// Builds a persistable `RehearsalRun` snapshot from a finished (or in-progress) session.
  func makeRehearsalRun(recordedAt: Date = Date()) -> RehearsalRun {
    RehearsalRun(
      talkId: plan.id,
      recordedAt: recordedAt,
      pacingMode: plan.pacingMode,
      totalPlannedSeconds: totalPlannedSeconds,
      totalActualSeconds: totalElapsedSeconds,
      completedParts: completedParts
    )
  }
}
