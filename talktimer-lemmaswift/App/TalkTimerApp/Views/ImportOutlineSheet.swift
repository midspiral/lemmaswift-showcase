import SwiftUI
import TalkTimerCodec
import TalkTimerCore

/// Sheet allowing speakers to paste a plain-text outline (`Title | M:SS` per line)
/// parsed by the formally verified `OutlineCodec`.
struct ImportOutlineSheet: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(TalkStore.self) private var store

  @State private var talkTitle = "My Talk"
  @State private var outlineText = """
  Hook | 0:45
  Problem | 2:30
  Live Demo | 4:00
  Takeaways | 1:30
  """
  @State private var errorMessage: String?

  var body: some View {
    NavigationStack {
      Form {
        Section("Talk Title") {
          TextField("Talk Title", text: $talkTitle)
        }

        Section {
          TextEditor(text: $outlineText)
            .font(.system(.body, design: .monospaced))
            .frame(minHeight: 160)
        } header: {
          Text("Parts (`Title | M:SS` per line)")
        } footer: {
          Text("Parsed by the formally verified TalkTimerCodec (`asciiNoCR` + `swiftChecked`). Supports `M:SS` or plain seconds.")
        }

        if let errorMessage {
          Section {
            Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
              .foregroundStyle(.red)
              .font(.subheadline)
          }
        }
      }
      .navigationTitle("Import Outline")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Create Talk") {
            switch store.importOutline(title: talkTitle, outlineText: outlineText) {
            case .success:
              dismiss()
            case .failure(let error):
              errorMessage = error.message
            }
          }
          .fontWeight(.semibold)
        }
      }
    }
  }
}
