import CRDTCore
import SwiftUI

struct DevicePaneView: View {
  let replica: Replica
  @Bindable var store: SyncSimulatorStore

  @State private var showingNewNote = false
  @State private var newNoteText = ""
  @State private var newNoteAuthor = ""
  @State private var editingNoteId: Int? = nil
  @State private var editDraftText = ""
  @State private var tagInputs: [Int: String] = [:]
  @State private var expandedInternals: Set<Int> = []

  private var library: SyncedLibrary { store.library(for: replica) }
  private var sortedNotes: [SyncedNote] {
    library.notes.values.sorted { $0.id < $1.id }
  }

  var body: some View {
    VStack(spacing: 0) {
      deviceHeader
      Divider().overlay(Color.white.opacity(0.08))
      ScrollView {
        LazyVStack(spacing: 12) {
          if sortedNotes.isEmpty {
            ContentUnavailableView(
              "No Notes Yet",
              systemImage: "doc.text",
              description: Text("Create a note offline or sync with a peer.")
            )
            .padding(.top, 24)
          } else {
            ForEach(sortedNotes, id: \.id) { note in
              noteCard(note)
            }
          }
        }
        .padding(14)
      }
    }
    .background(
      RoundedRectangle(cornerRadius: 16, style: .continuous)
        .fill(Color(nsColor: .controlBackgroundColor).opacity(0.55))
    )
    .overlay(
      RoundedRectangle(cornerRadius: 16, style: .continuous)
        .strokeBorder(
          store.isConverged
            ? Color.green.opacity(0.45)
            : replica.accent.opacity(store.isDeviceOnline(replica) ? 0.38 : 0.18),
          lineWidth: 1.2
        )
    )
    .sheet(isPresented: $showingNewNote) {
      newNoteSheet
    }
  }

