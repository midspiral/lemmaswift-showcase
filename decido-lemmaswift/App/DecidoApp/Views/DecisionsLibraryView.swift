import DecisionCore
import SwiftUI

/// Multi-decision library home screen for Decido.
struct DecisionsLibraryView: View {
  @Environment(DecisionStore.self) private var store
  @State private var showingNewDecision = false
  @State private var navigationPath: [UUID] = []

  var body: some View {
    NavigationStack(path: $navigationPath) {
      Group {
        if store.records.isEmpty {
          ContentUnavailableView {
            Label("No Decisions Yet", systemImage: "scalemass")
          } description: {
            Text("Weigh two options side by side with mixed pros, cons, Must-haves, and Deal Breakers.")
          } actions: {
            Button("New Decision") {
              showingNewDecision = true
            }
            .buttonStyle(.borderedProminent)
          }
        } else {
          List {
            ForEach(store.records) { record in
              NavigationLink(value: record.id) {
                DecisionLibraryCard(record: record)
              }
              .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
              .listRowBackground(Color.clear)
              .listRowSeparator(.hidden)
              .contextMenu {
                Button {
                  store.duplicateDecision(id: record.id)
                } label: {
                  Label("Duplicate", systemImage: "doc.on.doc")
                }
                Button(role: .destructive) {
                  store.deleteDecision(id: record.id)
                } label: {
                  Label("Delete", systemImage: "trash")
                }
              }
            }
            .onDelete { offsets in
              store.deleteDecisions(at: offsets)
            }
          }
          .listStyle(.plain)
          .background(Color(.systemGroupedBackground))
        }
      }
      .navigationTitle("Decido")
      .navigationDestination(for: UUID.self) { id in
        DecisionDetailView(decisionId: id)
      }
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Menu {
            Button {
              let rec = store.addPreset(DecisionPresets.careerMove())
              navigationPath.append(rec.id)
            } label: {
              Label("Career Move Example", systemImage: "briefcase")
            }
            Button {
              let rec = store.addPreset(DecisionPresets.apartmentChoice())
              navigationPath.append(rec.id)
            } label: {
              Label("Apartment Choice Example", systemImage: "building.2")
            }
          } label: {
            Label("Templates", systemImage: "sparkles")
          }
        }
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            showingNewDecision = true
          } label: {
            Image(systemName: "plus.circle.fill")
              .font(.title3)
          }
          .accessibilityLabel("New Decision")
        }
      }
      .sheet(isPresented: $showingNewDecision) {
        NewDecisionSheet { title, question, aName, aSub, bName, bSub in
          let created = store.createDecision(
            title: title,
            question: question,
            optionAName: aName,
            optionASubtitle: aSub,
            optionBName: bName,
            optionBSubtitle: bSub
          )
          navigationPath.append(created.id)
        }
      }
      .alert("Decido", isPresented: Binding(
        get: { store.lastErrorMessage != nil },
        set: { if !$0 { store.lastErrorMessage = nil } }
      )) {
        Button("OK", role: .cancel) {}
      } message: {
        Text(store.lastErrorMessage ?? "")
      }
    }
  }
}

private struct DecisionLibraryCard: View {
  let record: DecisionRecord

  var body: some View {
    let decision = record.decision
    let comparison = ScoringEngine.evaluateDecision(decision)
    let totalFactors = decision.optionA.factors.count + decision.optionB.factors.count

    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .firstTextBaseline) {
        Text(decision.title)
          .font(.headline)
          .foregroundStyle(.primary)
          .lineLimit(1)
        Spacer()
        Text("\(totalFactors) \(totalFactors == 1 ? "factor" : "factors")")
          .font(.caption.monospacedDigit())
          .foregroundStyle(.secondary)
      }

      if !decision.question.isEmpty {
        Text(decision.question)
          .font(.caption)
          .foregroundStyle(.secondary)
          .lineLimit(2)
      }

      BalanceMeterView(decision: decision, comparison: comparison, compact: true)
    }
    .padding(14)
    .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 18))
    .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
  }
}
