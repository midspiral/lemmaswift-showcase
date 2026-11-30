import CompilerCore
import Foundation
import SwiftUI

struct SampleProgram: Identifiable {
  let id: String
  let title: String
  let sourceSummary: String
  let expr: Expr
  let defaultEnv: [String: Int]
}

@MainActor
@Observable
final class CompilerLabStore {
  static let samples: [SampleProgram] = [
    SampleProgram(
      id: "shadow-branch",
      title: "Let-Shadowing + Conditional Jump",
      sourceSummary: "let x = (2 + 3) * 4 in let y = (if (x == 20) == 0 then 999 else x + z) in (let x = y - 10 in x * 2) + x",
      expr: .letBind(
        name: "x",
        value: .mul(.add(.literal(2), .literal(3)), .literal(4)),
        body: .letBind(
          name: "y",
          value: .ifZero(
            cond: .eq(.variable("x"), .literal(20)),
            thenBranch: .literal(999),
            elseBranch: .add(.variable("x"), .variable("z"))
          ),
          body: .add(
            .letBind(
              name: "x",
              value: .sub(.variable("y"), .literal(10)),
              body: .mul(.variable("x"), .literal(2))
            ),
            .variable("x")
          )
        )
      ),
      defaultEnv: ["z": 7]
    ),
    SampleProgram(
      id: "fold-heavy",
      title: "Heavy Constant Folding",
      sourceSummary: "ifZero((3 * 4) - 12) then ((0 * z) + (1 * (z + 10))) else 9999",
      expr: .ifZero(
        cond: .sub(.mul(.literal(3), .literal(4)), .literal(12)),
        thenBranch: .add(.mul(.literal(0), .variable("z")), .mul(.literal(1), .add(.variable("z"), .literal(10)))),
        elseBranch: .literal(9999)
      ),
      defaultEnv: ["z": 32]
    ),
    SampleProgram(
      id: "abs-val",
      title: "Conditional Absolute Value",
      sourceSummary: "let d = x - y in ifZero(d < 0) then d else -d",
      expr: .letBind(
        name: "d",
        value: .sub(.variable("x"), .variable("y")),
        body: .ifZero(
          cond: .lt(.variable("d"), .literal(0)),
          thenBranch: .variable("d"),
          elseBranch: .neg(.variable("d"))
        )
      ),
      defaultEnv: ["x": 5, "y": 19]
    ),
  ]

  var selectedSampleId: String = samples[0].id
  var useOptimized: Bool = false
  var envX: Int = 5
  var envY: Int = 19
  var envZ: Int = 7
  var vmState: VMState = VMState(pc: 0, stack: [], env: [:], envStack: [])
  var stepsTaken: Int = 0

  init() {
    selectSample(Self.samples[0].id)
  }

  var sample: SampleProgram {
    Self.samples.first { $0.id == selectedSampleId } ?? Self.samples[0]
  }

  var env: [String: Int] {
    ["x": envX, "y": envY, "z": envZ]
  }

  var activeExpr: Expr {
    useOptimized ? sample.expr.constantFold() : sample.expr
  }

  var rawBytecode: [OpCode] { compile(sample.expr) }
  var optBytecode: [OpCode] { compileOptimized(sample.expr) }
  var program: [OpCode] { useOptimized ? optBytecode : rawBytecode }

  var evalResult: Int {
    sample.expr.eval(env: env)
  }

  var vmFullResult: Int? {
    runVM(program: program, env: env, fuel: 500)
  }

  var isHalted: Bool {
    vmState.pc == program.count
  }

  func selectSample(_ id: String) {
    selectedSampleId = id
    let s = sample
    envX = s.defaultEnv["x"] ?? 5
    envY = s.defaultEnv["y"] ?? 19
    envZ = s.defaultEnv["z"] ?? 7
    resetVM()
  }

  func resetVM() {
    vmState = VMState(pc: 0, stack: [], env: env, envStack: [])
    stepsTaken = 0
  }

  func stepOne() {
    guard !isHalted else { return }
    if let next = stepVM(program: program, state: vmState) {
      vmState = next
      stepsTaken += 1
    }
  }

  func runToCompletion() {
    var safety = 0
    while !isHalted && safety < 500 {
      if let next = stepVM(program: program, state: vmState) {
        vmState = next
        stepsTaken += 1
        safety += 1
      } else {
        break
      }
    }
  }
}

extension OpCode {
  var mnemonic: String {
    switch self {
    case .push(let n): return "PUSH \(n)"
    case .load(let name): return "LOAD \(name)"
    case .add: return "ADD"
    case .sub: return "SUB"
    case .mul: return "MUL"
    case .neg: return "NEG"
    case .eq: return "EQ"
    case .lt: return "LT"
    case .jumpIfNonZero(let off): return "JNZ +\(off)"
    case .jump(let off): return "JMP +\(off)"
    case .pushEnv: return "PUSH_ENV"
    case .bind(let name): return "BIND \(name)"
    case .popEnv: return "POP_ENV"
    }
  }
}

extension Expr {
  var prettyTree: String {
    renderTree(indent: 0)
  }

  private func renderTree(indent: Int) -> String {
    let pad = String(repeating: "  ", count: indent)
    switch self {
    case .literal(let n): return "\(pad)lit(\(n))"
    case .variable(let name): return "\(pad)var(\"\(name)\")"
    case .add(let l, let r): return "\(pad)add\n\(l.renderTree(indent: indent + 1))\n\(r.renderTree(indent: indent + 1))"
    case .sub(let l, let r): return "\(pad)sub\n\(l.renderTree(indent: indent + 1))\n\(r.renderTree(indent: indent + 1))"
    case .mul(let l, let r): return "\(pad)mul\n\(l.renderTree(indent: indent + 1))\n\(r.renderTree(indent: indent + 1))"
    case .neg(let i): return "\(pad)neg\n\(i.renderTree(indent: indent + 1))"
    case .eq(let l, let r): return "\(pad)eq\n\(l.renderTree(indent: indent + 1))\n\(r.renderTree(indent: indent + 1))"
    case .lt(let l, let r): return "\(pad)lt\n\(l.renderTree(indent: indent + 1))\n\(r.renderTree(indent: indent + 1))"
    case .ifZero(let c, let t, let f):
      return "\(pad)ifZero\n\(c.renderTree(indent: indent + 1))\n\(t.renderTree(indent: indent + 1))\n\(f.renderTree(indent: indent + 1))"
    case .letBind(let name, let v, let b):
      return "\(pad)let \(name) =\n\(v.renderTree(indent: indent + 1))\n\(pad)in\n\(b.renderTree(indent: indent + 1))"
    }
  }
}
