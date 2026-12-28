import DecisionCore
import SwiftUI

/// Sheet for creating a new two-option decision or editing its title/option metadata.
struct NewDecisionSheet: View {
  let editingDecision: Decision?
  let onSave: (String, String, String, String, String, String) -> Void

  @Environment(\.dismiss) private var dismiss
  @State private var title: String
  @State private var question: String
  @State private var optionAName: String
  @State private var optionASubtitle: String
  @State private var optionBName: String
  @State private var optionBSubtitle: String

  init(
    editingDecision: Decision? = nil,
    onSave: @escaping (String, String, String, String, String, String) -> Void
  ) {
    self.editingDecision = editingDecision
    self.onSave = onSave
    _title = State(initialValue: editingDecision?.title ?? "")
    _question = State(initialValue: editingDecision?.question ?? "")
    _optionAName = State(initialValue: editingDecision?.optionA.name ?? "")
    _optionASubtitle = State(initialValue: editingDecision?.optionA.subtitle ?? "")
    _optionBName = State(initialValue: editingDecision?.optionB.name ?? "")
    _optionBSubtitle = State(initialValue: editingDecision?.optionB.subtitle ?? "")
  }

  private var canSave: Bool {
    !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  var body: some View {
    NavigationStack {
      Form {
        Section("Decision") {
          TextField("Decision title (e.g., Next Apartment)", text: $title)
          TextField("Guiding question (optional)", text: $question, axis: .vertical)
            .lineLimit(1 ... 3)
        }

        Section {
          TextField("Name (e.g., Downtown Loft)", text: $optionAName)
          TextField("Short subtitle (optional)", text: $optionASubtitle)
        } header: {
          Label("Option A", systemImage: "a.circle.fill")
            .foregroundStyle(DecidoTheme.optionA)
        }

        Section {
          TextField("Name (e.g., Parkside 2BR)", text: $optionBName)
          TextField("Short subtitle (optional)", text: $optionBSubtitle)
        } header: {
          Label("Option B", systemImage: "b.circle.fill")
            .foregroundStyle(DecidoTheme.optionB)
        }
      }
      .navigationTitle(editingDecision == nil ? "New Decision" : "Edit Decision")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button(editingDecision == nil ? "Create" : "Save") {
            onSave(title, question, optionAName, optionASubtitle, optionBName, optionBSubtitle)
            dismiss()
          }
          .fontWeight(.semibold)
          .disabled(!canSave)
        }
      }
    }
  }
}
