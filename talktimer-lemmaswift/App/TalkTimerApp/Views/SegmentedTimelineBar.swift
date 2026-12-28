import SwiftUI
import TalkTimerCore

/// Proportional horizontal timeline displaying every part in the talk,
/// completed segments, live active progress, and overtime status.
struct SegmentedTimelineBar: View {
  let parts: [TalkPart]
  let activeIndex: Int
  let phase: PlaybackPhase
  let currentPartElapsed: Int
  let currentEffectiveBudget: Int
  let currentStatus: PartPaceStatus

  var body: some View {
    let totalPlanned = max(1, parts.reduce(0) { $0 + $1.plannedSeconds })
    GeometryReader { geo in
      let spacing: CGFloat = 4
      let totalSpacing = spacing * CGFloat(max(0, parts.count - 1))
      let usableWidth = max(1, geo.size.width - totalSpacing)

      HStack(spacing: spacing) {
        ForEach(Array(parts.enumerated()), id: \.element.id) { index, part in
          let fraction = CGFloat(part.plannedSeconds) / CGFloat(totalPlanned)
          let segmentWidth = max(6, usableWidth * fraction)
          segmentView(index: index, part: part)
            .frame(width: segmentWidth)
        }
      }
    }
    .frame(height: 10)
  }

  @ViewBuilder
  private func segmentView(index: Int, part: TalkPart) -> some View {
    if phase == .finished || index < activeIndex {
      Capsule()
        .fill(part.accent.color.opacity(0.95))
    } else if index == activeIndex && phase != .idle {
      let progress = min(1.0, CGFloat(currentPartElapsed) / CGFloat(max(1, currentEffectiveBudget)))
      GeometryReader { segGeo in
        ZStack(alignment: .leading) {
          Capsule()
            .fill(Color.white.opacity(0.20))
          Capsule()
            .fill(currentStatus == .onTrack ? part.accent.color : currentStatus.tintColor)
            .frame(width: max(4, segGeo.size.width * progress))
            .animation(.easeInOut(duration: 0.25), value: progress)
        }
      }
    } else {
      Capsule()
        .fill(Color.white.opacity(0.14))
    }
  }
}
