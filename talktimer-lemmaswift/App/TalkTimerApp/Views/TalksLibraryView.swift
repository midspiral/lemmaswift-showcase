import SwiftUI
import TalkTimerCore

struct TalksLibraryView: View {
  @Environment(TalkStore.self) private var store
  @State private var playingTalk: TalkPlan?
  @State private var showVerificationSheet = false
  @State private var showImportSheet = false

  var body: some View {
    NavigationStack {
      List {
        Section {
          ForEach(store.talks) { talk in
            HStack(spacing: 12) {
              NavigationLink(value: talk.id) {
                TalkRowContent(talk: talk)
              }

              Button {
                playingTalk = talk
              } label: {
                Image(systemName: "play.fill")
                  .font(.subheadline.weight(.bold))
                  .foregroundStyle(.white)
                  .frame(width: 36, height: 36)
                  .background(Color.accentColor, in: Circle())
              }
              .buttonStyle(.borderless)
              .accessibilityLabel("Play \(talk.title)")
            }
            .padding(.vertical, 4)
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
              Button(role: .destructive) {
                if let idx = store.talks.firstIndex(where: { $0.id == talk.id }) {
                  store.deleteTalks(at: IndexSet(integer: idx))
                }
              } label: {
                Label("Delete", systemImage: "trash")
              }

              Button {
                store.duplicateTalk(talk)
              } label: {
                Label("Duplicate", systemImage: "doc.on.doc")
              }
              .tint(.indigo)
            }
          }
        } header: {
          Text("Your Talks")
        } footer: {
          Text("Tap a talk to build its part list, or tap Play to launch Stage Mode directly.")
        }
      }
      .navigationTitle("TalkTimer")
      .navigationDestination(for: UUID.self) { talkId in
        TalkEditorView(talkId: talkId, onLaunchStage: { plan in
          playingTalk = plan
        })
      }
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button {
            showVerificationSheet = true
          } label: {
            Label("Verified Core", systemImage: "checkmark.seal.fill")
              .foregroundStyle(.teal)
          }
        }
        ToolbarItem(placement: .topBarTrailing) {
          Menu {
            Button {
              _ = store.createBlankTalk()
            } label: {
              Label("Blank Talk", systemImage: "plus")
            }
            Button {
              showImportSheet = true
            } label: {
              Label("Import Outline...", systemImage: "doc.text.fill")
            }
            Divider()
            Button {
              _ = store.addPreset(TalkPresets.lightningTalk())
            } label: {
              Label("Lightning Talk (5:00)", systemImage: "bolt.fill")
            }
            Button {
              _ = store.addPreset(TalkPresets.conferenceTalk())
            } label: {
              Label("Conference Talk (20:00)", systemImage: "mic.fill")
            }
            Button {
              _ = store.addPreset(TalkPresets.academicSeminar())
            } label: {
              Label("Academic Seminar (45:00)", systemImage: "graduationcap.fill")
            }
          } label: {
            Image(systemName: "plus.circle.fill")
              .font(.title3)
          }
        }
      }
      .fullScreenCover(item: $playingTalk) { talk in
        StagePlaybackView(plan: talk)
          .environment(store)
      }
      .sheet(isPresented: $showVerificationSheet) {
        VerificationInfoSheet()
          .presentationDetents([.medium, .large])
      }
      .sheet(isPresented: $showImportSheet) {
        ImportOutlineSheet()
          .environment(store)
      }
    }
  }
}

private struct TalkRowContent: View {
  let talk: TalkPlan

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(talk.title.isEmpty ? "Untitled Talk" : talk.title)
        .font(.headline)
        .lineLimit(1)

      HStack(spacing: 8) {
        Label(DurationFormat.clock(talk.totalPlannedSeconds()), systemImage: "clock")
          .font(.subheadline.monospacedDigit())
          .foregroundStyle(.secondary)

        Text("·")
          .foregroundStyle(.tertiary)

        Text("\(talk.parts.count) parts")
          .font(.subheadline)
          .foregroundStyle(.secondary)

        Text(talk.pacingMode.label)
          .font(.caption2.weight(.semibold))
          .padding(.horizontal, 6)
          .padding(.vertical, 2)
          .background(
            talk.pacingMode == .rollover ? Color.teal.opacity(0.18) : Color.indigo.opacity(0.18),
            in: Capsule()
          )
          .foregroundStyle(talk.pacingMode == .rollover ? .teal : .indigo)
      }

      // Lightweight proportional part color bar (avoids GeometryReader inside List rows).
      Canvas { context, size in
        let total = max(1, talk.totalPlannedSeconds())
        let gap: CGFloat = 2
        let usableWidth = max(1, size.width - gap * CGFloat(max(0, talk.parts.count - 1)))
        var x: CGFloat = 0
        for part in talk.parts {
          let width = max(4, usableWidth * CGFloat(part.plannedSeconds) / CGFloat(total))
          let rect = CGRect(x: x, y: 0, width: min(width, max(0, size.width - x)), height: size.height)
          let path = Path(roundedRect: rect, cornerRadius: 2)
          context.fill(path, with: .color(part.accent.color))
          x += width + gap
        }
      }
      .frame(height: 5)
    }
  }
}

private struct VerificationInfoSheet: View {
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      List {
        Section("Formally Verified Core (2 Modules)") {
          LabeledContent("Verifier", value: "LemmaSwift + Dafny 4.11")
          LabeledContent("Integer Model", value: "swiftChecked (64-bit safe)")
          LabeledContent("TalkTimerCore", value: "211 verified · opaque Unicode")
          LabeledContent("TalkTimerCodec", value: "282 verified · asciiNoCR")
          LabeledContent("Total Obligations", value: "493 verified · 0 audit findings")
        }
        Section("Proven Guarantees") {
          Text("• Reordering parts is a proven multiset permutation that strictly conserves total talk duration.")
          Text("• Generic EditHistory<TalkPlan> obeys exact undo/redo inverse laws.")
          Text("• Every second is conserved across tick, pause, resume, advance, and accidental-tap rewind.")
          Text("• Adaptive rollover conserves the total talk budget; projected finish time is monotone and >= elapsed.")
          Text("• Edge-triggered latches guarantee wrap-up and overtime alerts fire at most once per part.")
          Text("• OutlineCodec format/parse round-trips identically for all 1...14,400s durations and clean outline lines.")
        }
        .font(.subheadline)
      }
      .navigationTitle("Verified by LemmaSwift")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done") { dismiss() }
        }
      }
    }
  }
}
