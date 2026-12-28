import DecisionCore
import SwiftUI

/// Sheet for creating or editing a pro/con factor with the 5-tier importance selector.
struct FactorEditorSheet: View {
  let optionName: String
  let existingFactor: DecisionFactor?
  let onSave: (String, String, FactorKind, Importance) -> Void

  @Environment(\.dismiss) private var dismiss
  @State private var text: String
  @State private var notes: String
  @State private var kind: FactorKind
  @State private var importance: Importance

  init(
    optionName: String,
    existingFactor: DecisionFactor? = nil,
    defaultKind: FactorKind = .pro,
    defaultImportance: Importance = .medium,
    onSave: @escaping (String, String, FactorKind, Importance) -> Void
  ) {
    self.optionName = optionName
    self.existingFactor = existingFactor
    self.onSave = onSave
    _text = State(initialValue: existingFactor?.text ?? "")
    _notes = State(initialValue: existingFactor?.notes ?? "")
    _kind = State(initialValue: existingFactor?.kind ?? defaultKind)
    _importance = State(initialValue: existingFactor?.importance ?? defaultImportance)
  }

  private var canSave: Bool {
    !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("What's the pro or con?", text: $text, axis: .vertical)
            .lineLimit(1 ... 3)
          TextField("Optional context or note", text: $notes, axis: .vertical)
            .lineLimit(1 ... 4)
            .foregroundStyle(.secondary)
        } header: {
          Text("Factor for \(optionName)")
        }

        Section("Type") {
          Picker("Type", selection: Binding(
            get: { kind },
            set: { newKind in
              let temp = DecisionFactor(
                id: existingFactor?.id ?? UUID(),
                text: text,
                notes: notes,
                kind: kind,
                importance: importance
              )
              if newKind != kind {
                let flipped = temp.toggledKind()
                kind = flipped.kind
                importance = flipped.importance
              }
            }
          )) {
            Label("Pro", systemImage: "plus.circle.fill").tag(FactorKind.pro)
            Label("Con", systemImage: "minus.circle.fill").tag(FactorKind.con)
          }
          .pickerStyle(.segmented)
        }

        Section {
          VStack(spacing: 10) {
            HStack(spacing: 6) {
              ForEach(Importance.allCases, id: \.self) { tier in
                let isSelected = importance == tier
                let tint = DecidoTheme.color(for: tier)
                Button {
                  selectTier(tier)
                } label: {
                  VStack(spacing: 4) {
                    Image(systemName: DecidoTheme.symbol(for: tier))
                      .font(.subheadline)
                    Text(shortPillLabel(tier))
                      .font(.caption2.weight(.semibold))
                      .lineLimit(1)
                      .minimumScaleFactor(0.75)
                  }
                  .frame(maxWidth: .infinity)
                  .padding(.vertical, 10)
                  .background(
                    isSelected ? tint.opacity(0.18) : Color(.tertiarySystemFill),
                    in: RoundedRectangle(cornerRadius: 10)
                  )
                  .overlay(
                    RoundedRectangle(cornerRadius: 10)
                      .strokeBorder(isSelected ? tint : .clear, lineWidth: 1.5)
                  )
                  .foregroundStyle(isSelected ? tint : .primary)
                }
                .buttonStyle(.plain)
              }
            }

            Text(importance.explanation)
              .font(.caption)
              .foregroundStyle(.secondary)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
          .padding(.vertical, 4)
        } header: {
          Text("Importance")
        }
      }
      .navigationTitle(existingFactor == nil ? "Add Factor" : "Edit Factor")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button(existingFactor == nil ? "Add" : "Save") {
            onSave(text, notes, kind, importance)
            dismiss()
          }
          .fontWeight(.semibold)
          .disabled(!canSave)
        }
      }
    }
  }

  private func selectTier(_ tier: Importance) {
    let updated = DecisionFactor(
      id: existingFactor?.id ?? UUID(),
      text: text,
      notes: notes,
      kind: kind,
      importance: importance
    ).withImportance(tier)
    kind = updated.kind
    importance = updated.importance
  }

  private func shortPillLabel(_ tier: Importance) -> String {
    switch tier {
    case .dealBreaker: return "Blocker"
    case .low: return "Low"
    case .medium: return "Med"
    case .high: return "High"
    case .must: return "Must"
    }
  }
}
