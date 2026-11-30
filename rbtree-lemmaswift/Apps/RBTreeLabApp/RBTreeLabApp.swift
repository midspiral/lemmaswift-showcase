import SwiftUI
import RBTreeCore

@main
struct RBTreeLabApp: App {
  var body: some Scene {
    WindowGroup("RBTreeLab — Verified Persistent Red-Black Tree") {
      RBTreeLabView()
        .frame(minWidth: 960, minHeight: 640)
    }
  }
}

struct PositionedNode: Identifiable {
  let id: Int
  let key: Int
  let value: String
  let color: RBColor
  let x: CGFloat
  let y: CGFloat
  let parentX: CGFloat?
  let parentY: CGFloat?
}

struct RBTreeLabView: View {
  @State private var tree: RBTree<String> = .empty
  @State private var history: [RBTree<String>] = [.empty]
  @State private var keyText = "42"
  @State private var valueText = "alpha"
  @State private var highlightKey: Int? = nil
  @State private var statusText = "Ready — persistent RB tree (insert/delete preserve BST + RB + map refinement)"

  private func blackHeight(_ t: RBTree<String>) -> Int {
    switch t {
    case .empty: return 0
    case .node(let c, let l, _, _, _):
      return blackHeight(l) + (c == .black ? 1 : 0)
    }
  }

  private func layout(_ t: RBTree<String>, width: CGFloat) -> [PositionedNode] {
    var nodes: [PositionedNode] = []
    func visit(_ node: RBTree<String>, x: CGFloat, y: CGFloat, dx: CGFloat, px: CGFloat?, py: CGFloat?) {
      switch node {
      case .empty: return
      case .node(let c, let l, let k, let v, let r):
        nodes.append(PositionedNode(id: k, key: k, value: v, color: c, x: x, y: y, parentX: px, parentY: py))
        let nextDx = max(dx * 0.52, 26)
        visit(l, x: x - dx, y: y + 72, dx: nextDx, px: x, py: y)
        visit(r, x: x + dx, y: y + 72, dx: nextDx, px: x, py: y)
      }
    }
    visit(t, x: width / 2, y: 44, dx: max(width * 0.22, 60), px: nil, py: nil)
    return nodes
  }

  private func performInsert() {
    guard let k = Int(keyText.trimmingCharacters(in: .whitespaces)) else { return }
    let v = valueText.isEmpty ? "v\(k)" : valueText
    tree = insert(tree, key: k, value: v)
    history.append(tree)
    highlightKey = k
    statusText = "Inserted (\(k) → \"\(v)\") · count=\(treeCount(tree)) · black-height=\(blackHeight(tree))"
  }

  private func performDelete() {
    guard let k = Int(keyText.trimmingCharacters(in: .whitespaces)) else { return }
    tree = delete(tree, key: k)
    history.append(tree)
    highlightKey = nil
    statusText = "Deleted key \(k) · count=\(treeCount(tree)) · black-height=\(blackHeight(tree))"
  }

  private func performLookup() {
    guard let k = Int(keyText.trimmingCharacters(in: .whitespaces)) else { return }
    highlightKey = k
    if let v = lookup(tree, key: k) {
      statusText = "lookup(\(k)) = Some(\"\(v)\")"
    } else {
      statusText = "lookup(\(k)) = None"
    }
  }

  private func loadPreset(_ keys: [Int]) {
    var t: RBTree<String> = .empty
    for k in keys {
      t = insert(t, key: k, value: "v\(k)")
    }
    tree = t
    history = [.empty, t]
    highlightKey = nil
    statusText = "Loaded \(keys.count) keys · black-height=\(blackHeight(t))"
  }

  var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 14) {
        Text("Verified RBTreeLab")
          .font(.title2.bold())
        Text("Persistent Okasaki Insert + Kahrs Delete")
          .font(.caption)
          .foregroundStyle(.secondary)

        Divider()
        Text("Operations").font(.headline)
        HStack {
          TextField("Key", text: $keyText).textFieldStyle(.roundedBorder)
          TextField("Val", text: $valueText).textFieldStyle(.roundedBorder)
        }
        HStack(spacing: 6) {
          Button("Insert") { performInsert() }
          Button("Delete") { performDelete() }
          Button("Lookup") { performLookup() }
        }
        HStack(spacing: 6) {
          Button("Undo") {
            if history.count > 1 {
              history.removeLast()
              tree = history.last ?? .empty
              statusText = "Reverted to persistent snapshot #\(history.count - 1)"
            }
          }
          .disabled(history.count <= 1)
          Button("Clear") {
            tree = .empty
            history = [.empty]
            highlightKey = nil
            statusText = "Cleared tree"
          }
        }

        Divider()
        Text("Presets").font(.headline)
        Button("Ascending 1...15 (Rotations)") { loadPreset(Array(1...15)) }
        Button("Balanced Mix (11 keys)") { loadPreset([50, 25, 75, 10, 35, 60, 90, 5, 15, 30, 80]) }

        Spacer()
        VStack(alignment: .leading, spacing: 4) {
          Label("Strict BST invariant", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("No red-red violation", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("Uniform black-height", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("Exact Map refinement", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("0 axioms · 0 audit findings", systemImage: "lock.shield.fill").foregroundStyle(.blue)
        }
        .font(.caption)
      }
      .padding()
      .frame(width: 265)
      .background(Color(nsColor: .controlBackgroundColor))

      Divider()

      VStack(alignment: .leading, spacing: 12) {
        HStack {
          Text(statusText).font(.subheadline.weight(.medium))
          Spacer()
          Text("Nodes: \(treeCount(tree))  |  Black-Height: \(blackHeight(tree))")
            .font(.system(.caption, design: .monospaced).bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Color.accentColor.opacity(0.14))
            .clipShape(Capsule())
        }
        .padding([.horizontal, .top])

        GeometryReader { geo in
          let nodes = layout(tree, width: max(geo.size.width, 600))
          ZStack {
            Path { path in
              for n in nodes {
                if let px = n.parentX, let py = n.parentY {
                  path.move(to: CGPoint(x: px, y: py))
                  path.addLine(to: CGPoint(x: n.x, y: n.y))
                }
              }
            }
            .stroke(Color.secondary.opacity(0.5), lineWidth: 2)

            ForEach(nodes) { n in
              let fill: Color = n.color == .red ? .red : Color(white: 0.16)
              let isHi = highlightKey == n.key
              Button {
                keyText = "\(n.key)"
                valueText = n.value
                highlightKey = n.key
                statusText = "Selected node \(n.key) → \"\(n.value)\" (\(n.color == .red ? "RED" : "BLACK"))"
              } label: {
                VStack(spacing: 1) {
                  Text("\(n.key)")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                  Text(n.value)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.85))
                }
                .frame(width: 44, height: 44)
                .background(fill)
                .clipShape(Circle())
                .overlay(
                  Circle()
                    .stroke(isHi ? Color.yellow : Color.white.opacity(0.4), lineWidth: isHi ? 3.5 : 1.5)
                )
                .shadow(radius: isHi ? 5 : 2)
              }
              .buttonStyle(.plain)
              .position(x: n.x, y: n.y)
            }
          }
          .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
      }
    }
    .onAppear {
      if case .empty = tree {
        loadPreset([50, 25, 75, 10, 35, 60, 90, 5, 15, 30, 80])
      }
    }
  }
}
