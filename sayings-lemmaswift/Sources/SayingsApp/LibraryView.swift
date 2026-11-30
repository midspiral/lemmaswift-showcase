import SwiftUI
import SayingsCore

struct LibraryView: View {
  @Bindable var store: SayingsStore
  let onCompose: () -> Void
  let onEdit: (Saying) -> Void

  @State private var searchText = ""
  @State private var selectedTag: String?
  @State private var showArchived = false

  var body: some View {
    let items = store.filteredSayings(
      searchText: searchText,
      selectedTag: selectedTag,
      showArchived: showArchived
    )

    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 14) {
          if !store.allTags.isEmpty {
            tagFilterBar
          }

          HStack {
            Text("\(items.count) \(items.count == 1 ? "saying" : "sayings")")
              .font(.caption.weight(.semibold))
              .foregroundStyle(.secondary)
            Spacer()
            Toggle("Show Archived", isOn: $showArchived)
              .toggleStyle(.switch)
              .controlSize(.mini)
              .font(.caption)
          }
          .padding(.horizontal, 2)

          if items.isEmpty {
            CardSurface {
              VStack(alignment: .leading, spacing: 8) {
                Text("No matching sayings")
                  .font(.headline)
                Text("Tap + to record a saying worth remembering, or clear your active filter.")
                  .font(.subheadline)
                  .foregroundStyle(.secondary)
              }
            }
          } else {
            LazyVStack(spacing: 12) {
              ForEach(items) { saying in
                sayingCard(saying)
              }
            }
          }
        }
        .padding(18)
      }
      .background(SayingsTheme.canvasBackground)
      .searchable(text: $searchText, prompt: "Search sayings, authors, tags")
      .navigationTitle("Library")
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button {
            onCompose()
          } label: {
            Label("Record Saying", systemImage: "plus")
          }
        }
      }
    }
  }

  private var tagFilterBar: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 8) {
        Button {
          selectedTag = nil
        } label: {
          Text("All")
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(selectedTag == nil ? SayingsTheme.accent : .primary.opacity(0.08)))
            .foregroundStyle(selectedTag == nil ? .white : .primary)
        }
        .buttonStyle(.plain)

        ForEach(store.allTags, id: \.self) { tag in
          Button {
            selectedTag = (selectedTag == tag) ? nil : tag
          } label: {
            TagPill(tag: tag, selected: selectedTag == tag)
          }
          .buttonStyle(.plain)
        }
      }
    }
  }

  private func sayingCard(_ saying: Saying) -> some View {
    CardSurface {
      VStack(alignment: .leading, spacing: 10) {
        HStack(alignment: .top) {
          Text(saying.text)
            .font(.system(.body, design: .serif))
            .lineSpacing(3)
            .foregroundStyle(saying.archived ? .secondary : .primary)
          Spacer(minLength: 8)
          if saying.archived {
            Text("Archived")
              .font(.caption2.weight(.semibold))
              .padding(.horizontal, 8)
              .padding(.vertical, 3)
              .background(Capsule().fill(.secondary.opacity(0.16)))
              .foregroundStyle(.secondary)
          }
        }

        HStack {
          if !saying.author.isEmpty {
            Text("— \(saying.author)")
              .font(.caption.italic())
              .foregroundStyle(.secondary)
          }
          Spacer()
          Label("\(saying.shownCount)×", systemImage: "eye")
            .font(.caption2.monospacedDigit())
            .foregroundStyle(.secondary)
        }

        HStack(spacing: 6) {
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
              ForEach(Array(saying.tags).sorted(), id: \.self) { tag in
                TagPill(tag: tag)
              }
            }
          }

          Button {
            onEdit(saying)
          } label: {
            Image(systemName: "pencil")
          }
          .buttonStyle(.borderless)
          .help("Edit saying")

          Button {
            withAnimation { store.send(.toggleArchive(id: saying.id)) }
          } label: {
            Image(systemName: saying.archived ? "tray.and.arrow.up" : "archivebox")
          }
          .buttonStyle(.borderless)
          .help(saying.archived ? "Unarchive" : "Archive")

          Button(role: .destructive) {
            withAnimation { store.send(.deleteSaying(id: saying.id)) }
          } label: {
            Image(systemName: "trash")
          }
          .buttonStyle(.borderless)
          .help("Delete saying")
        }
      }
    }
  }
}

struct SayingEditorSheet: View {
  let existing: Saying?
  let suggestedTags: [String]
  let onSave: (String, String, Set<String>) -> Void
  let onCancel: () -> Void

  @State private var text: String
  @State private var author: String
  @State private var selectedTags: Set<String>
  @State private var newTagInput = ""

  init(
    existing: Saying?,
    suggestedTags: [String],
    onSave: @escaping (String, String, Set<String>) -> Void,
    onCancel: @escaping () -> Void
  ) {
    self.existing = existing
    self.suggestedTags = suggestedTags
    self.onSave = onSave
    self.onCancel = onCancel
    _text = State(initialValue: existing?.text ?? "")
    _author = State(initialValue: existing?.author ?? "")
    _selectedTags = State(initialValue: existing?.tags ?? [])
  }

  private var canSave: Bool {
    !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  var body: some View {
    NavigationStack {
      Form {
        Section("Saying") {
          TextEditor(text: $text)
            .font(.system(.body, design: .serif))
            .frame(minHeight: 88)
          TextField("Attribution / Author (optional)", text: $author)
        }

        Section("Tags") {
          HStack {
            TextField("Add tag (e.g. stoic, craft, ✨)", text: $newTagInput)
              .onSubmit { addCustomTag() }
            Button("Add") { addCustomTag() }
              .disabled(newTagInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
          }

          let allChoices = Array(Set(suggestedTags).union(selectedTags)).sorted()
          if !allChoices.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
              HStack(spacing: 6) {
                ForEach(allChoices, id: \.self) { tag in
                  Button {
                    if selectedTags.contains(tag) {
                      selectedTags.remove(tag)
                    } else {
                      selectedTags.insert(tag)
                    }
                  } label: {
                    TagPill(tag: tag, selected: selectedTags.contains(tag))
                  }
                  .buttonStyle(.plain)
                }
              }
              .padding(.vertical, 4)
            }
          }
        }

        if canSave {
          Section("Preview") {
            VStack(alignment: .leading, spacing: 6) {
              Text(text.trimmingCharacters(in: .whitespacesAndNewlines))
                .font(.system(.title3, design: .serif))
              if !author.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("— \(author.trimmingCharacters(in: .whitespacesAndNewlines))")
                  .font(.caption.italic())
                  .foregroundStyle(.secondary)
              }
            }
            .padding(.vertical, 4)
          }
        }
      }
      .formStyle(.grouped)
      .navigationTitle(existing == nil ? "Record Saying" : "Edit Saying")
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { onCancel() }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") {
            addCustomTag()
            onSave(text, author, selectedTags)
          }
          .disabled(!canSave)
        }
      }
    }
    .frame(minWidth: 420, minHeight: 420)
  }

  private func addCustomTag() {
    let parts = newTagInput
      .split(separator: ",")
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
      .filter { !$0.isEmpty }
    for part in parts {
      selectedTags.insert(part)
    }
    newTagInput = ""
  }
}
