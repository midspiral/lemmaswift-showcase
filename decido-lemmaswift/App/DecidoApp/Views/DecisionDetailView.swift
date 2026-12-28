import DecisionCore
import SwiftUI

private enum DetailTab: String, CaseIterable {
  case optionA
  case optionB
  case insights
}

private enum FactorFilter: String, CaseIterable {
  case all = "All"
  case pros = "Pros"
  case cons = "Cons"
  case critical = "Must / Blocker"
}

private struct EditingFactorItem: Identifiable {
  let id: UUID
  let side: OptionSide
  let index: Int
  let factor: DecisionFactor
}

/// Primary workspace for comparing two options, editing mixed pros & cons,
/// and exploring live balance and "What Would Flip It?" insights.
struct DecisionDetailView: View {
  let decisionId: UUID

  @Environment(DecisionStore.self) private var store
  @State private var selectedTab: DetailTab = .optionA
  @State private var filter: FactorFilter = .all

  // Quick-add composer state
  @State private var quickText: String = ""
  @State private var quickKind: FactorKind = .pro
  @State private var quickImportance: Importance = .medium

  // Sheets
  @State private var showingAddSheetForSide: OptionSide?
  @State private var editingFactor: EditingFactorItem?
  @State private var showingEditMetadata = false

  var body: some View {
    if let record = store.record(for: decisionId) {
      let decision = record.decision
      let report = SensitivityAnalyzer.analyze(decision)
      let comparison = report.baseline

      VStack(spacing: 0) {
        // Persistent live verdict & balance meter header
        VStack(spacing: 10) {
          BalanceMeterView(decision: decision, comparison: comparison)

          // 3-tab switcher: Option A | Option B | Insights
          Picker("Section", selection: $selectedTab) {
            Text("\(decision.optionA.name) (\(DecidoTheme.signedScoreText(comparison.tallyA.netScore)))")
              .tag(DetailTab.optionA)
            Text("\(decision.optionB.name) (\(DecidoTheme.signedScoreText(comparison.tallyB.netScore)))")
              .tag(DetailTab.optionB)
            Text("Insights")
              .tag(DetailTab.insights)
          }
          .pickerStyle(.segmented)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(Color(.systemGroupedBackground))

        switch selectedTab {
        case .optionA:
          optionFactorsView(decision: decision, side: .optionA, tally: comparison.tallyA)
        case .optionB:
          optionFactorsView(decision: decision, side: .optionB, tally: comparison.tallyB)
        case .insights:
          InsightsView(decision: decision, report: report) { side, index in
            withAnimation {
              store.removeFactor(at: index, from: side, in: decision.id)
            }
          }
        }
      }
      .navigationTitle(decision.title)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItemGroup(placement: .topBarTrailing) {
          Button {
            withAnimation { store.undo(id: decision.id) }
          } label: {
            Image(systemName: "arrow.uturn.backward")
          }
          .disabled(!store.canUndo(decision.id))
          .accessibilityLabel("Undo")

          Button {
            withAnimation { store.redo(id: decision.id) }
          } label: {
            Image(systemName: "arrow.uturn.forward")
          }
          .disabled(!store.canRedo(decision.id))
          .accessibilityLabel("Redo")

          Menu {
            Button {
              showingEditMetadata = true
            } label: {
              Label("Edit Decision & Option Names", systemImage: "pencil")
            }

            Button {
              withAnimation { store.swapOptions(in: decision.id) }
            } label: {
              Label("Swap Option A & Option B", systemImage: "arrow.left.arrow.right")
            }
          } label: {
            Image(systemName: "ellipsis.circle")
          }
          .accessibilityLabel("More Actions")
        }
      }
      .sheet(item: Binding(
        get: { showingAddSheetForSide.map { SideSheetBox(side: $0) } },
        set: { showingAddSheetForSide = $0?.side }
      )) { box in
        FactorEditorSheet(
          optionName: decision.option(for: box.side).name
        ) { text, notes, kind, importance in
          store.appendFactor(
            text: text,
            notes: notes,
            kind: kind,
            importance: importance,
            to: box.side,
            in: decision.id
          )
        }
      }
      .sheet(item: $editingFactor) { item in
        FactorEditorSheet(
          optionName: decision.option(for: item.side).name,
          existingFactor: item.factor
        ) { text, notes, kind, importance in
          let updated = DecisionFactor(
            id: item.factor.id,
            text: text.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            kind: kind,
            importance: importance
          )
          store.updateFactor(at: item.index, on: item.side, with: updated, in: decision.id)
        }
      }
      .sheet(isPresented: $showingEditMetadata) {
        NewDecisionSheet(editingDecision: decision) { title, question, aName, aSub, bName, bSub in
          store.updateMetadata(
            id: decision.id,
            title: title,
            question: question,
            optionAName: aName,
            optionASubtitle: aSub,
            optionBName: bName,
            optionBSubtitle: bSub
          )
        }
      }
    } else {
      ContentUnavailableView("Decision Not Found", systemImage: "questionmark.folder")
    }
  }

