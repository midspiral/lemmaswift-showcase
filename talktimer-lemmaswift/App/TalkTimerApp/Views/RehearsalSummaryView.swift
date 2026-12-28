import SwiftUI
import TalkTimerCore

/// Post-talk rehearsal breakdown comparing planned vs. actual duration per part.
struct RehearsalSummaryView: View {
  let session: PlaybackSession
  let onReplay: () -> Void
  let onSyncActuals: () -> Void
  let onClose: () -> Void

  private var netVariance: Int {
    session.totalElapsedSeconds - session.totalPlannedSeconds
  }

  private var canSyncTargets: Bool {
    session.completedParts.count == session.plan.parts.count
  }

  var body: some View {
    NavigationStack {
      List {
        Section {
          VStack(spacing: 14) {
            Text(session.plan.title.isEmpty ? "Talk Complete" : session.plan.title)
              .font(.headline)
              .foregroundStyle(.secondary)

            Text(DurationFormat.clock(session.totalElapsedSeconds))
              .font(.system(size: 56, weight: .bold, design: .rounded).monospacedDigit())

            HStack(spacing: 12) {
              Label("Planned \(DurationFormat.clock(session.totalPlannedSeconds))", systemImage: "target")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)

              Text(DurationFormat.signedDelta(netVariance))
                .font(.subheadline.monospacedDigit().weight(.bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                  (netVariance > 0 ? Color.red : Color.teal).opacity(0.2),
                  in: Capsule()
                )
                .foregroundStyle(netVariance > 0 ? .red : .teal)
            }
          }
          .frame(maxWidth: .infinity)
          .padding(.vertical, 12)
        }

        Section("Part-by-Part Breakdown") {
          ForEach(session.completedParts) { record in
            VStack(alignment: .leading, spacing: 8) {
              HStack {
                Text(record.title.isEmpty ? "Untitled Part" : record.title)
                  .font(.headline)
                Spacer()
                Text(record.verdict.label)
                  .font(.caption.weight(.bold))
                  .padding(.horizontal, 8)
                  .padding(.vertical, 3)
                  .background(record.verdict.color.opacity(0.2), in: Capsule())
                  .foregroundStyle(record.verdict.color)
              }

              HStack {
                Text("Actual \(DurationFormat.clock(record.actualSeconds))")
                  .font(.subheadline.monospacedDigit().weight(.semibold))
                Spacer()
                Text("Target \(DurationFormat.clock(record.effectiveTargetSeconds))")
                  .font(.caption.monospacedDigit())
                  .foregroundStyle(.secondary)
                let delta = record.actualSeconds - record.effectiveTargetSeconds
                Text(DurationFormat.signedDelta(delta))
                  .font(.caption.monospacedDigit().weight(.semibold))
                  .foregroundStyle(record.verdict.color)
              }

              // Proportional planned vs actual comparison bar
              let maxScale = max(1, max(record.effectiveTargetSeconds, record.actualSeconds))
              VStack(spacing: 4) {
                GeometryReader { geo in
                  ZStack(alignment: .leading) {
                    Capsule()
                      .fill(Color.white.opacity(0.1))
                    Capsule()
                      .fill(Color.white.opacity(0.35))
                      .frame(width: geo.size.width * CGFloat(record.effectiveTargetSeconds) / CGFloat(maxScale))
                  }
                }
                .frame(height: 5)

                GeometryReader { geo in
                  ZStack(alignment: .leading) {
                    Capsule()
                      .fill(Color.white.opacity(0.1))
                    Capsule()
                      .fill(record.verdict.color)
                      .frame(width: max(4, geo.size.width * CGFloat(record.actualSeconds) / CGFloat(maxScale)))
                  }
                }
                .frame(height: 7)
              }
            }
            .padding(.vertical, 4)
          }
        }

        Section {
          Button {
            onReplay()
          } label: {
            Label("Rehearse Again", systemImage: "arrow.counterclockwise")
              .font(.headline)
              .foregroundStyle(.white)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 12)
              .background(Color.teal, in: RoundedRectangle(cornerRadius: 12))
          }
          .buttonStyle(.plain)

          if canSyncTargets {
            Button {
              onSyncActuals()
            } label: {
              Label("Sync Part Targets to Actuals", systemImage: "wand.and.stars")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
          }
        }
      }
      .navigationTitle("Rehearsal Summary")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done") { onClose() }
            .fontWeight(.semibold)
        }
      }
    }
  }
}
