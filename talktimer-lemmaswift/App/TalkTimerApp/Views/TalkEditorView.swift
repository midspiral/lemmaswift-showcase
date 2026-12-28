import SwiftUI
import TalkTimerCore
import UIKit

struct TalkEditorView: View {
  @Environment(TalkStore.self) private var store
  let talkId: UUID
  let onLaunchStage: (TalkPlan) -> Void

  @State private var editingPartIndex: Int?
  @State private var quickPartTitle = ""
  @State private var quickPartSeconds = 120
  @State private var copiedOutline = false

  private var talk: TalkPlan? {
    store.talk(for: talkId)
  }

  var body: some View {
    Group {
      if let talk {
        editorContent(for: talk)
      } else {
        ContentUnavailableView("Talk Not Found", systemImage: "exclamationmark.triangle")
      }
    }
    .navigationTitle("Edit Talk")
    .navigationBarTitleDisplayMode(.inline)
  }

  @ViewBuilder
  private func editorContent(for talk: TalkPlan) -> some View {
    let totalSeconds = talk.totalPlannedSeconds()
    let recentRuns = store.runs(for: talk.id)

    List {
      // Talk Metadata & Pacing Settings
      Section("Talk Settings") {
        TextField(
          "Talk Title",
          text: Binding(
            get: { talk.title },
            set: { newTitle in
              store.updateTalkMetadata(
                talkId: talk.id,
                title: newTitle,
                targetSlotSeconds: talk.targetSlotSeconds,
                pacingMode: talk.pacingMode,
                scheduleToleranceSeconds: talk.scheduleToleranceSeconds
              )
            }
          )
        )
        .font(.headline)

        Picker(
          "Pacing Mode",
          selection: Binding(
            get: { talk.pacingMode },
            set: { newMode in
              store.updateTalkMetadata(
                talkId: talk.id,
                title: talk.title,
                targetSlotSeconds: talk.targetSlotSeconds,
                pacingMode: newMode,
                scheduleToleranceSeconds: talk.scheduleToleranceSeconds
              )
            }
          )
        ) {
          ForEach(PacingMode.allCases, id: \.self) { mode in
            Text(mode.label).tag(mode)
          }
        }
        .pickerStyle(.segmented)

        Text(talk.pacingMode.descriptionText)
          .font(.caption)
          .foregroundStyle(.secondary)

        Toggle(
          "Target Talk Slot",
          isOn: Binding(
            get: { talk.targetSlotSeconds != nil },
            set: { enabled in
              store.updateTalkMetadata(
                talkId: talk.id,
                title: talk.title,
                targetSlotSeconds: enabled ? max(60, totalSeconds) : nil,
                pacingMode: talk.pacingMode,
                scheduleToleranceSeconds: talk.scheduleToleranceSeconds
              )
            }
          )
        )

        if let slot = talk.targetSlotSeconds {
          Stepper(
            value: Binding(
              get: { slot },
              set: { newSlot in
                store.updateTalkMetadata(
                  talkId: talk.id,
                  title: talk.title,
                  targetSlotSeconds: newSlot,
                  pacingMode: talk.pacingMode,
                  scheduleToleranceSeconds: talk.scheduleToleranceSeconds
                )
              }
            ),
            in: 60...14_400,
            step: 60
          ) {
            LabeledContent("Slot Budget", value: DurationFormat.clock(slot))
              .monospacedDigit()
          }

          if let buffer = talk.slotBufferSeconds() {
            HStack {
              Text(buffer >= 0 ? "Remaining Buffer" : "Over Slot Budget")
                .font(.subheadline)
              Spacer()
              Text(DurationFormat.signedDelta(buffer))
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(buffer >= 0 ? .teal : .red)
            }
          }
        }

        Stepper(
          value: Binding(
            get: { talk.scheduleToleranceSeconds },
            set: { newTolerance in
              store.updateTalkMetadata(
                talkId: talk.id,
                title: talk.title,
                targetSlotSeconds: talk.targetSlotSeconds,
                pacingMode: talk.pacingMode,
                scheduleToleranceSeconds: newTolerance
              )
            }
          ),
          in: 0...300,
          step: 5
        ) {
          LabeledContent("Pace Tolerance", value: "±\(DurationFormat.clock(talk.scheduleToleranceSeconds))")
            .monospacedDigit()
        }
        Button {
          let outline = store.exportOutline(for: talk.id)
          UIPasteboard.general.string = outline
          copiedOutline = true
          Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            copiedOutline = false
          }
        } label: {
          Label(
            copiedOutline ? "Copied Outline to Clipboard" : "Copy Outline (`Title | M:SS`)",
            systemImage: copiedOutline ? "checkmark.circle.fill" : "doc.on.clipboard"
          )
          .font(.subheadline.weight(.medium))
          .foregroundStyle(copiedOutline ? .teal : .accentColor)
        }
        .buttonStyle(.plain)
      }

      // Ordered Part List
      Section {
        ForEach(Array(talk.parts.enumerated()), id: \.element.id) { index, part in
          Button {
            editingPartIndex = index
          } label: {
            PartRowView(index: index, part: part)
          }
          .buttonStyle(.plain)
        }
        .onMove { source, destination in
          store.moveParts(in: talk.id, from: source, to: destination)
        }
        .onDelete { offsets in
          if let idx = offsets.first {
            store.removePart(in: talk.id, at: idx)
          }
        }
      } header: {
        HStack {
          Text("Parts (\(talk.parts.count))")
          Spacer()
          Text("Total \(DurationFormat.clock(totalSeconds))")
            .font(.caption.monospacedDigit().weight(.semibold))
            .foregroundStyle(.primary)
        }
      } footer: {
        Text("Drag to reorder (proven to conserve total duration). Tap any part to customize under-time and wrap-up thresholds.")
      }

      // Quick-Add Part Card
      Section("Quick Add Part") {
        TextField("Part name (e.g., Live Demo)", text: $quickPartTitle)

        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 8) {
            ForEach([30, 60, 120, 180, 300, 600], id: \.self) { preset in
              Button {
                quickPartSeconds = preset
              } label: {
                Text(DurationFormat.clock(preset))
                  .font(.caption.monospacedDigit().weight(.semibold))
                  .padding(.horizontal, 10)
                  .padding(.vertical, 6)
                  .background(
                    quickPartSeconds == preset ? Color.accentColor : Color.secondary.opacity(0.15),
                    in: Capsule()
                  )
                  .foregroundStyle(quickPartSeconds == preset ? .white : .primary)
              }
              .buttonStyle(.plain)
            }
          }
          .padding(.vertical, 2)
        }

