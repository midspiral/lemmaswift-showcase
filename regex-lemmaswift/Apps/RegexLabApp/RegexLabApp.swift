import SwiftUI
import RegexCore

@main
struct RegexLabApp: App {
  var body: some Scene {
    WindowGroup("RegexLab — Verified Brzozowski Derivative Engine") {
      RegexLabView()
        .frame(minWidth: 900, minHeight: 600)
    }
  }
}

struct RegexPreset: Identifiable {
  let id: String
  let label: String
  let sample: String
  let regex: Regex
}

struct DerivStep: Identifiable {
  let id: Int
  let consumed: String
  let regex: Regex
  let isNullable: Bool
}

struct RegexLabView: View {
  private static func ch(_ c: Character) -> Regex {
    .atom(Int(c.unicodeScalars.first!.value))
  }

  private let presets: [RegexPreset] = [
    RegexPreset(
      id: "abb",
      label: "(a|b)*abb",
      sample: "bababb",
      regex: .concat(.star(.alt(ch("a"), ch("b"))), .concat(ch("a"), .concat(ch("b"), ch("b"))))
    ),
    RegexPreset(
      id: "wild",
      label: "a.c*",
      sample: "azccc",
      regex: .concat(ch("a"), .concat(.anyAtom, .star(ch("c"))))
    ),
    RegexPreset(
      id: "redos",
      label: "(a*)*b  (ReDoS-immune)",
      sample: "aaaaab",
      regex: .concat(.star(.star(ch("a"))), ch("b"))
    ),
    RegexPreset(
      id: "ident",
      label: "(x|y)(0|1)*",
      sample: "x1011",
      regex: .concat(.alt(ch("x"), ch("y")), .star(.alt(ch("0"), ch("1"))))
    ),
  ]

  @State private var selectedID = "abb"
  @State private var currentRegex: Regex = .epsilon
  @State private var inputText = "bababb"

  private var codes: [Int] {
    inputText.unicodeScalars.map { Int($0.value) }
  }

  private var isMatch: Bool {
    matches(currentRegex, codes)
  }

  private var steps: [DerivStep] {
    var result: [DerivStep] = [DerivStep(id: 0, consumed: "start", regex: currentRegex, isNullable: nullable(currentRegex))]
    var r = currentRegex
    for (idx, scalar) in inputText.unicodeScalars.enumerated() {
      r = derivative(r, by: Int(scalar.value))
      result.append(DerivStep(id: idx + 1, consumed: "∂/\(scalar)", regex: r, isNullable: nullable(r)))
    }
    return result
  }

  private func pretty(_ r: Regex) -> String {
    switch r {
    case .empty: return "∅"
    case .epsilon: return "ε"
    case .atom(let code):
      if let s = UnicodeScalar(code) { return String(s) }
      return "#\(code)"
    case .anyAtom: return "."
    case .concat(let a, let b):
      let sa = { if case .alt = a { return "(\(pretty(a)))" }; return pretty(a) }()
      let sb = { if case .alt = b { return "(\(pretty(b)))" }; return pretty(b) }()
      return sa + sb
    case .alt(let a, let b):
      return "\(pretty(a)) | \(pretty(b))"
    case .star(let a):
      switch a {
      case .atom(_), .anyAtom, .epsilon, .empty:
        return "\(pretty(a))*"
      default:
        return "(\(pretty(a)))*"
      }
    }
  }

  private func load(_ preset: RegexPreset) {
    selectedID = preset.id
    currentRegex = preset.regex
    inputText = preset.sample
  }

  var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 14) {
        Text("Verified RegexLab")
          .font(.title2.bold())
        Text("Brzozowski Derivatives · matches(r, s) ⟺ s ∈ L(r)")
          .font(.caption)
          .foregroundStyle(.secondary)

        Divider()
        Text("Patterns").font(.headline)
        ForEach(presets) { preset in
          Button {
            load(preset)
          } label: {
            VStack(alignment: .leading, spacing: 2) {
              Text(preset.label).font(.system(.subheadline, design: .monospaced).bold())
              Text("sample: \"\(preset.sample)\"").font(.caption2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(selectedID == preset.id ? Color.accentColor.opacity(0.16) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 8))
          }
          .buttonStyle(.plain)
        }

        Spacer()
        VStack(alignment: .leading, spacing: 4) {
          Label("NullableCorrect proven", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("DerivativeCorrect proven", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("MatchesExactLanguage proven", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("0 axioms · 0 audit findings", systemImage: "lock.shield.fill").foregroundStyle(.blue)
        }
        .font(.caption)
      }
      .padding()
      .frame(width: 260)
      .background(Color(nsColor: .controlBackgroundColor))

      Divider()

      VStack(alignment: .leading, spacing: 16) {
        HStack {
          Text("Input String:")
            .font(.headline)
          TextField("Type characters to step derivatives...", text: $inputText)
            .textFieldStyle(.roundedBorder)
            .font(.system(.body, design: .monospaced))
          Label(isMatch ? "MATCH" : "NO MATCH", systemImage: isMatch ? "checkmark.circle.fill" : "xmark.octagon.fill")
            .font(.headline)
            .foregroundStyle(isMatch ? .green : .red)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background((isMatch ? Color.green : Color.red).opacity(0.14))
            .clipShape(Capsule())
        }

        Divider()

        Text("Live Brzozowski Derivative Trace (character-by-character AST evolution)")
          .font(.headline)

        ScrollView {
          VStack(spacing: 8) {
            ForEach(steps) { step in
              HStack(spacing: 12) {
                Text(step.consumed)
                  .font(.system(.callout, design: .monospaced).bold())
                  .frame(width: 68, alignment: .leading)
                  .foregroundStyle(step.id == 0 ? Color.secondary : Color.blue)
                Text(pretty(step.regex))
                  .font(.system(.body, design: .monospaced))
                  .frame(maxWidth: .infinity, alignment: .leading)
                Text(step.isNullable ? "nullable (ε ∈ L)" : "not nullable")
                  .font(.caption.bold())
                  .padding(.horizontal, 8)
                  .padding(.vertical, 3)
                  .background((step.isNullable ? Color.green : Color.gray).opacity(0.18))
                  .foregroundStyle(step.isNullable ? Color.green : Color.secondary)
                  .clipShape(Capsule())
              }
              .padding(10)
              .background(Color(nsColor: .controlBackgroundColor).opacity(0.65))
              .clipShape(RoundedRectangle(cornerRadius: 8))
            }
          }
        }
      }
      .padding()
    }
    .onAppear {
      if let first = presets.first {
        load(first)
      }
    }
  }
}
