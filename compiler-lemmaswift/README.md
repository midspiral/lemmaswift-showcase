# compiler-lemmaswift — CompCert-Style Verified Mini Compiler & Stack VM

A standalone Swift 6 case study proving **end-to-end compiler correctness** (`runVM(compile(e), env, fuel) == Some(eval(e, env))`) and **constant-folding soundness** for an expression language with conditional relative jumps (`ifZero`) and lexically scoped `let` bindings using [LemmaSwift](../LemmaSwift) (`textProfile = "opaque"`, `integerModel = "mathematical"`) and Dafny 4.11 with **zero axioms** and **zero `dafny audit` findings**.

## Verified Swift Modules (`Sources/CompilerCore/`)

- [`AST.swift`](Sources/CompilerCore/AST.swift): Recursive `indirect enum Expr`, reference evaluator `eval(env:)`, and algebraic constant-folder `constantFold()`.
- [`BytecodeVM.swift`](Sources/CompilerCore/BytecodeVM.swift): `OpCode`, `VMState`, recursive `compile(_:)`, `compileOptimized(_:)`, small-step `stepVM`, bounded `execVM`, and `runVM`.

## Machine-Checked Proofs (`Proofs/CompilerCore/CompilerCorrectnessProofs.dfy`)

1. **`ConstantFoldSound`**: AST constant folding preserves `eval(env:)` for every expression and environment.
2. **`CompileCorrectAt`**: Compositional small-step VM simulation for arbitrary prefix/suffix bytecode, relative jumps (`jumpIfNonZero`, `jump`), and saved lexical environment frames (`pushEnv`, `bind`, `popEnv`).
3. **`CompilerCorrectness` & `OptimizingCompilerCorrectness`**: `runVM(compile(e), env, fuel) == Some(eval(e, env))` and `runVM(compileOptimized(e), env, fuel) == Some(eval(e, env))` — proving semantic preservation, stack-underflow freedom, and exact termination in `ExecSteps(e, env)` steps.

## Run Verification, Tests & Live SwiftUI AST/VM Debugger

```bash
./verify.sh                # lemmaswift check + dafny audit + freshness + Swift build + CompilerCoreTests
./scripts/run-app.sh       # build, sign, and launch .build/CompilerLab.app
```
