// Stack-Based Bytecode Compiler & Small-Step Virtual Machine.
// Compiles recursive ASTs (including conditional jumps and lexical `let` scopes)
// into linear bytecode and executes deterministically with stack-underflow checks.

public enum OpCode: Codable, Equatable, Hashable, Sendable {
  case push(Int)
  case load(String)
  case add
  case sub
  case mul
  case neg
  case eq
  case lt
  case jumpIfNonZero(Int)
  case jump(Int)
  case pushEnv
  case bind(String)
  case popEnv
}

public struct VMState: Codable, Equatable, Hashable, Sendable {
  public let pc: Int
  public let stack: [Int]
  public let env: [String: Int]
  public let envStack: [[String: Int]]

  public init(
    pc: Int,
    stack: [Int],
    env: [String: Int],
    envStack: [[String: Int]]
  ) {
    self.pc = pc
    self.stack = stack
    self.env = env
    self.envStack = envStack
  }
}

// Recursive compiler from Expr AST to linear stack bytecode with relative jump offsets.
//@ verify
//@ pure
public func compile(_ expr: Expr) -> [OpCode] {
  switch expr {
  case .literal(let n):
    return [.push(n)]
  case .variable(let name):
    return [.load(name)]
  case .add(let lhs, let rhs):
    return compile(lhs) + compile(rhs) + [.add]
  case .sub(let lhs, let rhs):
    return compile(lhs) + compile(rhs) + [.sub]
  case .mul(let lhs, let rhs):
    return compile(lhs) + compile(rhs) + [.mul]
  case .neg(let inner):
    return compile(inner) + [.neg]
  case .eq(let lhs, let rhs):
    return compile(lhs) + compile(rhs) + [.eq]
  case .lt(let lhs, let rhs):
    return compile(lhs) + compile(rhs) + [.lt]
  case .ifZero(let cond, let thenBranch, let elseBranch):
    let condCode = compile(cond)
    let thenCode = compile(thenBranch)
    let elseCode = compile(elseBranch)
    // If top != 0, skip over `thenCode` and the trailing `jump(elseCode.count)`.
    return condCode
      + [.jumpIfNonZero(thenCode.count + 1)]
      + thenCode
      + [.jump(elseCode.count)]
      + elseCode
  case .letBind(let name, let value, let body):
    return [.pushEnv] + compile(value) + [.bind(name)] + compile(body) + [.popEnv]
  }
}

//@ contract Compiles an expression after constant-folding it, returning compile(expr.constantFold()).
//@ verify
//@ pure
//@ ensures \result == compile(expr.constantFold())
public func compileOptimized(_ expr: Expr) -> [OpCode] {
  compile(expr.constantFold())
}

