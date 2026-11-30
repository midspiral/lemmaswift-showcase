import SwiftUI
import SayingsCore

struct ScheduleView: View {
  @Bindable var store: SayingsStore

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          cadenceCard
          quietHoursCard
          topicFilterCard
          upcomingQueueCard
        }
        .padding(18)
      }
      .background(SayingsTheme.canvasBackground)
      .navigationTitle("Schedule")
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            store.enableNotifications()
          } label: {
            Label(
              store.notificationsAuthorized ? "Notifications On" : "Enable Alerts",
              systemImage: store.notificationsAuthorized ? "bell.fill" : "bell.badge"
            )
          }
        }
      }
    }
  }

  private var cadenceCard: some View {
    let policy = store.state.policy
    let intervalBinding = Binding<Double>(
      get: { Double(policy.intervalMinutes) },
      set: { newValue in
        var updated = store.state.policy
        let minutes = max(15, Int(newValue.rounded()))
        updated.intervalMinutes = minutes
        updated.minGapMinutes = min(updated.minGapMinutes, minutes)
        store.updatePolicy(updated)
      }
    )
    let jitterBinding = Binding<Double>(
      get: { Double(policy.jitterPercent) },
      set: { newValue in
        var updated = store.state.policy
        updated.jitterPercent = min(50, max(0, Int(newValue.rounded())))
        store.updatePolicy(updated)
      }
    )
    let minGapBinding = Binding<Double>(
      get: { Double(policy.minGapMinutes) },
      set: { newValue in
        var updated = store.state.policy
        updated.minGapMinutes = min(updated.intervalMinutes, max(0, Int(newValue.rounded())))
        store.updatePolicy(updated)
      }
    )

    return CardSurface {
      VStack(alignment: .leading, spacing: 14) {
        Text("Cadence & Randomness")
          .font(.headline)

        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 8) {
            ForEach(CadencePreset.allCases, id: \.self) { preset in
              let isSelected = policy.intervalMinutes == preset.defaultIntervalMinutes
              Button {
                var updated = store.state.policy
                updated.intervalMinutes = preset.defaultIntervalMinutes
                updated.minGapMinutes = min(updated.minGapMinutes, updated.intervalMinutes)
                store.updatePolicy(updated)
              } label: {
                Text(presetLabel(preset))
                  .font(.caption.weight(.semibold))
                  .padding(.horizontal, 12)
                  .padding(.vertical, 6)
                  .background(Capsule().fill(isSelected ? SayingsTheme.accent : .primary.opacity(0.08)))
                  .foregroundStyle(isSelected ? .white : .primary)
              }
              .buttonStyle(.plain)
            }
          }
        }

        VStack(alignment: .leading, spacing: 4) {
          HStack {
            Text("Overall Interval")
              .font(.subheadline)
            Spacer()
            Text(SayingsStore.formatInterval(policy.intervalMinutes))
              .font(.subheadline.weight(.semibold).monospacedDigit())
              .foregroundStyle(SayingsTheme.accent)
          }
          Slider(value: intervalBinding, in: 30...2880, step: 30)
            .tint(SayingsTheme.accent)
        }

        VStack(alignment: .leading, spacing: 4) {
          HStack {
            Text("Randomness (Jitter)")
              .font(.subheadline)
            Spacer()
            Text("±\(policy.jitterPercent)%")
              .font(.subheadline.weight(.semibold).monospacedDigit())
              .foregroundStyle(SayingsTheme.accent)
          }
          Slider(value: jitterBinding, in: 0...50, step: 5)
            .tint(SayingsTheme.accent)
        }

        VStack(alignment: .leading, spacing: 4) {
          HStack {
            Text("Minimum Cooldown Gap")
              .font(.subheadline)
            Spacer()
            Text(SayingsStore.formatInterval(policy.minGapMinutes))
              .font(.subheadline.weight(.semibold).monospacedDigit())
              .foregroundStyle(SayingsTheme.accent)
          }
          Slider(value: minGapBinding, in: 0...Double(min(360, policy.intervalMinutes)), step: 15)
            .tint(SayingsTheme.accent)
        }
      }
    }
  }

  private var quietHoursCard: some View {
    let quiet = store.state.policy.quietWindow
    let enabledBinding = Binding<Bool>(
      get: { quiet.isEnabled },
      set: { enabled in
        var updated = store.state.policy
        updated.quietWindow = enabled
          ? QuietWindow(startMinute: 22 * 60, endMinute: 8 * 60)
          : QuietWindow(startMinute: 0, endMinute: 0)
        store.updatePolicy(updated)
      }
    )
    let startHourBinding = Binding<Int>(
      get: { quiet.startMinute / 60 },
      set: { hour in
        var updated = store.state.policy
        updated.quietWindow.startMinute = ((hour % 24) + 24) % 24 * 60
        store.updatePolicy(updated)
      }
    )
    let endHourBinding = Binding<Int>(
      get: { quiet.endMinute / 60 },
      set: { hour in
        var updated = store.state.policy
        updated.quietWindow.endMinute = ((hour % 24) + 24) % 24 * 60
        store.updatePolicy(updated)
      }
    )

    return CardSurface {
      VStack(alignment: .leading, spacing: 12) {
        HStack {
          Label("Quiet Hours", systemImage: "moon.stars.fill")
            .font(.headline)
            .foregroundStyle(SayingsTheme.quietTint)
          Spacer()
          Toggle("", isOn: enabledBinding)
            .labelsHidden()
        }

        if quiet.isEnabled {
          HStack {
            VStack(alignment: .leading, spacing: 4) {
              Text("Start").font(.caption).foregroundStyle(.secondary)
              Stepper(
                SayingsStore.formatClock(quiet.startMinute),
                value: startHourBinding,
                in: 0...23
              )
              .font(.subheadline.monospacedDigit())
            }
            Spacer()
            VStack(alignment: .leading, spacing: 4) {
              Text("End").font(.caption).foregroundStyle(.secondary)
              Stepper(
                SayingsStore.formatClock(quiet.endMinute),
                value: endHourBinding,
                in: 0...23
              )
              .font(.subheadline.monospacedDigit())
            }
          }
          Text("Active for \(SayingsStore.formatInterval(quiet.quietLengthMinutes)) daily. Existing reminders are automatically re-projected out of quiet hours.")
            .font(.caption)
            .foregroundStyle(.secondary)
        } else {
          Text("Reminders can arrive at any hour.")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
    }
  }

  private var topicFilterCard: some View {
    let active = store.state.policy.activeTags
    return CardSurface {
      VStack(alignment: .leading, spacing: 10) {
        HStack {
          Text("Scheduled Topics")
            .font(.headline)
          Spacer()
          Text(active.isEmpty ? "All (\(store.eligibleCount) active)" : "\(store.eligibleCount) matching")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 8) {
            Button {
              store.clearPolicyTags()
            } label: {
              Text("All Topics")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(active.isEmpty ? SayingsTheme.accent : .primary.opacity(0.08)))
                .foregroundStyle(active.isEmpty ? .white : .primary)
            }
            .buttonStyle(.plain)

            ForEach(store.allTags, id: \.self) { tag in
              Button {
                store.togglePolicyTag(tag)
              } label: {
                TagPill(tag: tag, selected: active.contains(tag))
              }
              .buttonStyle(.plain)
            }
          }
        }
      }
    }
  }

  private var upcomingQueueCard: some View {
    CardSurface {
      VStack(alignment: .leading, spacing: 12) {
        HStack {
          Text("Upcoming Queue (\(store.state.upcoming.count))")
            .font(.headline)
          Spacer()
          Button("Plan +6") {
            withAnimation { store.planMore(count: 6) }
          }
          .buttonStyle(.borderedProminent)
          .tint(SayingsTheme.accent)
          .controlSize(.small)
        }

        if store.state.upcoming.isEmpty {
          Text("Queue is empty. Tap Plan +6 to schedule randomized reminders.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        } else {
          ForEach(store.state.upcoming) { rem in
            if let saying = store.state.sayings[rem.sayingId] {
              VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                  Text(saying.text)
                    .font(.system(.subheadline, design: .serif))
                    .lineLimit(2)
                  Spacer()
                  Text("W\(rem.windowIndex + 1)")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(.primary.opacity(0.07)))
                }
                HStack(spacing: 8) {
                  Text(SayingsStore.date(forEpochMinute: rem.fireAtMinute), format: .dateTime.month(.abbreviated).day().hour().minute())
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                  Text("· \(SayingsStore.relativeTimeString(toEpochMinute: rem.fireAtMinute))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                  Spacer()
                  Button("+30m") {
                    withAnimation { store.snooze(rem, minutes: 30) }
                  }
                  .font(.caption)
                  .buttonStyle(.bordered)
                  .controlSize(.mini)

                  Button("Done") {
                    withAnimation {
                      store.send(.markDelivered(reminderId: rem.id, nowMinute: SayingsStore.epochMinute(for: Date())))
                    }
                  }
                  .font(.caption)
                  .buttonStyle(.bordered)
                  .controlSize(.mini)
                }
              }
              if rem.id != store.state.upcoming.last?.id {
                Divider()
              }
            }
          }
        }
      }
    }
  }

  private func presetLabel(_ preset: CadencePreset) -> String {
    switch preset {
    case .hourly: "1 Hour"
    case .fewHours: "4 Hours"
    case .daily: "Daily"
    case .fewDays: "3 Days"
    case .weekly: "Weekly"
    }
  }
}