        Button {
          let trimmed = quickPartTitle.trimmingCharacters(in: .whitespacesAndNewlines)
          let title = trimmed.isEmpty ? "Part \(talk.parts.count + 1)" : trimmed
          let accent = PartAccent.allCases[talk.parts.count % PartAccent.allCases.count]
          store.appendPart(
            to: talk.id,
            title: title,
            notes: "",
            plannedSeconds: quickPartSeconds,
            accent: accent
          )
          quickPartTitle = ""
        } label: {
          Label("Add Part (\(DurationFormat.clock(quickPartSeconds)))", systemImage: "plus.circle.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
      }

      // Past Rehearsals
      if !recentRuns.isEmpty {
        Section("Recent Rehearsals") {
          ForEach(recentRuns.prefix(5)) { run in
            HStack {
              VStack(alignment: .leading, spacing: 2) {
                Text(run.recordedAt.formatted(date: .abbreviated, time: .shortened))
                  .font(.subheadline)
                Text("\(run.completedParts.count) parts · \(run.pacingMode.label)")
                  .font(.caption)
                  .foregroundStyle(.secondary)
              }
              Spacer()
              VStack(alignment: .trailing, spacing: 2) {
                Text(DurationFormat.clock(run.totalActualSeconds))
                  .font(.subheadline.monospacedDigit().weight(.semibold))
                Text(DurationFormat.signedDelta(run.netVarianceSeconds))
                  .font(.caption.monospacedDigit())
                  .foregroundStyle(run.netVarianceSeconds > 0 ? .red : .teal)
              }
            }
          }
        }
      }
    }
    .toolbar {
      ToolbarItemGroup(placement: .topBarTrailing) {
        Button {
          store.undoTalk(talkId: talk.id)
        } label: {
          Image(systemName: "arrow.uturn.backward")
        }
        .disabled(!store.canUndo(talkId: talk.id))
        .accessibilityLabel("Undo edit")

        Button {
          store.redoTalk(talkId: talk.id)
        } label: {
          Image(systemName: "arrow.uturn.forward")
        }
        .disabled(!store.canRedo(talkId: talk.id))
        .accessibilityLabel("Redo edit")

        EditButton()

        Button {
          onLaunchStage(talk)
        } label: {
          Label("Play", systemImage: "play.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.accentColor, in: Capsule())
        }
        .buttonStyle(.plain)
      }
    }
    .sheet(isPresented: Binding(
      get: { editingPartIndex != nil },
      set: { if !$0 { editingPartIndex = nil } }
    )) {
      if let index = editingPartIndex, index < talk.parts.count {
        PartEditorSheet(part: talk.parts[index]) { updated in
          store.updatePart(in: talk.id, at: index, with: updated)
        }
      }
    }
  }
}

private struct PartRowView: View {
  let index: Int
  let part: TalkPart

  var body: some View {
    HStack(spacing: 12) {
      RoundedRectangle(cornerRadius: 3)
        .fill(part.accent.color)
        .frame(width: 5, height: 42)

      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 6) {
          Text("\(index + 1).")
            .font(.caption.monospacedDigit().weight(.semibold))
            .foregroundStyle(.secondary)
          Text(part.title.isEmpty ? "Untitled Part" : part.title)
            .font(.body.weight(.medium))
            .lineLimit(1)
        }
        if !part.notes.isEmpty {
          Text(part.notes)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        Text("min \(DurationFormat.clock(part.minExpectedSeconds)) · warn -\(DurationFormat.clock(part.warnBeforeSeconds))")
          .font(.caption2.monospacedDigit())
          .foregroundStyle(.tertiary)
      }

      Spacer()

      Text(DurationFormat.clock(part.plannedSeconds))
        .font(.headline.monospacedDigit())
        .foregroundStyle(.primary)
    }
    .padding(.vertical, 2)
  }
}
