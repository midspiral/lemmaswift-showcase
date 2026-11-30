// Expression Language AST, Denotational Semantics, and Constant-Folding Optimizer.

public indirect enum Expr: Codable, Equatable, Hashable, Sendable {
  case literal(Int)
  case variable(String)
  case add(Expr, Expr)
  case sub(Expr, Expr)
  case mul(Expr, Expr)
  case neg(Expr)
  case eq(Expr, Expr)
  case lt(Expr, Expr)
  case ifZero(cond: Expr, thenBranch: Expr, elseBranch: Expr)
  case letBind(name: String, value: Expr, body: Expr)

  // Denotational reference semantics (the source-level specification).
  //@ verify
  //@ pure
  public func eval(env: [String: Int]) -> Int {
    switch self {
    case .literal(let n):
      return n
    case .variable(let name):
      return env[name] ?? 0
    case .add(let lhs, let rhs):
      return lhs.eval(env: env) + rhs.eval(env: env)
    case .sub(let lhs, let rhs):
      return lhs.eval(env: env) - rhs.eval(env: env)
    case .mul(let lhs, let rhs):
      return lhs.eval(env: env) * rhs.eval(env: env)
    case .neg(let inner):
      return -inner.eval(env: env)
    case .eq(let lhs, let rhs):
      return lhs.eval(env: env) == rhs.eval(env: env) ? 1 : 0
    case .lt(let lhs, let rhs):
      return lhs.eval(env: env) < rhs.eval(env: env) ? 1 : 0
    case .ifZero(let cond, let thenBranch, let elseBranch):
      if cond.eval(env: env) == 0 {
        return thenBranch.eval(env: env)
      } else {
        return elseBranch.eval(env: env)
      }
    case .letBind(let name, let value, let body):
      let v = value.eval(env: env)
      var nextEnv = env
      nextEnv[name] = v
      return body.eval(env: nextEnv)
    }
  }

  // Constant-folding & algebraic simplification front-end pass.
  //@ verify
  //@ pure
  public func constantFold() -> Expr {
    switch self {
    case .literal(_), .variable(_):
      return self
    case .add(let lhs, let rhs):
      let fl = lhs.constantFold()
      let fr = rhs.constantFold()
      switch fl {
      case .literal(let a):
        switch fr {
        case .literal(let b):
          return .literal(a + b)
        default:
          return a == 0 ? fr : .add(fl, fr)
        }
      default:
        switch fr {
        case .literal(let b):
          return b == 0 ? fl : .add(fl, fr)
        default:
          return .add(fl, fr)
        }
      }
    case .sub(let lhs, let rhs):
      let fl = lhs.constantFold()
      let fr = rhs.constantFold()
      switch fl {
      case .literal(let a):
        switch fr {
        case .literal(let b):
          return .literal(a - b)
        default:
          return .sub(fl, fr)
        }
      default:
        switch fr {
        case .literal(let b):
          return b == 0 ? fl : .sub(fl, fr)
        default:
          return .sub(fl, fr)
        }
      }
    case .mul(let lhs, let rhs):
      let fl = lhs.constantFold()
      let fr = rhs.constantFold()
      switch fl {
      case .literal(let a):
        if a == 0 { return .literal(0) }
        switch fr {
        case .literal(let b):
          return .literal(a * b)
        default:
          return a == 1 ? fr : .mul(fl, fr)
        }
      default:
        switch fr {
        case .literal(let b):
          if b == 0 { return .literal(0) }
          return b == 1 ? fl : .mul(fl, fr)
        default:
          return .mul(fl, fr)
        }
      }
    case .neg(let inner):
      let fi = inner.constantFold()
      switch fi {
      case .literal(let a):
        return .literal(-a)
      case .neg(let innerInner):
        return innerInner
      default:
        return .neg(fi)
      }
    case .eq(let lhs, let rhs):
      let fl = lhs.constantFold()
      let fr = rhs.constantFold()
      switch fl {
      case .literal(let a):
        switch fr {
        case .literal(let b):
          return .literal(a == b ? 1 : 0)
        default:
          return .eq(fl, fr)
        }
      default:
        return .eq(fl, fr)
      }
    case .lt(let lhs, let rhs):
      let fl = lhs.constantFold()
      let fr = rhs.constantFold()
      switch fl {
      case .literal(let a):
        switch fr {
        case .literal(let b):
          return .literal(a < b ? 1 : 0)
        default:
          return .lt(fl, fr)
        }
      default:
        return .lt(fl, fr)
      }
    case .ifZero(let cond, let thenBranch, let elseBranch):
      let fc = cond.constantFold()
      let ft = thenBranch.constantFold()
      let fe = elseBranch.constantFold()
      switch fc {
      case .literal(let n):
        return n == 0 ? ft : fe
      default:
        return .ifZero(cond: fc, thenBranch: ft, elseBranch: fe)
      }
    case .letBind(let name, let value, let body):
      return .letBind(name: name, value: value.constantFold(), body: body.constantFold())
    }
  }
}
