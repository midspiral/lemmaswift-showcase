import SwiftUI
import TalkTimerCore

struct PartEditorSheet: View {
  @Environment(\.dismiss) private var dismiss

  let originalPart: TalkPart
  let onSave: (TalkPart) -> Void

  @State private var title: String
  @State private var notes: String
  @State private var plannedSeconds: Int
  @State private var minExpectedSeconds: Int
  @State private var warnBeforeSeconds: Int
  @State private var accent: PartAccent

  init(part: TalkPart, onSave: @escaping (TalkPart) -> Void) {
    self.originalPart = part
    self.onSave = onSave
    _title = State(initialValue: part.title)
    _notes = State(initialValue: part.notes)
    _plannedSeconds = State(initialValue: part.plannedSeconds)
    _minExpectedSeconds = State(initialValue: part.minExpectedSeconds)
    _warnBeforeSeconds = State(initialValue: part.warnBeforeSeconds)
    _accent = State(initialValue: part.accent)
  }

  var body: some View {
    NavigationStack {
      Form {
        Section("Details") {
          TextField("Part Title", text: $title)
          TextField("Speaker Cue / Note (optional)", text: $notes)
        }

        Section("Planned Duration") {
          HStack {
            Text(DurationFormat.clock(plannedSeconds))
              .font(.largeTitle.monospacedDigit().bold())
            Spacer()
            HStack(spacing: 8) {
              durationChip("-15s") { adjustDuration(by: -15) }
              durationChip("+15s") { adjustDuration(by: 15) }
              durationChip("+1m") { adjustDuration(by: 60) }
            }
          }

          Stepper(
            "Fine Tune (5s)",
            value: Binding(
              get: { plannedSeconds },
              set: { setPlannedDuration($0) }
            ),
            in: TalkLimits.minPartDurationSeconds...TalkLimits.maxPartDurationSeconds,
            step: 5
          )
        }

        Section {
          let maxWarn = plannedSeconds
          let maxMin = max(0, plannedSeconds - warnBeforeSeconds)

          Stepper(
            value: Binding(
              get: { minExpectedSeconds },
              set: { newValue in
                let clamped = TalkPart.clampedThresholds(
                  plannedSeconds: plannedSeconds,
                  minExpectedSeconds: newValue,
                  warnBeforeSeconds: warnBeforeSeconds
                )
                minExpectedSeconds = clamped.0
                warnBeforeSeconds = clamped.1
              }
            ),
            in: 0...maxMin,
            step: 5
          ) {
            LabeledContent("Under-Time Min", value: DurationFormat.clock(minExpectedSeconds))
              .monospacedDigit()
          }

          Stepper(
            value: Binding(
              get: { warnBeforeSeconds },
              set: { newValue in
                let clamped = TalkPart.clampedThresholds(
                  plannedSeconds: plannedSeconds,
                  minExpectedSeconds: minExpectedSeconds,
                  warnBeforeSeconds: newValue
                )
                minExpectedSeconds = clamped.0
                warnBeforeSeconds = clamped.1
              }
            ),
            in: 0...maxWarn,
            step: 5
          ) {
            LabeledContent("Wrap-Up Warning", value: "-\(DurationFormat.clock(warnBeforeSeconds))")
              .monospacedDigit()
          }

          Button("Reset Thresholds to Smart Defaults") {
            minExpectedSeconds = TalkPart.defaultMinExpected(for: plannedSeconds)
            warnBeforeSeconds = TalkPart.defaultWarnBefore(for: plannedSeconds)
          }
          .font(.subheadline)
        } header: {
          Text("Pacing Warnings")
        } footer: {
          Text("Advancing before \(DurationFormat.clock(minExpectedSeconds)) triggers a rushing alert. Entering the final \(DurationFormat.clock(warnBeforeSeconds)) triggers an amber wrap-up cue.")
        }

        Section("Timeline Accent") {
          HStack(spacing: 12) {
            ForEach(PartAccent.allCases, id: \.self) { candidate in
              Button {
                accent = candidate
              } label: {
                Circle()
                  .fill(candidate.color)
                  .frame(width: 30, height: 30)
                  .overlay {
                    if accent == candidate {
                      Image(systemName: "checkmark")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                    }
                  }
              }
              .buttonStyle(.plain)
            }
          }
          .padding(.vertical, 4)
        }
      }
      .navigationTitle("Edit Part")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") {
            let clamped = TalkPart.clampedThresholds(
              plannedSeconds: plannedSeconds,
              minExpectedSeconds: minExpectedSeconds,
              warnBeforeSeconds: warnBeforeSeconds
            )
            if let updated = try? TalkPart.make(
              id: originalPart.id,
              title: title.trimmingCharacters(in: .whitespacesAndNewlines),
              notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
              plannedSeconds: plannedSeconds,
              minExpectedSeconds: clamped.0,
              warnBeforeSeconds: clamped.1,
              accent: accent
            ) {
              onSave(updated)
              dismiss()
            }
          }
          .fontWeight(.semibold)
        }
      }
    }
  }

  private func durationChip(_ label: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(label)
        .font(.subheadline.monospacedDigit().weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.secondary.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))
    }
    .buttonStyle(.plain)
  }

  private func adjustDuration(by delta: Int) {
    let next = max(
      TalkLimits.minPartDurationSeconds,
      min(TalkLimits.maxPartDurationSeconds, plannedSeconds + delta)
    )
    setPlannedDuration(next)
  }

  private func setPlannedDuration(_ next: Int) {
    plannedSeconds = next
    let clamped = TalkPart.clampedThresholds(
      plannedSeconds: next,
      minExpectedSeconds: minExpectedSeconds,
      warnBeforeSeconds: warnBeforeSeconds
    )
    minExpectedSeconds = clamped.0
    warnBeforeSeconds = clamped.1
  }
}
