import CompilerCore
import Foundation

// Complex nested AST with let-shadowing, constant-foldable subtrees, and conditional jumps:
// let x = (2 + 3) * 4 in
//   let y = (if (x == 20) == 0 then 999 else x + z) in
//     (let x = y - 10 in x * 2) + x
let programExpr: Expr = .letBind(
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
)

let env = ["z": 7]
let expected = programExpr.eval(env: env)
// x = 20; eq(20, 20) = 1 != 0 -> elseBranch -> y = 27; inner x = 17 -> 34 + outer x(20) = 54!
precondition(expected == 54, "Expected 54, got \(expected)")

let bytecode = compile(programExpr)
let optimizedBytecode = compileOptimized(programExpr)
precondition(optimizedBytecode.count < bytecode.count, "Constant folding should shrink bytecode")

let vmResult = runVM(program: bytecode, env: env, fuel: 100)
let optResult = runVM(program: optimizedBytecode, env: env, fuel: 100)
precondition(vmResult == expected, "VM mismatch: \(String(describing: vmResult))")
precondition(optResult == expected, "Optimized VM mismatch: \(String(describing: optResult))")

// Also test the `then` branch (when cond evaluates to 0)
let branchExpr: Expr = .ifZero(
  cond: .sub(.variable("z"), .literal(7)),
  thenBranch: .neg(.literal(-42)),
  elseBranch: .literal(-1)
)
precondition(runVM(program: compile(branchExpr), env: env, fuel: 50) == 42)
precondition(runVM(program: compileOptimized(branchExpr), env: env, fuel: 50) == 42)

// Codable round-trip
let data = try JSONEncoder().encode(bytecode)
let decoded = try JSONDecoder().decode([OpCode].self, from: data)
precondition(decoded == bytecode)

print("CompilerCoreTests passed! eval=\(expected), raw bytecode=\(bytecode.count) ops, optimized=\(optimizedBytecode.count) ops, let-shadowing, relative jumps, and Codable OK.")