  // MARK: - Option Mixed Pros & Cons List

  @ViewBuilder
  private func optionFactorsView(
    decision: Decision,
    side: OptionSide,
    tally: OptionTally
  ) -> some View {
    let option = decision.option(for: side)
    let indexedFactors = Array(option.factors.enumerated()).filter { _, factor in
      switch filter {
      case .all: return true
      case .pros: return factor.kind == .pro
      case .cons: return factor.kind == .con
      case .critical: return factor.isMustHave || factor.isDealBreakerVeto
      }
    }

    List {
      // Quick inline add composer
      Section {
        quickAddComposer(for: side, optionName: option.name, decisionId: decision.id)
      } header: {
        HStack {
          VStack(alignment: .leading, spacing: 2) {
            Text(option.name)
              .font(.subheadline.weight(.semibold))
              .foregroundStyle(DecidoTheme.color(for: side))
            if !option.subtitle.isEmpty {
              Text(option.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
          }
          Spacer()
          HStack(spacing: 8) {
            Text("+\(tally.proPoints)")
              .font(.caption.monospacedDigit().weight(.bold))
              .foregroundStyle(DecidoTheme.pro)
            Text("−\(tally.conPoints)")
              .font(.caption.monospacedDigit().weight(.bold))
              .foregroundStyle(DecidoTheme.con)
          }
        }
        .textCase(nil)
      }

      // Filter pills + mixed pros & cons list
      Section {
        if option.factors.isEmpty {
          VStack(spacing: 10) {
            Image(systemName: "list.bullet.rectangle")
              .font(.title2)
              .foregroundStyle(.secondary)
            Text("No pros or cons yet for \(option.name)")
              .font(.subheadline.weight(.medium))
            Text("Use the quick-add box above or tap Add Detailed Factor to start weighing.")
              .font(.caption)
              .foregroundStyle(.secondary)
              .multilineTextAlignment(.center)
            Button {
              showingAddSheetForSide = side
            } label: {
              Label("Add Detailed Factor", systemImage: "plus.circle.fill")
            }
            .buttonStyle(.borderedProminent)
            .tint(DecidoTheme.color(for: side))
            .padding(.top, 4)
          }
          .frame(maxWidth: .infinity)
          .padding(.vertical, 20)
        } else if indexedFactors.isEmpty {
          Text("No factors match the \"\(filter.rawValue)\" filter.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.vertical, 12)
        } else {
          ForEach(indexedFactors, id: \.element.id) { originalIndex, factor in
            FactorRowView(
              factor: factor,
              onToggleKind: {
                withAnimation {
                  store.toggleKind(at: originalIndex, on: side, in: decision.id)
                }
              },
              onSelectImportance: { tier in
                withAnimation {
                  store.setImportance(at: originalIndex, on: side, to: tier, in: decision.id)
                }
              },
              onTapEdit: {
                editingFactor = EditingFactorItem(
                  id: factor.id,
                  side: side,
                  index: originalIndex,
                  factor: factor
                )
              }
            )
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
              Button(role: .destructive) {
                withAnimation {
                  store.removeFactor(at: originalIndex, from: side, in: decision.id)
                }
              } label: {
                Label("Delete", systemImage: "trash")
              }
            }
          }
          .onMove { source, destination in
            // Only reorder directly when viewing the unfiltered list so indices match 1:1.
            guard filter == .all, let fromIndex = source.first else { return }
            let targetIndex = destination > fromIndex ? destination - 1 : destination
            store.moveFactor(from: fromIndex, to: targetIndex, on: side, in: decision.id)
          }
        }
      } header: {
        HStack {
          Text("Pros & Cons (\(option.factors.count))")
          Spacer()
          Menu {
            ForEach(FactorFilter.allCases, id: \.self) { f in
              Button {
                filter = f
              } label: {
                if filter == f {
                  Label(f.rawValue, systemImage: "checkmark")
                } else {
                  Text(f.rawValue)
                }
              }
            }
          } label: {
            Label(filter.rawValue, systemImage: "line.3.horizontal.decrease.circle")
              .font(.caption.weight(.medium))
          }
          Button {
            showingAddSheetForSide = side
          } label: {
            Image(systemName: "plus.circle.fill")
              .font(.subheadline)
          }
          .accessibilityLabel("Add detailed factor")
        }
      } footer: {
        if filter == .all && option.factors.count > 1 {
          Text("Tip: Tap + / − to flip Pro ↔ Con, tap the importance pill to re-weight, or drag rows to reorder.")
        }
      }
    }
    .listStyle(.insetGrouped)
  }

  // MARK: - Inline Quick-Add Composer

  private func quickAddComposer(
    for side: OptionSide,
    optionName: String,
    decisionId: UUID
  ) -> some View {
    VStack(spacing: 10) {
      HStack(spacing: 10) {
        Button {
          let temp = DecisionFactor(id: UUID(), text: "", kind: quickKind, importance: quickImportance)
            .toggledKind()
          quickKind = temp.kind
          quickImportance = temp.importance
        } label: {
          ZStack {
            Circle()
              .fill(DecidoTheme.color(for: quickKind).opacity(0.16))
              .frame(width: 32, height: 32)
            Image(systemName: quickKind == .pro ? "plus" : "minus")
              .font(.system(size: 13, weight: .bold))
              .foregroundStyle(DecidoTheme.color(for: quickKind))
          }
        }
        .buttonStyle(.plain)

        TextField(
          quickKind == .pro ? "Add a pro for \(optionName)..." : "Add a con for \(optionName)...",
          text: $quickText
        )
        .submitLabel(.done)
        .onSubmit {
          submitQuickAdd(to: side, decisionId: decisionId)
        }

        Button {
          submitQuickAdd(to: side, decisionId: decisionId)
        } label: {
          Image(systemName: "arrow.up.circle.fill")
            .font(.title3)
            .foregroundStyle(
              quickText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? Color.secondary.opacity(0.4)
                : DecidoTheme.color(for: side)
            )
        }
        .buttonStyle(.plain)
        .disabled(quickText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }

      // 5-tier importance strip ordered: Deal Breaker • Low • Medium • High • Must
      HStack(spacing: 5) {
        ForEach(Importance.allCases, id: \.self) { tier in
          let selected = quickImportance == tier
          let tint = DecidoTheme.color(for: tier)
          Button {
            let updated = DecisionFactor(id: UUID(), text: "", kind: quickKind, importance: quickImportance)
              .withImportance(tier)
            quickKind = updated.kind
            quickImportance = updated.importance
          } label: {
            Text(quickTierLabel(tier))
              .font(.caption2.weight(.semibold))
              .lineLimit(1)
              .minimumScaleFactor(0.75)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 6)
              .background(
                selected ? tint.opacity(0.18) : Color(.tertiarySystemFill),
                in: Capsule()
              )
              .overlay(
                Capsule()
                  .strokeBorder(selected ? tint : .clear, lineWidth: 1.2)
              )
              .foregroundStyle(selected ? tint : .secondary)
          }
          .buttonStyle(.plain)
        }
      }
    }
    .padding(.vertical, 4)
  }

  private func submitQuickAdd(to side: OptionSide, decisionId: UUID) {
    let trimmed = quickText.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    withAnimation {
      store.appendFactor(
        text: trimmed,
        kind: quickKind,
        importance: quickImportance,
        to: side,
        in: decisionId
      )
    }
    quickText = ""
  }

  private func quickTierLabel(_ tier: Importance) -> String {
    switch tier {
    case .dealBreaker: return "Blocker"
    case .low: return "Low"
    case .medium: return "Med"
    case .high: return "High"
    case .must: return "Must"
    }
  }
}

private struct SideSheetBox: Identifiable {
  let side: OptionSide
  var id: OptionSide { side }
}
