import SwiftUI
import SayingsCore

struct TodayView: View {
  @Bindable var store: SayingsStore
  let onCompose: () -> Void

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          featuredCard
          verifiedStatsRow
          rhythmTimelineCard
          upNextMiniList
        }
        .padding(18)
      }
      .background(SayingsTheme.canvasBackground)
      .navigationTitle("Sayings")
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            onCompose()
          } label: {
            Label("Record Saying", systemImage: "plus")
          }
          .keyboardShortcut("n", modifiers: .command)
        }
      }
    }
  }

  private var featuredCard: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Label("NEXT REMINDER", systemImage: "sparkles")
          .font(.caption.weight(.bold))
          .tracking(0.8)
          .foregroundStyle(SayingsTheme.accent)
        Spacer()
        if let rem = store.nextReminder {
          Text(SayingsStore.relativeTimeString(toEpochMinute: rem.fireAtMinute))
            .font(.caption.weight(.semibold).monospacedDigit())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(SayingsTheme.accent.opacity(0.14)))
            .foregroundStyle(SayingsTheme.accent)
        }
      }

      if let rem = store.nextReminder, let saying = store.nextSaying {
        Text(saying.text)
          .font(.system(.title2, design: .serif))
          .lineSpacing(4)
          .fixedSize(horizontal: false, vertical: true)

        HStack(alignment: .center) {
          if !saying.author.isEmpty {
            Text("— \(saying.author)")
              .font(.subheadline.italic())
              .foregroundStyle(.secondary)
          }
          Spacer()
          Text(SayingsStore.date(forEpochMinute: rem.fireAtMinute), style: .time)
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
        }

        if !saying.tags.isEmpty {
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
              ForEach(Array(saying.tags).sorted(), id: \.self) { tag in
                TagPill(tag: tag)
              }
            }
          }
        }

        Divider().padding(.vertical, 2)

        HStack(spacing: 10) {
          Button {
            withAnimation(.spring(duration: 0.3)) {
              store.deliverNext()
            }
          } label: {
            Label("Deliver Now", systemImage: "bell.badge")
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(.borderedProminent)
          .tint(SayingsTheme.accent)

          Button {
            withAnimation { store.snooze(rem, minutes: 30) }
          } label: {
            Text("+30m")
          }
          .buttonStyle(.bordered)

          Button {
            withAnimation { store.snooze(rem, minutes: 120) }
          } label: {
            Text("+2h")
          }
          .buttonStyle(.bordered)
        }
      } else {
        VStack(alignment: .leading, spacing: 10) {
          Text("No reminders queued yet.")
            .font(.system(.title3, design: .serif))
          Text("Record a saying or plan a fresh batch to start your randomized cadence.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
          HStack {
            Button("Record Saying") { onCompose() }
              .buttonStyle(.borderedProminent)
              .tint(SayingsTheme.accent)
            if store.eligibleCount > 0 {
              Button("Plan +6") { store.planMore(count: 6) }
                .buttonStyle(.bordered)
            }
          }
        }
      }
    }
    .padding(20)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: 22, style: .continuous)
        .fill(
          LinearGradient(
            colors: [
              SayingsTheme.cardBackground,
              SayingsTheme.accent.opacity(0.07),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          )
        )
    )
    .overlay(
      RoundedRectangle(cornerRadius: 22, style: .continuous)
        .strokeBorder(SayingsTheme.accent.opacity(0.22), lineWidth: 1)
    )
    .shadow(color: .black.opacity(0.05), radius: 14, y: 6)
  }

  private var verifiedStatsRow: some View {
    let policy = store.state.policy
    let avgText: String = {
      if let avg = store.averageUpcomingGapMinutes {
        return SayingsStore.formatInterval(Int(avg.rounded()))
      }
      return SayingsStore.formatInterval(policy.intervalMinutes)
    }()
    let deckText = "\(store.state.deck.count)/\(max(1, store.eligibleCount))"
    let quietText = policy.quietWindow.isEnabled
      ? "\(SayingsStore.formatClock(policy.quietWindow.startMinute))–\(SayingsStore.formatClock(policy.quietWindow.endMinute))"
      : "Off"

    return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
      StatBadge(
        label: "Target Cadence",
        value: "\(SayingsStore.formatInterval(policy.intervalMinutes)) ±\(policy.jitterPercent)%",
        systemImage: "waveform.path.ecg",
        tint: SayingsTheme.accent
      )
      StatBadge(
        label: "Observed Avg",
        value: avgText,
        systemImage: "chart.line.uptrend.xyaxis",
        tint: SayingsTheme.verifiedGreen
      )
      StatBadge(
        label: "Shuffle Bag",
        value: "\(deckText) left",
        systemImage: "shuffle",
        tint: .primary
      )
      StatBadge(
        label: "Quiet Hours",
        value: quietText,
        systemImage: "moon.stars.fill",
        tint: SayingsTheme.quietTint
      )
    }
  }

  private var rhythmTimelineCard: some View {
    let visible = Array(store.state.upcoming.prefix(6))
    let interval = max(1, store.state.policy.intervalMinutes)
    let jitter = store.state.policy.jitterPercent

    return CardSurface {
      VStack(alignment: .leading, spacing: 12) {
        HStack {
          Label("Stratified Rhythm", systemImage: "timeline.selection")
            .font(.subheadline.weight(.semibold))
          Spacer()
          Label("Formally Verified", systemImage: "checkmark.seal.fill")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(SayingsTheme.verifiedGreen)
        }
        Text("Each reminder lands randomly inside its interval window, clamped by min-gap and shifted cleanly out of quiet hours.")
          .font(.caption)
          .foregroundStyle(.secondary)

        if visible.isEmpty {
          Text("Plan reminders to preview their randomized window positions.")
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.vertical, 6)
        } else {
          VStack(spacing: 8) {
            ForEach(visible) { rem in
              let winStart = store.state.anchorMinute + rem.windowIndex * interval
              let offset = rem.fireAtMinute - winStart
              let fraction = min(1.0, max(0.0, Double(offset) / Double(interval)))
              let pushedPastWindow = offset >= interval
              let lowFrac = max(0.0, 0.5 - Double(jitter) / 100.0)
              let highFrac = min(1.0, 0.5 + Double(jitter) / 100.0)

              HStack(spacing: 10) {
                Text("W\(rem.windowIndex + 1)")
                  .font(.caption2.weight(.semibold).monospacedDigit())
                  .foregroundStyle(.secondary)
                  .frame(width: 28, alignment: .leading)

                GeometryReader { geo in
                  ZStack(alignment: .leading) {
                    Capsule()
                      .fill(.primary.opacity(0.08))
                      .frame(height: 8)

                    // Jitter target band inside the window.
                    Capsule()
                      .fill(SayingsTheme.accent.opacity(0.22))
                      .frame(width: max(6, geo.size.width * (highFrac - lowFrac)), height: 8)
                      .offset(x: geo.size.width * lowFrac)

                    // Exact randomized delivery dot.
                    Circle()
                      .fill(pushedPastWindow ? SayingsTheme.quietTint : SayingsTheme.accent)
                      .frame(width: 12, height: 12)
                      .offset(x: max(0, min(geo.size.width - 12, geo.size.width * fraction - 6)))
                  }
                  .frame(maxHeight: .infinity)
                }
                .frame(height: 16)

                Text(SayingsStore.formatClock(minuteOfDay(rem.fireAtMinute)))
                  .font(.caption2.monospacedDigit())
                  .foregroundStyle(pushedPastWindow ? SayingsTheme.quietTint : .primary)
                  .frame(width: 40, alignment: .trailing)
              }
            }
          }
        }
      }
    }
  }

  private var upNextMiniList: some View {
    let preview = Array(store.state.upcoming.dropFirst().prefix(4))
    return Group {
      if !preview.isEmpty {
        CardSurface {
          VStack(alignment: .leading, spacing: 10) {
            HStack {
              Text("Coming Up")
                .font(.subheadline.weight(.semibold))
              Spacer()
              Button("Plan +6") {
                withAnimation { store.planMore(count: 6) }
              }
              .font(.caption.weight(.semibold))
              .buttonStyle(.borderless)
            }
            ForEach(preview) { rem in
              if let saying = store.state.sayings[rem.sayingId] {
                HStack(alignment: .top, spacing: 10) {
                  VStack(alignment: .leading, spacing: 2) {
                    Text(saying.text)
                      .font(.system(.subheadline, design: .serif))
                      .lineLimit(2)
                    Text(saying.author.isEmpty ? "Unattributed" : saying.author)
                      .font(.caption2)
                      .foregroundStyle(.secondary)
                  }
                  Spacer()
                  VStack(alignment: .trailing, spacing: 2) {
                    Text(SayingsStore.date(forEpochMinute: rem.fireAtMinute), style: .time)
                      .font(.caption.weight(.medium).monospacedDigit())
                    Text(SayingsStore.relativeTimeString(toEpochMinute: rem.fireAtMinute))
                      .font(.caption2.monospacedDigit())
                      .foregroundStyle(.secondary)
                  }
                }
                if rem.id != preview.last?.id {
                  Divider()
                }
              }
            }
          }
        }
      }
    }
  }
}

struct DeliveredSpotlightSheet: View {
  let saying: Saying
  let onDismiss: () -> Void

  var body: some View {
    VStack(spacing: 24) {
      Spacer()
      Image(systemName: "quote.opening")
        .font(.system(size: 36))
        .foregroundStyle(SayingsTheme.accent.opacity(0.6))

      Text(saying.text)
        .font(.system(.title, design: .serif))
        .multilineTextAlignment(.center)
        .lineSpacing(6)
        .padding(.horizontal, 24)

      if !saying.author.isEmpty {
        Text("— \(saying.author)")
          .font(.headline.italic())
          .foregroundStyle(.secondary)
      }

      if !saying.tags.isEmpty {
        HStack(spacing: 6) {
          ForEach(Array(saying.tags).sorted(), id: \.self) { tag in
            TagPill(tag: tag)
          }
        }
      }

      Spacer()

      Button("Reflect & Close") {
        onDismiss()
      }
      .buttonStyle(.borderedProminent)
      .tint(SayingsTheme.accent)
      .controlSize(.large)
    }
    .padding(28)
    .frame(minWidth: 360, minHeight: 340)
    .background(SayingsTheme.canvasBackground)
  }
}
