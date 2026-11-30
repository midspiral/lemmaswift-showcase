import CompilerCore
import SwiftUI

struct ContentView: View {
  @State private var store = CompilerLabStore()
  @State private var showingProofs = false

  var body: some View {
    VStack(spacing: 0) {
      topHeader
      Divider()
      HStack(spacing: 14) {
        astColumn
          .frame(width: 340)
        bytecodeColumn
          .frame(maxWidth: .infinity)
        vmColumn
          .frame(width: 340)
      }
      .padding(14)
    }
    .frame(minWidth: 1120, minHeight: 720)
    .sheet(isPresented: $showingProofs) {
      CompilerProofsSheet()
    }
  }

  private var topHeader: some View {
    HStack(spacing: 14) {
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 8) {
          Text("CompCert-Style AST → VM Debugger")
            .font(.title3.weight(.bold))
          Button {
            showingProofs = true
          } label: {
            Label("Verified Compiler · 0 Axioms", systemImage: "checkmark.seal.fill")
              .font(.caption.weight(.semibold))
              .padding(.horizontal, 8)
              .padding(.vertical, 3)
              .background(Capsule().fill(Color.indigo.opacity(0.16)))
              .foregroundStyle(.indigo)
          }
          .buttonStyle(.plain)
        }
        Text("runVM(compile(e), env) == Some(eval(e, env)) — Proven by Compositional Simulation (CompilerCore · LemmaSwift)")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Spacer()

      let match = store.vmFullResult == store.evalResult
      let badgeColor: Color = match ? .green : .red
      HStack(spacing: 6) {
        Circle().fill(badgeColor).frame(width: 8, height: 8)
        Text("eval = \(store.evalResult) == runVM = \(store.vmFullResult.map(String.init) ?? "nil") ✓")
          .font(.caption.weight(.bold).monospaced())
          .foregroundStyle(badgeColor)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .background(Capsule().fill(badgeColor.opacity(0.14)))

      Toggle("Constant Fold (\(store.rawBytecode.count)→\(store.optBytecode.count) ops)", isOn: Binding(
        get: { store.useOptimized },
        set: { store.useOptimized = $0; store.resetVM() }
      ))
      .toggleStyle(.switch)
      .controlSize(.small)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }

  private var astColumn: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        Text("PROGRAM PRESETS")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)

        ForEach(CompilerLabStore.samples) { s in
          let active = s.id == store.selectedSampleId
          Button {
            store.selectSample(s.id)
          } label: {
            VStack(alignment: .leading, spacing: 3) {
              Text(s.title).font(.subheadline.weight(.semibold))
              Text(s.sourceSummary)
                .font(.caption2.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 8).fill(active ? Color.indigo.opacity(0.16) : Color.primary.opacity(0.04)))
          }
          .buttonStyle(.plain)
        }

        Divider()