// Small-step VM semantics: executes one instruction at `state.pc`.
// Returns `nil` on any out-of-bounds pc or stack/env underflow.
//@ contract Out-of-bounds guard contract for stepVM: returns nil whenever state.pc is outside 0..<program.count, and whenever it returns a non-nil next VMState, state.pc was in bounds 0..<program.count (may also return nil on stack/env underflow).
//@ verify
//@ pure
//@ ensures (state.pc < 0 || state.pc >= program.count) ==> \result == nil
//@ ensures switch \result { case .some: 0 <= state.pc && state.pc < program.count; case .none: true }
public func stepVM(program: [OpCode], state: VMState) -> VMState? {
  if state.pc < 0 || state.pc >= program.count {
    return nil
  }
  let op = program[state.pc]
  let nextPC = state.pc + 1
  switch op {
  case .push(let n):
    return VMState(pc: nextPC, stack: state.stack + [n], env: state.env, envStack: state.envStack)
  case .load(let name):
    let v = state.env[name] ?? 0
    return VMState(pc: nextPC, stack: state.stack + [v], env: state.env, envStack: state.envStack)
  case .add:
    if state.stack.count < 2 { return nil }
    let n = state.stack.count
    let lhs = state.stack[n - 2]
    let rhs = state.stack[n - 1]
    let base = Array(state.stack[0..<(n - 2)])
    return VMState(pc: nextPC, stack: base + [lhs + rhs], env: state.env, envStack: state.envStack)
  case .sub:
    if state.stack.count < 2 { return nil }
    let n = state.stack.count
    let lhs = state.stack[n - 2]
    let rhs = state.stack[n - 1]
    let base = Array(state.stack[0..<(n - 2)])
    return VMState(pc: nextPC, stack: base + [lhs - rhs], env: state.env, envStack: state.envStack)
  case .mul:
    if state.stack.count < 2 { return nil }
    let n = state.stack.count
    let lhs = state.stack[n - 2]
    let rhs = state.stack[n - 1]
    let base = Array(state.stack[0..<(n - 2)])
    return VMState(pc: nextPC, stack: base + [lhs * rhs], env: state.env, envStack: state.envStack)
  case .neg:
    if state.stack.count < 1 { return nil }
    let n = state.stack.count
    let top = state.stack[n - 1]
    let base = Array(state.stack[0..<(n - 1)])
    return VMState(pc: nextPC, stack: base + [-top], env: state.env, envStack: state.envStack)
  case .eq:
    if state.stack.count < 2 { return nil }
    let n = state.stack.count
    let lhs = state.stack[n - 2]
    let rhs = state.stack[n - 1]
    let base = Array(state.stack[0..<(n - 2)])
    let res = lhs == rhs ? 1 : 0
    return VMState(pc: nextPC, stack: base + [res], env: state.env, envStack: state.envStack)
  case .lt:
    if state.stack.count < 2 { return nil }
    let n = state.stack.count
    let lhs = state.stack[n - 2]
    let rhs = state.stack[n - 1]
    let base = Array(state.stack[0..<(n - 2)])
    let res = lhs < rhs ? 1 : 0
    return VMState(pc: nextPC, stack: base + [res], env: state.env, envStack: state.envStack)
  case .jumpIfNonZero(let offset):
    if state.stack.count < 1 { return nil }
    let n = state.stack.count
    let top = state.stack[n - 1]
    let base = Array(state.stack[0..<(n - 1)])
    let targetPC = top != 0 ? nextPC + offset : nextPC
    return VMState(pc: targetPC, stack: base, env: state.env, envStack: state.envStack)
  case .jump(let offset):
    return VMState(pc: nextPC + offset, stack: state.stack, env: state.env, envStack: state.envStack)
  case .pushEnv:
    return VMState(pc: nextPC, stack: state.stack, env: state.env, envStack: state.envStack + [state.env])
  case .bind(let name):
    if state.stack.count < 1 { return nil }
    let n = state.stack.count
    let top = state.stack[n - 1]
    let base = Array(state.stack[0..<(n - 1)])
    var nextEnv = state.env
    nextEnv[name] = top
    return VMState(pc: nextPC, stack: base, env: nextEnv, envStack: state.envStack)
  case .popEnv:
    if state.envStack.count < 1 { return nil }
    let m = state.envStack.count
    let saved = state.envStack[m - 1]
    let restEnv = Array(state.envStack[0..<(m - 1)])
    return VMState(pc: nextPC, stack: state.stack, env: saved, envStack: restEnv)
  }
}

// Multi-step bounded VM executor.
//@ contract Base-case contract for execVM with non-negative fuel: returns state immediately when state.pc == program.count, returns nil when state.pc != program.count and fuel == 0, and otherwise steps once via stepVM and recurses with fuel - 1 (returning nil if stepVM returns nil).
//@ verify
//@ pure
//@ requires fuel >= 0
//@ ensures state.pc == program.count ==> \result == state
//@ ensures (state.pc != program.count && fuel == 0) ==> \result == nil
//@ ensures switch stepVM(program: program, state: state) { case .some(let next): (state.pc != program.count && fuel > 0) ==> \result == execVM(program: program, state: next, fuel: fuel - 1); case .none: (state.pc != program.count && fuel > 0) ==> \result == nil }
//@ decreases fuel
public func execVM(program: [OpCode], state: VMState, fuel: Int) -> VMState? {
  if state.pc == program.count {
    return state
  }
  if fuel == 0 {
    return nil
  }
  if let next = stepVM(program: program, state: state) {
    return execVM(program: program, state: next, fuel: fuel - 1)
  } else {
    return nil
  }
}

// Top-level VM entry point: returns the final result iff execution halts cleanly
// at `pc == program.count` with a single value on the stack.
//@ contract Runs program from initial VMState(pc: 0, stack: [], env: env, envStack: []) with non-negative fuel via execVM, returning the sole stack element if and only if execVM halts at pc == program.count with stack.count == 1, and nil otherwise.
//@ verify
//@ pure
//@ requires fuel >= 0
//@ ensures switch execVM(program: program, state: VMState(pc: 0, stack: [], env: env, envStack: []), fuel: fuel) { case .some(let s): (s.pc == program.count && s.stack.count == 1) ? (\result == s.stack[0]) : (\result == nil); case .none: \result == nil }
public func runVM(program: [OpCode], env: [String: Int], fuel: Int) -> Int? {
  let initial = VMState(pc: 0, stack: [], env: env, envStack: [])
  if let finalState = execVM(program: program, state: initial, fuel: fuel) {
    if finalState.pc == program.count && finalState.stack.count == 1 {
      return finalState.stack[0]
    }
    return nil
  } else {
    return nil
  }
}
