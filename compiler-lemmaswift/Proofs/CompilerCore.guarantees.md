# Guarantees: CompilerCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **4** verified contracts: 4 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `compileOptimized` | Compiles an expression after constant-folding it, returning compile(expr.constantFold()). | ✅ confirmed |
| `stepVM` | Out-of-bounds guard contract for stepVM: returns nil whenever state.pc is outside 0..<program.count, and whenever it returns a non-nil next VMState, state.pc was in bounds 0..<program.count (may also return nil on stack/env underflow). | ✅ confirmed |
| `execVM` | Base-case contract for execVM with non-negative fuel: returns state immediately when state.pc == program.count, returns nil when state.pc != program.count and fuel == 0, and otherwise steps once via stepVM and recurses with fuel - 1 (returning nil if stepVM returns nil). | ✅ confirmed |
| `runVM` | Runs program from initial VMState(pc: 0, stack: [], env: env, envStack: []) with non-negative fuel via execVM, returning the sole stack element if and only if execVM halts at pc == program.count with stack.count == 1, and nil otherwise. | ✅ confirmed |

## Confirmed Guarantees

**Compiles an expression after constant-folding it, returning compile(expr.constantFold()).** — `compileOptimized`
```swift
public func compileOptimized(_ expr: Expr) -> [OpCode]
  ensures \result == compile(expr.constantFold())
```
- Back-translation: For any expression `expr`, `compileOptimized(expr)` returns exactly the opcode list that `compile` produces for `expr.constantFold()`. The contract says nothing about whether constant folding preserves the expression's meaning, whether the compiled code evaluates correctly, or whether the output is shorter or faster than `compile(expr)`.

Note: the ensures clause reads like a definition of the function (constant-fold, then compile). The body isn't shown, but if it does exactly that, the guarantee follows directly from it.

**Out-of-bounds guard contract for stepVM: returns nil whenever state.pc is outside 0..<program.count, and whenever it returns a non-nil next VMState, state.pc was in bounds 0..<program.count (may also return nil on stack/env underflow).** — `stepVM`
```swift
public func stepVM(program: [OpCode], state: VMState) -> VMState?
  ensures (state.pc < 0 || state.pc >= program.count) ==> \result == nil
  ensures switch \result { case .some: 0 <= state.pc && state.pc < program.count; case .none: true }
```
- Back-translation: If the program counter is negative or at least the program length, `stepVM` returns nil. If it returns a state, the program counter of the input state was within `[0, program.count)`. The contract does not say that an in-range program counter yields a state, and it says nothing about the contents of a returned state (pc, stack, env or envStack).

Suspicious points: the second ensures is the contrapositive of the first, so it adds no information. Its `.none` branch is just `true`. An implementation that always returned nil would satisfy this contract.

**Base-case contract for execVM with non-negative fuel: returns state immediately when state.pc == program.count, returns nil when state.pc != program.count and fuel == 0, and otherwise steps once via stepVM and recurses with fuel - 1 (returning nil if stepVM returns nil).** — `execVM`
```swift
public func execVM(program: [OpCode], state: VMState, fuel: Int) -> VMState?
  requires fuel >= 0
  ensures state.pc == program.count ==> \result == state
  ensures (state.pc != program.count && fuel == 0) ==> \result == nil
  ensures switch stepVM(program: program, state: state) { case .some(let next): (state.pc != program.count && fuel > 0) ==> \result == execVM(program: program, state: next, fuel: fuel - 1); case .none: (state.pc != program.count && fuel > 0) ==> \result == nil }
```
- Back-translation: With non-negative fuel:
- If `state.pc` equals the program length, the result is the input state unchanged, whatever the fuel.
- Otherwise, if fuel is 0, the result is nil.
- Otherwise (fuel > 0), if `stepVM` returns a next state, the result is that of `execVM` on the next state with `fuel - 1`.
- If `stepVM` returns nil, the result is nil.

Together these cases determine the result completely in terms of `stepVM`. They are a recursive unfolding that probably mirrors the implementation (body not shown). What a step actually does is left to `stepVM`, whose contract does not specify it. The contract does not separately state that a non-nil result has `pc == program.count`; that would need an inductive argument over these clauses.

**Runs program from initial VMState(pc: 0, stack: [], env: env, envStack: []) with non-negative fuel via execVM, returning the sole stack element if and only if execVM halts at pc == program.count with stack.count == 1, and nil otherwise.** — `runVM`
```swift
public func runVM(program: [OpCode], env: [String: Int], fuel: Int) -> Int?
  requires fuel >= 0
  ensures switch execVM(program: program, state: VMState(pc: 0, stack: [], env: env, envStack: []), fuel: fuel) { case .some(let s): (s.pc == program.count && s.stack.count == 1) ? (\result == s.stack[0]) : (\result == nil); case .none: \result == nil }
```
- Back-translation: With non-negative fuel, `runVM` runs `execVM` from pc 0 with an empty stack, the given environment and an empty environment stack. It returns `stack[0]` if execution yields a state whose pc equals the program length and whose stack has exactly one element. In every other case, including `execVM` returning nil, it returns nil.

This fully determines the result in terms of `execVM`. It does not claim that running a compiled expression gives that expression's value: `compile`, `compileOptimized` and expression evaluation are not mentioned. The final environment and environment stack are not constrained or checked.