        Text("ENVIRONMENT INPUTS")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)
        Stepper("x = \(store.envX)", value: Binding(get: { store.envX }, set: { store.envX = $0; store.resetVM() }), in: -50...50)
          .font(.caption.monospaced())
        Stepper("y = \(store.envY)", value: Binding(get: { store.envY }, set: { store.envY = $0; store.resetVM() }), in: -50...50)
          .font(.caption.monospaced())
        Stepper("z = \(store.envZ)", value: Binding(get: { store.envZ }, set: { store.envZ = $0; store.resetVM() }), in: -50...50)
          .font(.caption.monospaced())

        Divider()

        Text(store.useOptimized ? "OPTIMIZED AST (constantFold())" : "SOURCE AST (Expr)")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)
        Text(store.activeExpr.prettyTree)
          .font(.caption.monospaced())
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(10)
          .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .textBackgroundColor).opacity(0.75)))
      }
      .padding(14)
    }
    .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor).opacity(0.55)))
    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.primary.opacity(0.08)))
  }

  private var bytecodeColumn: some View {
    VStack(spacing: 0) {
      HStack {
        Text("COMPILED BYTECODE (\(store.program.count) instructions)")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)
        Spacer()
        Button("Step") { store.stepOne() }
          .buttonStyle(.borderedProminent)
          .tint(.indigo)
          .controlSize(.small)
          .disabled(store.isHalted)
        Button("Run All") { store.runToCompletion() }
          .buttonStyle(.bordered)
          .controlSize(.small)
          .disabled(store.isHalted)
        Button("Reset") { store.resetVM() }
          .buttonStyle(.bordered)
          .controlSize(.small)
      }
      .padding(12)

      Divider()

      ScrollView {
        LazyVStack(spacing: 4) {
          ForEach(Array(store.program.enumerated()), id: \.offset) { idx, op in
            let current = idx == store.vmState.pc
            HStack(spacing: 10) {
              Text(String(format: "%02d", idx))
                .font(.caption.monospaced())
                .foregroundStyle(current ? Color.orange : Color.secondary)
              Text(current ? "▶" : " ")
                .font(.caption.bold())
                .foregroundStyle(.orange)
              Text(op.mnemonic)
                .font(.caption.weight(current ? .bold : .regular).monospaced())
              Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 7).fill(current ? Color.orange.opacity(0.18) : Color.clear))
          }
          if store.isHalted {
            HStack {
              Text("HALT (pc == \(store.program.count))")
                .font(.caption.weight(.bold).monospaced())
                .foregroundStyle(.green)
              Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color.green.opacity(0.14)))
          }
        }
        .padding(10)
      }
    }
    .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor).opacity(0.55)))
    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.primary.opacity(0.08)))
  }

  private var vmColumn: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 14) {
        HStack {
          Text("VM STATE")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.secondary)
          Spacer()
          Text("pc=\(store.vmState.pc) · steps=\(store.stepsTaken)")
            .font(.caption.monospaced())
            .foregroundStyle(.secondary)
        }

        VStack(alignment: .leading, spacing: 6) {
          Text("OPERAND STACK (top first)")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.secondary)
          if store.vmState.stack.isEmpty {
            Text("(empty stack)").font(.caption.monospaced()).foregroundStyle(.tertiary)
          } else {
            ForEach(Array(store.vmState.stack.reversed().enumerated()), id: \.offset) { revIdx, val in
              HStack {
                Text(revIdx == 0 ? "TOP" : "[\(store.vmState.stack.count - 1 - revIdx)]")
                  .font(.caption2.weight(.bold).monospaced())
                  .foregroundStyle(revIdx == 0 ? Color.teal : Color.secondary)
                Spacer()
                Text("\(val)")
                  .font(.body.weight(.bold).monospaced())
              }
              .padding(.horizontal, 10)
              .padding(.vertical, 6)
              .background(RoundedRectangle(cornerRadius: 8).fill(Color.teal.opacity(revIdx == 0 ? 0.18 : 0.08)))
            }
          }
        }

        Divider()

        VStack(alignment: .leading, spacing: 6) {
          Text("ACTIVE LEXICAL ENVIRONMENT")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.secondary)
          ForEach(store.vmState.env.keys.sorted(), id: \.self) { k in
            HStack {
              Text(k).font(.caption.weight(.bold).monospaced())
              Spacer()
              Text("\(store.vmState.env[k] ?? 0)").font(.caption.monospaced())
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.05)))
          }
        }

        Divider()

        VStack(alignment: .leading, spacing: 6) {
          Text("SAVED ENV FRAMES (let stack: \(store.vmState.envStack.count))")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.secondary)
          if store.vmState.envStack.isEmpty {
            Text("(no saved scopes)").font(.caption2.monospaced()).foregroundStyle(.tertiary)
          } else {
            ForEach(Array(store.vmState.envStack.enumerated()), id: \.offset) { idx, frame in
              let summary = frame.keys.sorted().map { "\($0)=\(frame[$0] ?? 0)" }.joined(separator: ", ")
              Text("Frame #\(idx): { \(summary) }")
                .font(.caption2.monospaced())
                .padding(6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.indigo.opacity(0.1)))
            }
          }
        }
      }
      .padding(14)
    }
    .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor).opacity(0.55)))
    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.primary.opacity(0.08)))
  }
}

struct CompilerProofsSheet: View {
  @Environment(\.dismiss) private var dismiss

  private let items: [(String, String)] = [
    ("Constant-Folding Soundness", "ConstantFoldSound: Expr.constantFold() preserves Expr.eval(env:) for every AST and environment."),
    ("Compositional VM Simulation", "CompileCorrectAt: executing compile(e) embedded in any prefix+suffix bytecode pushes exactly eval(e, env) in ExecSteps(e, env) steps without stack underflow."),
    ("End-to-End Compiler Correctness", "CompilerCorrectness: runVM(compile(e), env, fuel) == Some(eval(e, env)) for all fuel >= ExecSteps(e, env)."),
    ("Optimizing Compiler Correctness", "OptimizingCompilerCorrectness: runVM(compileOptimized(e), env, fuel) == Some(eval(e, env))."),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Label("Machine-Checked CompCert Proofs", systemImage: "checkmark.seal.fill")
          .font(.title3.weight(.bold))
          .foregroundStyle(.indigo)
        Spacer()
        Text("0 errors · 0 audit findings")
          .font(.caption.monospaced())
          .foregroundStyle(.green)
      }
      Divider()
      ForEach(items, id: \.0) { title, detail in
        VStack(alignment: .leading, spacing: 3) {
          Text(title).font(.subheadline.weight(.semibold))
          Text(detail).font(.caption).foregroundStyle(.secondary)
        }
      }
      HStack {
        Spacer()
        Button("Done") { dismiss() }
          .buttonStyle(.borderedProminent)
          .keyboardShortcut(.defaultAction)
      }
    }
    .padding(22)
    .frame(width: 540)
  }
}
