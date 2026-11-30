import SwiftUI
import SATCore

@main
struct SATLabApp: App {
  var body: some Scene {
    WindowGroup("SATLab — Verified DPLL SAT Solver") {
      SATLabView()
        .frame(minWidth: 920, minHeight: 620)
    }
  }
}

struct SATPreset: Identifiable {
  let id: String
  let name: String
  let description: String
  let clauses: [[Literal]]
}

struct TraceStep: Identifiable {
  let id = UUID()
  let kind: String
  let detail: String
  let assignment: [Int: Bool]
}

struct SATLabView: View {
  private static func pos(_ v: Int) -> Literal { Literal(variable: v, positive: true) }
  private static func neg(_ v: Int) -> Literal { Literal(variable: v, positive: false) }

  private let presets: [SATPreset] = {
    func p(_ i: Int, _ h: Int) -> Int { i * 2 + h + 1 }
    return [
      SATPreset(
        id: "chain",
        name: "Unit Propagation Chain",
        description: "4 variables resolved purely by unit propagation",
        clauses: [
          [pos(1)],
          [neg(1), pos(2)],
          [neg(2), pos(3)],
          [neg(3), neg(4)],
        ]
      ),
      SATPreset(
        id: "3sat",
        name: "3-SAT Benchmark (6 vars)",
        description: "8 clauses requiring decision branching + unit propagation",
        clauses: [
          [pos(1), pos(2), neg(3)],
          [neg(1), pos(3), pos(4)],
          [neg(2), neg(4), pos(5)],
          [pos(1), neg(5), pos(6)],
          [neg(3), neg(5), neg(6)],
          [pos(2), pos(4), pos(6)],
          [neg(1), neg(2), pos(3)],
          [pos(3), neg(4), neg(6)],
        ]
      ),
      SATPreset(
        id: "php32",
        name: "Pigeonhole PHP(3, 2) — UNSAT",
        description: "3 pigeons into 2 holes: mathematically impossible",
        clauses: [
          [pos(p(0, 0)), pos(p(0, 1))],
          [pos(p(1, 0)), pos(p(1, 1))],
          [pos(p(2, 0)), pos(p(2, 1))],
          [neg(p(0, 0)), neg(p(1, 0))],
          [neg(p(0, 0)), neg(p(2, 0))],
          [neg(p(1, 0)), neg(p(2, 0))],
          [neg(p(0, 1)), neg(p(1, 1))],
          [neg(p(0, 1)), neg(p(2, 1))],
          [neg(p(1, 1)), neg(p(2, 1))],
        ]
      ),
      SATPreset(
        id: "k3",
        name: "Triangle K3 2-Coloring — UNSAT",
        description: "No 2-coloring exists for an odd cycle",
        clauses: [
          [pos(1), pos(2)], [neg(1), neg(2)],
          [pos(2), pos(3)], [neg(2), neg(3)],
          [pos(1), pos(3)], [neg(1), neg(3)],
        ]
      ),
    ]
  }()

  @State private var selectedPresetID = "3sat"
  @State private var clauses: [[Literal]] = []
  @State private var currentAssignment: [Int: Bool] = [:]
  @State private var solvedResult: SatResult? = nil
  @State private var newClauseText = "1 -2 3"

  private var allVars: [Int] {
    let s = Set(clauses.flatMap { $0.map(\.variable) })
    return s.sorted()
  }

  private func loadPreset(_ preset: SATPreset) {
    selectedPresetID = preset.id
    clauses = preset.clauses
    currentAssignment = [:]
    solvedResult = solveSAT(clauses, fuel: 64)
  }

  private func stepUnitPropagation() {
    if let u = findUnitLiteral(clauses, 0, currentAssignment) {
      currentAssignment = assignVar(currentAssignment, u.variable, u.positive)
    }
  }

  private func formatLiteral(_ lit: Literal) -> String {
    lit.positive ? "x\(lit.variable)" : "¬x\(lit.variable)"
  }

  private func statusLabel(_ status: ClauseStatus) -> (String, Color) {
    switch status {
    case .satisfied: return ("SAT", .green)
    case .conflict: return ("CONFLICT", .red)
    case .unit(let u): return ("UNIT \(formatLiteral(u))", .orange)
    case .unresolved: return ("OPEN", .secondary)
    }
  }

  private func addCustomClause() {
    let tokens = newClauseText.split(whereSeparator: { $0.isWhitespace || $0 == "," })
    var lits: [Literal] = []
    for tok in tokens {
      if let n = Int(tok), n != 0 {
        lits.append(Literal(variable: abs(n), positive: n > 0))
      }
    }
    guard !lits.isEmpty else { return }
    clauses.append(lits)
    currentAssignment = [:]
    solvedResult = solveSAT(clauses, fuel: 64)
  }