  private var deviceHeader: some View {
    HStack(spacing: 10) {
      ZStack {
        Circle()
          .fill(replica.accent.opacity(0.18))
          .frame(width: 34, height: 34)
        Image(systemName: replica.icon)
          .font(.system(size: 15, weight: .semibold))
          .foregroundStyle(replica.accent)
      }

      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 6) {
          Text(replica.name)
            .font(.headline)
          Text("r=\(replica.rawValue)")
            .font(.caption2.monospaced())
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Capsule().fill(replica.accent.opacity(0.16)))
            .foregroundStyle(replica.accent)
        }
        Text("Clock (t=\(library.clock.logical), r=\(library.clock.replicaId))")
          .font(.caption.monospaced())
          .foregroundStyle(.secondary)
      }

      Spacer()

      Button {
        store.toggleDeviceOnline(replica)
      } label: {
        Label(
          store.isDeviceOnline(replica) ? "Online" : "Offline",
          systemImage: store.isDeviceOnline(replica) ? "wifi" : "airplane"
        )
        .font(.caption.weight(.medium))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
          Capsule().fill(
            store.isDeviceOnline(replica)
              ? Color.green.opacity(0.15)
              : Color.orange.opacity(0.18)
          )
        )
        .foregroundStyle(store.isDeviceOnline(replica) ? .green : .orange)
      }
      .buttonStyle(.plain)

      Button {
        newNoteText = ""
        newNoteAuthor = replica.name
        showingNewNote = true
      } label: {
        Image(systemName: "plus.circle.fill")
          .font(.title3)
          .foregroundStyle(replica.accent)
      }
      .buttonStyle(.plain)
      .help("Create note on \(replica.name)")
    }
    .padding(14)
  }

  @ViewBuilder
  private func noteCard(_ note: SyncedNote) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .firstTextBaseline) {
        Text("Note #\(note.id)")
          .font(.caption.weight(.semibold).monospaced())
          .foregroundStyle(replica.accent)
        Text("· \(note.author.value)")
          .font(.caption)
          .foregroundStyle(.secondary)
        Spacer()
        Text("LWW (t=\(note.text.timestamp.logical), r=\(note.text.timestamp.replicaId))")
          .font(.caption2.monospaced())
          .foregroundStyle(.secondary)
          .padding(.horizontal, 6)
          .padding(.vertical, 2)
          .background(Capsule().fill(Color.primary.opacity(0.06)))
      }

      if editingNoteId == note.id {
        VStack(alignment: .trailing, spacing: 6) {
          TextField("Note text", text: $editDraftText, axis: .vertical)
            .textFieldStyle(.roundedBorder)
            .lineLimit(2...4)
          HStack(spacing: 8) {
            Button("Cancel") { editingNoteId = nil }
              .buttonStyle(.bordered)
              .controlSize(.small)
            Button("Save Edit") {
              store.editText(on: replica, noteId: note.id, newText: editDraftText)
              editingNoteId = nil
            }
            .buttonStyle(.borderedProminent)
            .tint(replica.accent)
            .controlSize(.small)
          }
        }
      } else {
        HStack(alignment: .top, spacing: 8) {
          Text(note.text.value)
            .font(.body)
            .fixedSize(horizontal: false, vertical: true)
          Spacer(minLength: 4)
          Button {
            editDraftText = note.text.value
            editingNoteId = note.id
          } label: {
            Image(systemName: "pencil")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
          .buttonStyle(.plain)
          .help("Edit text (mints new Lamport timestamp)")
        }
      }

      // OR-Set Tags
      VStack(alignment: .leading, spacing: 6) {
        HStack(spacing: 6) {
          Text("OR-Set Tags")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
          Spacer()
          Button {
            if expandedInternals.contains(note.id) {
              expandedInternals.remove(note.id)
            } else {
              expandedInternals.insert(note.id)
            }
          } label: {
            Text(expandedInternals.contains(note.id) ? "Hide Internals" : "Inspect Tags/Tombstones")
              .font(.caption2)
              .foregroundStyle(replica.accent)
          }
          .buttonStyle(.plain)
        }

        let active = note.tags.activeElements
        if active.isEmpty {
          Text("No active tags")
            .font(.caption2)
            .foregroundStyle(.tertiary)
        } else {
          FlowTagLayout(spacing: 6) {
            ForEach(active, id: \.self) { tag in
              HStack(spacing: 4) {
                Text("#\(tag)")
                  .font(.caption.weight(.medium))
                Button {
                  store.removeTag(on: replica, noteId: note.id, tag: tag)
                } label: {
                  Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .bold))
                }
                .buttonStyle(.plain)
              }
              .padding(.horizontal, 8)
              .padding(.vertical, 3)
              .background(Capsule().fill(replica.accent.opacity(0.15)))
              .foregroundStyle(replica.accent)
            }
          }
        }

        HStack(spacing: 6) {
          TextField("Add tag (e.g. draft, café, ⚡)", text: Binding(
            get: { tagInputs[note.id] ?? "" },
            set: { tagInputs[note.id] = $0 }
          ))
          .textFieldStyle(.roundedBorder)
          .controlSize(.small)
          .onSubmit {
            let val = tagInputs[note.id] ?? ""
            store.addTag(on: replica, noteId: note.id, tag: val)
            tagInputs[note.id] = ""
          }
          Button("Add") {
            let val = tagInputs[note.id] ?? ""
            store.addTag(on: replica, noteId: note.id, tag: val)
            tagInputs[note.id] = ""
          }
          .buttonStyle(.bordered)
          .controlSize(.small)
        }

        if expandedInternals.contains(note.id) {
          VStack(alignment: .leading, spacing: 4) {
            Text("entries (\(note.tags.entries.count)) · tombstones (\(note.tags.tombstones.count))")
              .font(.caption2.weight(.semibold).monospaced())
              .foregroundStyle(.secondary)
            ForEach(note.tags.entries.keys.sorted(), id: \.self) { key in
              let tags = note.tags.entries[key] ?? []
              let live = tags.subtracting(note.tags.tombstones)
              let summary = tags.sorted { $0.isBefore($1) }
                .map { t in
                  let dead = note.tags.tombstones.contains(t)
                  return dead ? "✕(\(t.logical),\(t.replicaId))" : "✓(\(t.logical),\(t.replicaId))"
                }
                .joined(separator: " ")
              Text("  \"\(key)\" [\(live.isEmpty ? "removed" : "live")]: \(summary)")
                .font(.caption2.monospaced())
                .foregroundStyle(live.isEmpty ? .secondary : .primary)
            }
          }
          .padding(8)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.05)))
        }
      }

      Divider().overlay(Color.primary.opacity(0.08))

      // G-Counter Views
      HStack(spacing: 8) {
        Label("\(note.views.totalViews) views", systemImage: "eye")
          .font(.caption.weight(.semibold))
        Spacer()
        HStack(spacing: 4) {
          ForEach(Replica.allCases) { r in
            let c = note.views.count(for: r.rawValue)
            Text("\(r.name.prefix(2)):\(c)")
              .font(.caption2.monospaced())
              .padding(.horizontal, 5)
              .padding(.vertical, 2)
              .background(Capsule().fill(r.accent.opacity(c > 0 ? 0.16 : 0.05)))
              .foregroundStyle(c > 0 ? r.accent : .secondary)
          }
        }
        Button("+1") {
          store.recordView(on: replica, noteId: note.id)
        }
        .buttonStyle(.bordered)
        .controlSize(.mini)
        .help("Increment G-Counter slot for \(replica.name)")
      }
    }
    .padding(12)
    .background(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .fill(Color(nsColor: .textBackgroundColor).opacity(0.75))
    )
    .overlay(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
    )
  }

  private var newNoteSheet: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("New Note on \(replica.name)")
        .font(.headline)
      TextField("Text", text: $newNoteText, axis: .vertical)
        .textFieldStyle(.roundedBorder)
        .lineLimit(3...5)
      TextField("Author", text: $newNoteAuthor)
        .textFieldStyle(.roundedBorder)
      HStack {
        Spacer()
        Button("Cancel") { showingNewNote = false }
          .keyboardShortcut(.cancelAction)
        Button("Create") {
          store.createNote(on: replica, text: newNoteText, author: newNoteAuthor)
          showingNewNote = false
        }
        .buttonStyle(.borderedProminent)
        .tint(replica.accent)
        .keyboardShortcut(.defaultAction)
        .disabled(newNoteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
    }
    .padding(20)
    .frame(width: 360)
  }
}

struct FlowTagLayout: Layout {
  var spacing: CGFloat = 6

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let maxWidth = proposal.width ?? .infinity
    var x: CGFloat = 0
    var y: CGFloat = 0
    var lineHeight: CGFloat = 0
    for view in subviews {
      let size = view.sizeThatFits(.unspecified)
      if x + size.width > maxWidth, x > 0 {
        x = 0
        y += lineHeight + spacing
        lineHeight = 0
      }
      lineHeight = max(lineHeight, size.height)
      x += size.width + spacing
    }
    return CGSize(width: min(maxWidth, x), height: y + lineHeight)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    var x = bounds.minX
    var y = bounds.minY
    var lineHeight: CGFloat = 0
    for view in subviews {
      let size = view.sizeThatFits(.unspecified)
      if x + size.width > bounds.maxX, x > bounds.minX {
        x = bounds.minX
        y += lineHeight + spacing
        lineHeight = 0
      }
      view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
      lineHeight = max(lineHeight, size.height)
      x += size.width + spacing
    }
  }
}
