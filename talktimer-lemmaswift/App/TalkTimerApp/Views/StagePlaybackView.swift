import SwiftUI
import TalkTimerCore

/// High-contrast, podium-ready iPhone stage playback view.
struct StagePlaybackView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(TalkStore.self) private var store

  let plan: TalkPlan
  @State private var controller: StageController
  @State private var didRecordRun = false

  init(plan: TalkPlan) {
    self.plan = plan
    _controller = State(initialValue: StageController(plan: plan))
  }

  var body: some View {
    Group {
      if controller.session.phase == .finished {
        RehearsalSummaryView(
          session: controller.session,
          onReplay: {
            didRecordRun = false
            controller.resetForReplay()
          },
          onSyncActuals: {
            store.syncTargetsToActuals(talkId: plan.id, records: controller.session.completedParts)
            dismiss()
          },
          onClose: {
            dismiss()
          }
        )
        .onAppear {
          if !didRecordRun {
            didRecordRun = true
            store.recordRehearsalRun(controller.session.makeRehearsalRun())
          }
        }
      } else {
        activeStageCanvas
      }
    }
    .preferredColorScheme(.dark)
    .onDisappear {
      controller.teardown()
    }
  }

  private var activeStageCanvas: some View {
    ZStack {
      controller.partPaceStatus.stageBackground
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.4), value: controller.partPaceStatus)

      VStack(spacing: 16) {
        topHeaderBar

        SegmentedTimelineBar(
          parts: controller.session.plan.parts,
          activeIndex: controller.session.activePartIndex,
          phase: controller.session.phase,
          currentPartElapsed: controller.session.currentPartElapsedSeconds,
          currentEffectiveBudget: controller.effectiveBudgetSeconds,
          currentStatus: controller.partPaceStatus
        )
        .padding(.horizontal, 4)

        if let banner = controller.activeBanner {
          StageBannerView(banner: banner)
            .transition(.move(edge: .top).combined(with: .opacity))
        }

        Spacer(minLength: 8)

        heroTimerSection

        Spacer(minLength: 8)

        if let next = controller.nextPart {
          upNextStrip(next)
        }

        controlsSection
      }
      .padding(.horizontal, 20)
      .padding(.vertical, 12)
      .animation(.spring(duration: 0.35), value: controller.activeBanner)
    }
  }

  private var topHeaderBar: some View {
    HStack(spacing: 10) {
      Button {
        controller.teardown()
        dismiss()
      } label: {
        Image(systemName: "xmark")
          .font(.subheadline.weight(.bold))
          .foregroundStyle(.white.opacity(0.85))
          .frame(width: 34, height: 34)
          .background(.white.opacity(0.12), in: Circle())
      }

      VStack(alignment: .leading, spacing: 2) {
        Text(plan.title.isEmpty ? "Talk" : plan.title)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.white.opacity(0.9))
          .lineLimit(1)
        Text("Part \(controller.session.activePartIndex + 1) of \(plan.parts.count)")
          .font(.caption.monospacedDigit())
          .foregroundStyle(.white.opacity(0.6))
      }

      Spacer()

      // Live overall schedule pace badge (shows ahead/behind warnings continuously)
      let pace = controller.schedulePaceStatus
      Label(pace.badgeText, systemImage: pace.iconName)
        .font(.caption.monospacedDigit().weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(pace.badgeColor.opacity(0.22), in: Capsule())
        .foregroundStyle(pace.badgeColor)
        .lineLimit(1)

      Button {
        controller.chimesEnabled.toggle()
      } label: {
        Image(systemName: controller.chimesEnabled ? "bell.fill" : "bell.slash")
          .font(.subheadline)
          .foregroundStyle(controller.chimesEnabled ? .white : .white.opacity(0.5))
          .frame(width: 34, height: 34)
          .background(.white.opacity(0.12), in: Circle())
      }
      .accessibilityLabel(controller.chimesEnabled ? "Mute chimes" : "Enable chimes")
    }
  }

  private var heroTimerSection: some View {
    VStack(spacing: 12) {
      if let part = controller.activePart {
        HStack(spacing: 8) {
          Circle()
            .fill(part.accent.color)
            .frame(width: 10, height: 10)
          Text(part.title.isEmpty ? "Current Part" : part.title)
            .font(.title2.weight(.bold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
        }

        if !part.notes.isEmpty {
          Text(part.notes)
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.72))
            .multilineTextAlignment(.center)
            .lineLimit(2)
        }
      }

      // Giant glanceable timer readout (tap to toggle countdown vs elapsed)
      Button {
        controller.showElapsedReadout.toggle()
      } label: {
        VStack(spacing: 4) {
          let readout = controller.showElapsedReadout
            ? DurationFormat.clock(controller.session.currentPartElapsedSeconds)
            : DurationFormat.countdown(remainingSeconds: controller.partRemainingSeconds)

          Text(readout)
            .font(.system(size: 86, weight: .bold, design: .rounded).monospacedDigit())
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .foregroundStyle(
              controller.partPaceStatus == .onTrack ? .white : controller.partPaceStatus.tintColor
            )
            .contentTransition(.numericText())

          HStack(spacing: 12) {
            Text(controller.showElapsedReadout ? "PART ELAPSED" : (controller.partRemainingSeconds < 0 ? "PART OVERTIME" : "PART REMAINING"))
              .font(.caption.weight(.semibold))
              .tracking(1.1)
              .foregroundStyle(.white.opacity(0.6))

            Text("·")
              .foregroundStyle(.white.opacity(0.35))

            let talkRem = controller.session.talkRemainingSeconds
            Text("Talk \(DurationFormat.countdown(remainingSeconds: talkRem))")
              .font(.caption.monospacedDigit().weight(.semibold))
              .foregroundStyle(talkRem < 0 ? Color.red : .white.opacity(0.75))

            if controller.projectedDeltaSeconds != 0 {
              Text("·")
                .foregroundStyle(.white.opacity(0.35))
              let proj = controller.projectedTotalSeconds
              let delta = controller.projectedDeltaSeconds
              Text("Proj \(DurationFormat.clock(proj)) (\(DurationFormat.signedDelta(delta)))")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(delta < 0 ? Color(red: 0.22, green: 0.74, blue: 0.97) : Color(red: 0.96, green: 0.35, blue: 0.35))
            }
          }
        }
      }
      .buttonStyle(.plain)

      // Rollover / Extension budget pill
      if let part = controller.activePart {
        let effective = controller.effectiveBudgetSeconds
        if effective != part.plannedSeconds {
          let delta = effective - part.plannedSeconds
          Text("Adjusted budget \(DurationFormat.clock(part.plannedSeconds)) → \(DurationFormat.clock(effective)) (\(DurationFormat.signedDelta(delta)))")
            .font(.caption.monospacedDigit())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.white.opacity(0.10), in: Capsule())
            .foregroundStyle(.white.opacity(0.8))
        }
      }

      if controller.session.phase == .paused {
        Label("PAUSED", systemImage: "pause.circle.fill")
          .font(.caption.weight(.bold))
          .tracking(1.4)
          .padding(.horizontal, 12)
          .padding(.vertical, 5)
          .background(.white.opacity(0.16), in: Capsule())
          .foregroundStyle(.white)
      }
    }
  }

  private func upNextStrip(_ next: TalkPart) -> some View {
    HStack(spacing: 10) {
      Text("UP NEXT")
        .font(.caption2.weight(.bold))
        .tracking(1.0)
        .foregroundStyle(.white.opacity(0.55))

      Circle()
        .fill(next.accent.color)
        .frame(width: 8, height: 8)

      Text(next.title)
        .font(.subheadline.weight(.medium))
        .foregroundStyle(.white.opacity(0.9))
        .lineLimit(1)

      Spacer()

      Text(DurationFormat.clock(next.plannedSeconds))
        .font(.subheadline.monospacedDigit())
        .foregroundStyle(.white.opacity(0.7))
    }
    .padding(.horizontal, 14)
    .padding(.vertical, 10)
    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
  }

  private var controlsSection: some View {
    VStack(spacing: 12) {
      if controller.session.phase == .idle {
        Button {
          controller.start()
        } label: {
          Label("Start Talk", systemImage: "play.fill")
            .font(.title3.weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(Color.teal, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
      } else {
        // Primary thumb action: Next Part / Finish Talk
        Button {
          controller.advancePart()
        } label: {
          HStack(spacing: 10) {
            Text(controller.isFinalPart ? "Finish Talk" : "Next Part")
              .font(.title3.weight(.bold))
            Image(systemName: controller.isFinalPart ? "flag.checkered" : "arrow.right.circle.fill")
              .font(.title3)
          }
          .foregroundStyle(.white)
          .frame(maxWidth: .infinity)
          .frame(height: 60)
          .background(
            controller.isFinalPart ? Color.mint : controller.partPaceStatus.tintColor,
            in: RoundedRectangle(cornerRadius: 16)
          )
        }
        .buttonStyle(.plain)

        // Secondary stage controls: Undo · Pause/Resume · +30s · Finish Early
        HStack(spacing: 10) {
          Button {
            controller.rewindPart()
          } label: {
            Label("Undo", systemImage: "arrow.uturn.backward")
              .font(.subheadline.weight(.semibold))
              .foregroundStyle(.white.opacity(controller.canRewind ? 0.95 : 0.35))
              .frame(maxWidth: .infinity)
              .frame(height: 44)
              .background(.white.opacity(controller.canRewind ? 0.16 : 0.06), in: RoundedRectangle(cornerRadius: 12))
          }
          .buttonStyle(.plain)
          .disabled(!controller.canRewind)

          Button {
            controller.togglePause()
          } label: {
            Label(
              controller.session.phase == .paused ? "Resume" : "Pause",
              systemImage: controller.session.phase == .paused ? "play.fill" : "pause.fill"
            )
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))
          }
          .buttonStyle(.plain)

          Button {
            controller.extendBy30Seconds()
          } label: {
            Text("+30s")
              .font(.subheadline.monospacedDigit().weight(.semibold))
              .foregroundStyle(.white)
              .frame(maxWidth: .infinity)
              .frame(height: 44)
              .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))
          }
          .buttonStyle(.plain)

          if !controller.isFinalPart {
            Button {
              controller.finishEarly()
            } label: {
              Image(systemName: "stop.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.red)
                .frame(width: 44, height: 44)
                .background(Color.red.opacity(0.20), in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Finish talk early")
          }
        }
      }
    }
  }
}

private struct StageBannerView: View {
  let banner: StageBanner

  private var accent: Color {
    switch banner.kind {
    case .underTime: Color(red: 0.22, green: 0.74, blue: 0.97)
    case .wrapUp:    Color(red: 0.98, green: 0.68, blue: 0.12)
    case .overtime:  Color(red: 0.96, green: 0.28, blue: 0.32)
    case .info:      Color.white.opacity(0.85)
    }
  }

  private var icon: String {
    switch banner.kind {
    case .underTime: "hare.fill"
    case .wrapUp:    "exclamationmark.triangle.fill"
    case .overtime:  "alarm.fill"
    case .info:      "info.circle.fill"
    }
  }

  var body: some View {
    HStack(spacing: 10) {
      Image(systemName: icon)
        .font(.headline)
        .foregroundStyle(accent)

      VStack(alignment: .leading, spacing: 2) {
        Text(banner.title)
          .font(.subheadline.weight(.bold))
          .foregroundStyle(.white)
        Text(banner.subtitle)
          .font(.caption)
          .foregroundStyle(.white.opacity(0.8))
      }

      Spacer()
    }
    .padding(.horizontal, 14)
    .padding(.vertical, 10)
    .background(accent.opacity(0.22), in: RoundedRectangle(cornerRadius: 14))
    .overlay {
      RoundedRectangle(cornerRadius: 14)
        .strokeBorder(accent.opacity(0.55), lineWidth: 1)
    }
  }
}