  var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 14) {
        Text("Verified SATLab")
          .font(.title2.bold())
        Text("DPLL Solver · Soundness & Completeness Proven")
          .font(.caption)
          .foregroundStyle(.secondary)

        Divider()
        Text("Benchmarks").font(.headline)
        ForEach(presets) { preset in
          Button {
            loadPreset(preset)
          } label: {
            VStack(alignment: .leading, spacing: 2) {
              Text(preset.name).font(.subheadline.weight(.semibold))
              Text(preset.description).font(.caption2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(selectedPresetID == preset.id ? Color.accentColor.opacity(0.16) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 8))
          }
          .buttonStyle(.plain)
        }

        Divider()
        Text("Add DIMACS Clause").font(.headline)
        HStack {
          TextField("e.g. 1 -2 3", text: $newClauseText)
            .textFieldStyle(.roundedBorder)
          Button("Add") { addCustomClause() }
        }

        Spacer()
        VStack(alignment: .leading, spacing: 4) {
          Label("DPLLSoundness proven", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("DPLLCompleteness proven", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("0 axioms · 0 audit findings", systemImage: "lock.shield.fill").foregroundStyle(.blue)
        }
        .font(.caption)
      }
      .padding()
      .frame(width: 270)
      .background(Color(nsColor: .controlBackgroundColor))

      Divider()

      VStack(alignment: .leading, spacing: 16) {
        HStack {
          switch solvedResult {
          case .some(.sat(let model)):
            Label("SATISFIABLE (\(model.count) vars assigned)", systemImage: "checkmark.circle.fill")
              .font(.title3.bold())
              .foregroundStyle(.green)
          case .some(.unsat):
            Label("UNSATISFIABLE (no model exists)", systemImage: "xmark.octagon.fill")
              .font(.title3.bold())
              .foregroundStyle(.red)
          case .none:
            Label("FUEL EXHAUSTED", systemImage: "exclamationmark.triangle.fill")
              .font(.title3.bold())
              .foregroundStyle(.orange)
          }
          Spacer()
          Button("Step Unit Prop") { stepUnitPropagation() }
            .disabled(findUnitLiteral(clauses, 0, currentAssignment) == nil)
          Button("Apply Verified Model") {
            if case .some(.sat(let model)) = solvedResult {
              currentAssignment = model
            }
          }
          .disabled({ if case .some(.sat) = solvedResult { return false }; return true }())
          Button("Clear") { currentAssignment = [:] }
        }

        VStack(alignment: .leading, spacing: 6) {
          Text("Interactive Assignment (click variable to cycle: unassigned → true → false)")
            .font(.subheadline.weight(.semibold))
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
              ForEach(allVars, id: \.self) { v in
                let val = currentAssignment[v]
                let bg: Color = val == true ? .green : (val == false ? .red : .gray)
                Button {
                  if val == nil {
                    currentAssignment[v] = true
                  } else if val == true {
                    currentAssignment[v] = false
                  } else {
                    currentAssignment.removeValue(forKey: v)
                  }
                } label: {
                  Text("x\(v) = \(val == nil ? "?" : (val! ? "T" : "F"))")
                    .font(.system(.callout, design: .monospaced).bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(bg.opacity(0.2))
                    .foregroundStyle(bg)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
              }
            }
          }
        }

        Divider()

        Text("CNF Clauses (\(clauses.count)) — Live `classifyClause` Status")
          .font(.headline)

        ScrollView {
          VStack(spacing: 8) {
            ForEach(Array(clauses.enumerated()), id: \.offset) { idx, clause in
              let status = classifyClause(clause, currentAssignment)
              let badge = statusLabel(status)
              HStack {
                Text("C\(idx + 1)")
                  .font(.system(.caption, design: .monospaced))
                  .foregroundStyle(.secondary)
                  .frame(width: 32, alignment: .leading)
                HStack(spacing: 6) {
                  ForEach(Array(clause.enumerated()), id: \.offset) { _, lit in
                    let ev = evalLiteral(lit, currentAssignment)
                    let litColor: Color = ev == true ? .green : (ev == false ? .red : .primary)
                    Text(formatLiteral(lit))
                      .font(.system(.body, design: .monospaced).weight(.semibold))
                      .padding(.horizontal, 8)
                      .padding(.vertical, 3)
                      .background(litColor.opacity(ev == nil ? 0.08 : 0.18))
                      .foregroundStyle(litColor)
                      .clipShape(RoundedRectangle(cornerRadius: 6))
                  }
                }
                Spacer()
                Text(badge.0)
                  .font(.system(.caption, design: .monospaced).bold())
                  .padding(.horizontal, 8)
                  .padding(.vertical, 3)
                  .background(badge.1.opacity(0.18))
                  .foregroundStyle(badge.1)
                  .clipShape(Capsule())
              }
              .padding(8)
              .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
              .clipShape(RoundedRectangle(cornerRadius: 8))
            }
          }
        }
      }
      .padding()
    }
    .onAppear {
      if clauses.isEmpty, let first = presets.first(where: { $0.id == "3sat" }) {
        loadPreset(first)
      }
    }
  }
}
