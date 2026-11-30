import RopeCore
import SwiftUI

struct ContentView: View {
  @State private var store = RopeEditorStore()
  @State private var showingProofs = false

  var body: some View {
    VStack(spacing: 0) {
      headerBar
      Divider()
      HSplitView {
        controlsPane
          .frame(minWidth: 370, idealWidth: 410, maxWidth: 460)
        treeVisualizerPane
          .frame(minWidth: 560)
      }
      Divider()
      statusFooter
    }
    .frame(minWidth: 1020, minHeight: 680)
    .sheet(isPresented: $showingProofs) {
      RopeProofsSheet()
    }
  }

  private var headerBar: some View {
    HStack(spacing: 14) {
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 8) {
          Text("AVL Rope Studio")
            .font(.title3.weight(.bold))
          Button {
            showingProofs = true
          } label: {
            Label("518 Proofs · 0 Axioms", systemImage: "checkmark.seal.fill")
              .font(.caption.weight(.semibold))
              .padding(.horizontal, 8)
              .padding(.vertical, 3)
              .background(Capsule().fill(Color.indigo.opacity(0.16)))
              .foregroundStyle(.indigo)
          }
          .buttonStyle(.plain)
        }
        Text("Verified Generic AVL Rope<Element> Refinement + Lossless Undo/Redo (LemmaSwift)")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Spacer()

      HStack(spacing: 8) {
        statusPill(
          store.editor.current.isWellFormed ? "Well-Formed ✓" : "Malformed",
          color: store.editor.current.isWellFormed ? .green : .red
        )
        statusPill(
          store.editor.current.isBalanced ? "AVL Balanced ✓" : "Unbalanced",
          color: store.editor.current.isBalanced ? .teal : .red
        )
        statusPill("len=\(store.length) · h=\(store.editor.current.height)", color: .indigo)
      }

      Button {
        store.performUndo()
      } label: {
        Label("Undo (\(store.editor.undoStack.count))", systemImage: "arrow.uturn.backward")
      }
      .buttonStyle(.bordered)
      .disabled(!store.editor.canUndo)
      .keyboardShortcut("z", modifiers: .command)

      Button {
        store.performRedo()
      } label: {
        Label("Redo (\(store.editor.redoStack.count))", systemImage: "arrow.uturn.forward")
      }
      .buttonStyle(.bordered)
      .disabled(!store.editor.canRedo)
      .keyboardShortcut("z", modifiers: [.command, .shift])

      Menu {
        Button("Load 5-Chunk AVL Showcase") { store.loadShowcaseDocument() }
        Button("Clear to .empty") { store.clearDocument() }
      } label: {
        Label("Preset", systemImage: "sparkles")
      }
      .menuStyle(.borderedButton)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }

  private var controlsPane: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        // Rendered Flattened Buffer
        VStack(alignment: .leading, spacing: 6) {
          HStack {
            Text("FLATTENED BUFFER (flatten())")
              .font(.caption2.weight(.bold))
              .foregroundStyle(.secondary)
            Spacer()
            Text("cursor=\(store.editor.cursor)")
              .font(.caption2.monospaced())
              .foregroundStyle(.secondary)
          }
          Text(store.flatText.isEmpty ? "(empty rope)" : store.flatText)
            .font(.system(.title3, design: .monospaced))
            .foregroundStyle(store.flatText.isEmpty ? .tertiary : .primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .textBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.1)))
        }

        // Insert Section
        VStack(alignment: .leading, spacing: 8) {
          Text("INSERT CHUNK (split + AVL concat)")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.secondary)
          HStack(spacing: 8) {
            TextField("Text to insert", text: $store.insertText)
              .textFieldStyle(.roundedBorder)
            Stepper("at \(store.insertIndex)", value: $store.insertIndex, in: 0...max(0, store.length))
              .font(.caption.monospaced())
          }
          HStack(spacing: 6) {
            Button("Insert") {
              store.insertChunk(store.insertText, at: store.insertIndex)
            }
            .buttonStyle(.borderedProminent)
            .tint(.indigo)
            ForEach(["🚀 ", "café ", "日本語 ", "AVL "], id: \.self) { chip in
              Button(chip.trimmingCharacters(in: .whitespaces)) {
                store.insertChunk(chip, at: store.insertIndex)
              }
              .buttonStyle(.bordered)
              .controlSize(.small)
            }
          }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor).opacity(0.6)))

        // Delete Section
        VStack(alignment: .leading, spacing: 8) {
          Text("DELETE RANGE (dual split + AVL concat)")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.secondary)
          HStack(spacing: 12) {
            Stepper("start \(store.deleteStart)", value: $store.deleteStart, in: 0...max(0, store.length - 1))
              .font(.caption.monospaced())
            Stepper("count \(store.deleteCount)", value: $store.deleteCount, in: 1...max(1, store.length))
              .font(.caption.monospaced())
          }
          Button(role: .destructive) {
            store.deleteRange(start: store.deleteStart, count: store.deleteCount)
          } label: {
            Label("Delete [\(store.deleteStart)..<\(min(store.length, store.deleteStart + store.deleteCount))]", systemImage: "scissors")
          }
          .buttonStyle(.bordered)
          .disabled(store.length == 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor).opacity(0.6)))

        // O(log n) Element Probe
        VStack(alignment: .leading, spacing: 8) {
          HStack {
            Text("O(log n) ELEMENT PROBE (element(at:))")
              .font(.caption2.weight(.bold))
              .foregroundStyle(.secondary)
            Spacer()
            if let ch = store.probedCharacter {
              Text("index \(store.probeIndex) → \"\(ch)\"")
                .font(.caption.weight(.bold).monospaced())
                .foregroundStyle(.orange)
            }
          }
          if store.length > 0 {
            Slider(
              value: Binding(
                get: { Double(store.probeIndex) },
                set: { store.probeIndex = Int($0.rounded()) }
              ),
              in: 0...Double(max(0, store.length - 1)),
              step: 1
            )
            .tint(.orange)
            Text("Orange path in the tree shows exact leftWeight comparisons for element(at: \(store.probeIndex)).")
              .font(.caption2)
              .foregroundStyle(.secondary)
          } else {
            Text("Insert characters to trace O(log n) tree traversal.")
              .font(.caption2)
              .foregroundStyle(.tertiary)
          }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.08)))
      }
      .padding(14)
    }
  }

  private var treeVisualizerPane: some View {
    VStack(spacing: 0) {
      HStack {
        Text("LIVE AVL ROPE TREE")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)
        Spacer()
        Text("branch(leftWeight, totalLength, height) · leaf([String])")
          .font(.caption2.monospaced())
          .foregroundStyle(.secondary)
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 8)
      .background(Color(nsColor: .windowBackgroundColor).opacity(0.5))

      Divider()

      ScrollView([.horizontal, .vertical]) {
        RopeTreeNodeView(
          rope: store.editor.current,
          probeOffset: store.length > 0 ? store.probeIndex : nil
        )
        .padding(28)
        .frame(minWidth: 540, minHeight: 460, alignment: .top)
      }
    }
  }

  private var statusFooter: some View {
    HStack {
      Image(systemName: "terminal")
        .font(.caption)
        .foregroundStyle(.secondary)
      Text(store.lastAction)
        .font(.caption.monospaced())
        .foregroundStyle(.secondary)
      Spacer()
      Text("Undo: \(store.editor.undoStack.count) · Redo: \(store.editor.redoStack.count)")
        .font(.caption.monospaced())
        .foregroundStyle(.secondary)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 8)
  }

  private func statusPill(_ title: String, color: Color) -> some View {
    Text(title)
      .font(.caption.weight(.semibold).monospaced())
      .padding(.horizontal, 9)
      .padding(.vertical, 4)
      .background(Capsule().fill(color.opacity(0.14)))
      .foregroundStyle(color)
  }
}

struct RopeProofsSheet: View {
  @Environment(\.dismiss) private var dismiss

  private let items: [(String, String)] = [
    ("Structural Length & Height", "RopeHeightAndLengthFacts: cached length == |flatten(r)|, height >= 0, branch height >= 2."),
    ("AVL Balance & Rotations", "RopeBalanceRefinesAndBalances: LL/LR/RR/RL rotations preserve well-formedness, AVL |bf| <= 1, and exact flatten."),
    ("Adams/Tarjan AVL Join", "RopeConcatRefinesAndBalances: concat preserves well-formedness, AVL balance, and flatten(a) + flatten(b)."),
    ("O(log n) Element Refinement", "RopeElementAtRefines: element(at: i) == Some(flatten()[i]) in-bounds, None out-of-bounds."),
    ("Split / Insert / Delete", "RopeSplit/Insert/DeleteRefinesAndBalances: every edit preserves AVL balance and refines flat sequence slicing."),
    ("Lossless Undo / Redo", "UndoEditorInsert/DeleteUndoRedoRoundTrip: undo(edit(ed)).current == ed.current and redo restores exact state."),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Label("Machine-Checked Dafny Proofs", systemImage: "checkmark.seal.fill")
          .font(.title3.weight(.bold))
          .foregroundStyle(.indigo)
        Spacer()
        Text("518 verified · 0 errors · 0 audit findings")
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
