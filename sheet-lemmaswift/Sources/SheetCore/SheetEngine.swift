import Foundation

public struct EvaluationPlan: Equatable, Sendable {
  public let order: [CellRef]
  public let resolved: Set<CellRef>
  public let ranks: [CellRef: Int]
  public let deps: [CellRef: Set<CellRef>]
  public let cycleCells: Set<CellRef>

  public init(
    order: [CellRef],
    resolved: Set<CellRef>,
    ranks: [CellRef: Int],
    deps: [CellRef: Set<CellRef>],
    cycleCells: Set<CellRef>
  ) {
    self.order = order
    self.resolved = resolved
    self.ranks = ranks
    self.deps = deps
    self.cycleCells = cycleCells
  }
}

public struct SheetEvaluation: Equatable, Sendable {
  public let values: [CellRef: CellValue]
  public let order: [CellRef]
  public let ranks: [CellRef: Int]
  public let deps: [CellRef: Set<CellRef>]
  public let cycleCells: Set<CellRef>

  public init(
    values: [CellRef: CellValue],
    order: [CellRef],
    ranks: [CellRef: Int],
    deps: [CellRef: Set<CellRef>],
    cycleCells: Set<CellRef>
  ) {
    self.values = values
    self.order = order
    self.ranks = ranks
    self.deps = deps
    self.cycleCells = cycleCells
  }
}

public struct CheckedArith {
  public static let maxSafeInt: Int = 9_223_372_036_854_775_807
  public static let minSafeInt: Int = -9_223_372_036_854_775_807

  //@ verify
  //@ pure
  //@ ensures a == -9_223_372_036_854_775_808 ==> \result == .error(.overflow)
  //@ ensures a != -9_223_372_036_854_775_808 ==> \result == .number(-a)
  public static func neg(_ a: Int) -> CellValue {
    if a == Int.min {
      return .error(.overflow)
    }
    return .number(-a)
  }

  //@ verify
  //@ pure
  //@ ensures switch \result { case .number(let n): n == a + b && n != -9_223_372_036_854_775_808; case .error(let e): e == .overflow; default: false }
  public static func add(_ a: Int, _ b: Int) -> CellValue {
    let res = a.addingReportingOverflow(b)
    if res.overflow || res.partialValue == Int.min {
      return .error(.overflow)
    }
    return .number(res.partialValue)
  }

  //@ verify
  //@ pure
  //@ ensures switch \result { case .number(let n): n == a - b && n != -9_223_372_036_854_775_808; case .error(let e): e == .overflow; default: false }
  public static func sub(_ a: Int, _ b: Int) -> CellValue {
    let res = a.subtractingReportingOverflow(b)
    if res.overflow || res.partialValue == Int.min {
      return .error(.overflow)
    }
    return .number(res.partialValue)
  }

  //@ verify
  //@ pure
  //@ requires a >= 0 && b >= 0
  //@ decreases b
  public static func mulNonNeg(_ a: Int, _ b: Int) -> Int? {
    if a == 0 || b == 0 {
      return 0
    }
    if b == 1 {
      return a
    }
    guard let half = CheckedArith.mulNonNeg(a, b / 2) else {
      return nil
    }
    let doubled = half.addingReportingOverflow(half)
    if doubled.overflow {
      return nil
    }
    if b % 2 == 0 {
      return doubled.partialValue
    }
    let plusA = doubled.partialValue.addingReportingOverflow(a)
    if plusA.overflow {
      return nil
    }
    return plusA.partialValue
  }

  //@ verify
  //@ pure
  public static func mul(_ a: Int, _ b: Int) -> CellValue {
    if a == 0 || b == 0 {
      return .number(0)
    }
    if a == Int.min || b == Int.min {
      return .error(.overflow)
    }
    let negResult = (a < 0) != (b < 0)
    let absA = a < 0 ? -a : a
    let absB = b < 0 ? -b : b
    guard let mag = CheckedArith.mulNonNeg(absA, absB) else {
      return .error(.overflow)
    }
    if mag == Int.min {
      return .error(.overflow)
    }
    return negResult ? .number(-mag) : .number(mag)
  }

  //@ verify
  //@ pure
  //@ ensures b == 0 ==> \result == .error(.divByZero)
  //@ ensures (b != 0 && a == -9_223_372_036_854_775_808 && b == -1) ==> \result == .error(.overflow)
  //@ ensures switch \result { case .number(let n): b != 0 && n == a / b; case .error: true; default: false }
  public static func div(_ a: Int, _ b: Int) -> CellValue {
    if b == 0 {
      return .error(.divByZero)
    }
    if a == Int.min && b == -1 {
      return .error(.overflow)
    }
    let q = a / b
    if q == Int.min {
      return .error(.overflow)
    }
    return .number(q)
  }

  //@ verify
  //@ pure
  public static func evalCmp(_ op: CmpOp, _ a: Int, _ b: Int) -> Bool {
    switch op {
    case .eq: return a == b
    case .ne: return a != b
    case .lt: return a < b
    case .le: return a <= b
    case .gt: return a > b
    case .ge: return a >= b
    }
  }
}

//@ verify
//@ pure
public func exprDependsOn(_ expr: FormulaExpr, _ target: CellRef) -> Bool {
  switch expr {
  case .lit:
    return false
  case .ref(let r):
    return r == target
  case .neg(let inner):
    return exprDependsOn(inner, target)
  case .binary(_, let lhs, let rhs):
    return exprDependsOn(lhs, target) || exprDependsOn(rhs, target)
  case .aggregate(_, let range):
    return range.isValid && range.cellCount <= CellRange.maxExpandedCells && range.contains(target)
  case .ifExpr(_, let cl, let cr, let thenE, let elseE):
    return exprDependsOn(cl, target)
      || exprDependsOn(cr, target)
      || exprDependsOn(thenE, target)
      || exprDependsOn(elseE, target)
  }
}

//@ verify
//@ pure
public func contentDependsOn(_ content: CellContent, _ target: CellRef) -> Bool {
  switch content {
  case .formula(_, let expr):
    return exprDependsOn(expr, target)
  case .blank, .number, .text, .invalidFormula:
    return false
  }
}

//@ verify
//@ ensures \result.count <= 10_000
public func exprDependencies(_ expr: FormulaExpr) -> Set<CellRef> {
  switch expr {
  case .lit:
    return []
  case .ref(let r):
    return [r]
  case .neg(let inner):
    return exprDependencies(inner)
  case .binary(_, let lhs, let rhs):
    let dl = exprDependencies(lhs)
    let dr = exprDependencies(rhs)
    let merged = dl.union(dr)
    return merged.count <= 10_000 ? merged : dl
  case .aggregate(_, let range):
    guard range.isValid && range.cellCount <= CellRange.maxExpandedCells else {
      return []
    }
    let cells = range.expandCells()
    var out: Set<CellRef> = []
    for ref in cells {
      //@ invariant out.count <= 10_000
      if out.count < 10_000 {
        out.insert(ref)
      }
    }
    return out
  case .ifExpr(_, let cl, let cr, let thenE, let elseE):
    let d1 = exprDependencies(cl).union(exprDependencies(cr))
    let d2 = exprDependencies(thenE).union(exprDependencies(elseE))
    let merged = d1.union(d2)
    return merged.count <= 10_000 ? merged : (d1.count <= 10_000 ? d1 : [])
  }
}

//@ verify
//@ requires keys.count <= 256
//@ ensures \result.count <= keys.count
//@ ensures forall(m, (0 <= m && m < keys.count) ==> (\result.contains(keys[m]) == contentDependsOn(content, keys[m])))
public func cellDepsInKeys(_ content: CellContent, _ keys: [CellRef]) -> Set<CellRef> {
  var deps: Set<CellRef> = []
  for k in keys {
    //@ invariant deps.count <= \index
    //@ invariant forall(q, (0 <= q && q < keys.count && !contentDependsOn(content, keys[q])) ==> !deps.contains(keys[q]))
    //@ invariant forall(m, (0 <= m && m < \index) ==> (deps.contains(keys[m]) == contentDependsOn(content, keys[m])))
    if contentDependsOn(content, k) {
      deps.insert(k)
    }
  }
  return deps
}

//@ verify
//@ pure
//@ requires 0 <= idx && idx <= cells.count
//@ requires 0 <= count && count <= idx
//@ requires hasNum == (count > 0)
//@ decreases cells.count - idx
public func evalAggregateStep(
  _ op: AggOp,
  _ cells: [CellRef],
  _ idx: Int,
  _ env: [CellRef: CellValue],
  _ sum: Int,
  _ count: Int,
  _ minVal: Int,
  _ maxVal: Int,
  _ hasNum: Bool
) -> CellValue {
  if idx == cells.count {
    switch op {
    case .sum:
      return .number(sum)
    case .count:
      return .number(count)
    case .avg:
      return CheckedArith.div(sum, count)
    case .min:
      return hasNum ? .number(minVal) : .number(0)
    case .max:
      return hasNum ? .number(maxVal) : .number(0)
    }
  }
  let val = env[cells[idx]] ?? .blank
  switch val {
  case .error(let err):
    return .error(err)
  case .number(let n):
    let nextSum = CheckedArith.add(sum, n)
    switch nextSum {
    case .number(let s):
      let nextMin = hasNum ? (n < minVal ? n : minVal) : n
      let nextMax = hasNum ? (n > maxVal ? n : maxVal) : n
      return evalAggregateStep(op, cells, idx + 1, env, s, count + 1, nextMin, nextMax, true)
    case .error(let e):
      return .error(e)
    default:
      return .error(.overflow)
    }
  case .blank, .text:
    return evalAggregateStep(op, cells, idx + 1, env, sum, count, minVal, maxVal, hasNum)
  }
}

//@ verify
//@ pure
//@ requires range.isValid && range.cellCount <= 256
public func evalAggregate(_ op: AggOp, _ range: CellRange, _ env: [CellRef: CellValue]) -> CellValue {
  let cells = range.expandCells()
  return evalAggregateStep(op, cells, 0, env, 0, 0, 0, 0, false)
}

//@ verify
//@ pure
public func evalExpr(_ expr: FormulaExpr, _ env: [CellRef: CellValue]) -> CellValue {
  switch expr {
  case .lit(let n):
    if n == Int.min {
      return .error(.overflow)
    }
    return .number(n)

  case .ref(let r):
    let val = env[r] ?? .blank
    switch val {
    case .blank:
      return .number(0)
    case .number(let n):
      return .number(n)
    case .error(let e):
      return .error(e)
    case .text:
      return .error(.typeMismatch)
    }

  case .neg(let inner):
    let v = evalExpr(inner, env)
    switch v {
    case .number(let n):
      return CheckedArith.neg(n)
    case .error(let e):
      return .error(e)
    default:
      return .error(.typeMismatch)
    }

  case .binary(let op, let lhs, let rhs):
    let lv = evalExpr(lhs, env)
    switch lv {
    case .error(let e):
      return .error(e)
    case .number(let a):
      let rv = evalExpr(rhs, env)
      switch rv {
      case .error(let e):
        return .error(e)
      case .number(let b):
        switch op {
        case .add: return CheckedArith.add(a, b)
        case .sub: return CheckedArith.sub(a, b)
        case .mul: return CheckedArith.mul(a, b)
        case .div: return CheckedArith.div(a, b)
        }
      default:
        return .error(.typeMismatch)
      }
    default:
      return .error(.typeMismatch)
    }

  case .aggregate(let op, let range):
    if range.isValid && range.cellCount <= CellRange.maxExpandedCells {
      return evalAggregate(op, range, env)
    }
    return .error(.invalidRef)

  case .ifExpr(let cmp, let cl, let cr, let thenE, let elseE):
    let lv = evalExpr(cl, env)
    switch lv {
    case .error(let e):
      return .error(e)
    case .number(let a):
      let rv = evalExpr(cr, env)
      switch rv {
      case .error(let e):
        return .error(e)
      case .number(let b):
        if CheckedArith.evalCmp(cmp, a, b) {
          return evalExpr(thenE, env)
        } else {
          return evalExpr(elseE, env)
        }
      default:
        return .error(.typeMismatch)
      }
    default:
      return .error(.typeMismatch)
    }
  }
}

//@ verify
//@ pure
public func evalContent(_ content: CellContent, _ env: [CellRef: CellValue]) -> CellValue {
  switch content {
  case .blank:
    return .blank
  case .number(let n):
    if n == Int.min {
      return .error(.overflow)
    }
    return .number(n)
  case .text(let s):
    return .text(s)
  case .formula(_, let expr):
    return evalExpr(expr, env)
  case .invalidFormula(_, let err):
    return .error(err)
  }
}

//@ verify
//@ requires keys.count <= 256
//@ requires forall(i, (0 <= i && i < keys.count) ==> forall(j, (i < j && j < keys.count) ==> keys[i] != keys[j]))
//@ ensures \result.count <= keys.count
//@ ensures forall(m, (0 <= m && m < keys.count) ==> \result[keys[m]] != nil)
//@ ensures forall(m, (0 <= m && m < keys.count) ==> forall(q, (0 <= q && q < keys.count) ==> (\result[keys[m]]!.contains(keys[q]) == contentDependsOn(cells[keys[m]] ?? .blank, keys[q]))))
public func buildDependencyMap(keys: [CellRef], cells: [CellRef: CellContent]) -> [CellRef: Set<CellRef>] {
  var depsMap: [CellRef: Set<CellRef>] = [:]
  for k in keys {
    //@ invariant depsMap.count <= \index
    //@ invariant forall(m, (0 <= m && m < \index) ==> depsMap[keys[m]] != nil)
    //@ invariant forall(m, (0 <= m && m < \index) ==> forall(q, (0 <= q && q < keys.count) ==> (depsMap[keys[m]]!.contains(keys[q]) == contentDependsOn(cells[keys[m]] ?? .blank, keys[q]))))
    let content = cells[k] ?? .blank
    depsMap[k] = cellDepsInKeys(content, keys)
  }
  return depsMap
}

//@ verify
//@ requires keys.count <= 256
//@ requires forall(m, (0 <= m && m < keys.count) ==> depsMap[keys[m]] != nil)
//@ ensures switch \result { case .some(let idx): 0 <= idx && idx < keys.count && unresolved.contains(keys[idx]) && depsMap[keys[idx]]!.isSubset(of: resolved); case .none: forall(m, (0 <= m && m < keys.count && unresolved.contains(keys[m])) ==> !depsMap[keys[m]]!.isSubset(of: resolved)) }
public func findNextReadyKey(
  keys: [CellRef],
  depsMap: [CellRef: Set<CellRef>],
  resolved: Set<CellRef>,
  unresolved: Set<CellRef>
) -> Int? {
  var i = 0
  while i < keys.count {
    //@ invariant 0 <= i && i <= keys.count
    //@ invariant forall(m, (0 <= m && m < i && unresolved.contains(keys[m])) ==> !depsMap[keys[m]]!.isSubset(of: resolved))
    //@ decreases keys.count - i
    let k = keys[i]
    if unresolved.contains(k) {
      let activeDeps = depsMap[k] ?? []
      if activeDeps.isSubset(of: resolved) {
        return i
      }
    }
    i += 1
  }
  return nil
}

//@ verify
//@ requires keys.count <= 256
//@ requires forall(i, (0 <= i && i < keys.count) ==> forall(j, (i < j && j < keys.count) ==> keys[i] != keys[j]))
//@ requires forall(m, (0 <= m && m < keys.count) ==> depsMap[keys[m]] != nil)
//@ ensures \result.order.count <= keys.count
//@ ensures \result.resolved.count == \result.order.count
//@ ensures \result.order.count + \result.cycleCells.count == keys.count
//@ ensures \result.deps == depsMap
//@ ensures \result.resolved.isDisjoint(with: \result.cycleCells)
//@ ensures forall(i, (0 <= i && i < \result.order.count) ==> (\result.resolved.contains(\result.order[i]) && \result.ranks[\result.order[i]] == i))
//@ ensures forall(i, (0 <= i && i < \result.order.count) ==> forall(j, (i < j && j < \result.order.count) ==> \result.order[i] != \result.order[j]))
//@ ensures forall(m, (0 <= m && m < keys.count) ==> (\result.resolved.contains(keys[m]) != \result.cycleCells.contains(keys[m])))
//@ ensures forall(m, (0 <= m && m < keys.count && \result.resolved.contains(keys[m])) ==> (\result.ranks[keys[m]] != nil && 0 <= \result.ranks[keys[m]]! && \result.ranks[keys[m]]! < \result.order.count && \result.order[\result.ranks[keys[m]]!] == keys[m]))
//@ ensures forall(i, (0 <= i && i < \result.order.count) ==> (\result.deps[\result.order[i]] != nil && forall(m, (0 <= m && m < keys.count && \result.deps[\result.order[i]]!.contains(keys[m])) ==> (\result.ranks[keys[m]] != nil && 0 <= \result.ranks[keys[m]]! && \result.ranks[keys[m]]! < i && \result.order[\result.ranks[keys[m]]!] == keys[m]))))
//@ ensures forall(m, (0 <= m && m < keys.count && \result.cycleCells.contains(keys[m])) ==> !\result.deps[keys[m]]!.isSubset(of: \result.resolved))
public func computeTopologicalPlan(keys: [CellRef], depsMap: [CellRef: Set<CellRef>]) -> EvaluationPlan {
  var unresolved: Set<CellRef> = []
  for k in keys {
    //@ invariant unresolved.count == \index
    //@ invariant forall(m, (0 <= m && m < \index) ==> unresolved.contains(keys[m]))
    //@ invariant forall(m, (\index <= m && m < keys.count) ==> !unresolved.contains(keys[m]))
    unresolved.insert(k)
  }

  var resolved: Set<CellRef> = []
  var order: [CellRef] = []
  var ranks: [CellRef: Int] = [:]
  var done = false

  while !done {
    //@ invariant resolved.isDisjoint(with: unresolved)
    //@ invariant order.count == resolved.count
    //@ invariant order.count + unresolved.count == keys.count
    //@ invariant ranks.count == order.count
    //@ invariant forall(m, (0 <= m && m < keys.count) ==> (resolved.contains(keys[m]) != unresolved.contains(keys[m])))
    //@ invariant forall(i, (0 <= i && i < order.count) ==> (resolved.contains(order[i]) && ranks[order[i]] == i && depsMap[order[i]] != nil))
    //@ invariant forall(m, (0 <= m && m < keys.count) ==> (resolved.contains(keys[m]) == (ranks[keys[m]] != nil)))
    //@ invariant forall(m, (0 <= m && m < keys.count && ranks[keys[m]] != nil) ==> (0 <= ranks[keys[m]]! && ranks[keys[m]]! < order.count && order[ranks[keys[m]]!] == keys[m]))
    //@ invariant forall(i, (0 <= i && i < order.count) ==> forall(m, (0 <= m && m < keys.count && depsMap[order[i]]!.contains(keys[m])) ==> (ranks[keys[m]] != nil && 0 <= ranks[keys[m]]! && ranks[keys[m]]! < i)))
    //@ invariant done ==> forall(m, (0 <= m && m < keys.count && unresolved.contains(keys[m])) ==> !depsMap[keys[m]]!.isSubset(of: resolved))
    //@ decreases (done ? 0 : 1) + unresolved.count
    if let idx = findNextReadyKey(keys: keys, depsMap: depsMap, resolved: resolved, unresolved: unresolved) {
      let k = keys[idx]
      let nextRank = order.count
      order.append(k)
      resolved.insert(k)
      let _ = unresolved.remove(k)
      ranks[k] = nextRank
    } else {
      done = true
    }
  }

  return EvaluationPlan(order: order, resolved: resolved, ranks: ranks, deps: depsMap, cycleCells: unresolved)
}

//@ verify
//@ requires keys.count <= 256
//@ requires forall(i, (0 <= i && i < keys.count) ==> forall(j, (i < j && j < keys.count) ==> keys[i] != keys[j]))
//@ ensures \result.order.count <= keys.count
//@ ensures \result.resolved.isDisjoint(with: \result.cycleCells)
//@ ensures forall(i, (0 <= i && i < \result.order.count) ==> (\result.resolved.contains(\result.order[i]) && \result.ranks[\result.order[i]] == i))
//@ ensures forall(m, (0 <= m && m < keys.count) ==> (\result.resolved.contains(keys[m]) != \result.cycleCells.contains(keys[m])))
//@ ensures forall(m, (0 <= m && m < keys.count) ==> \result.deps[keys[m]] != nil)
public func computeEvaluationPlan(keys: [CellRef], cells: [CellRef: CellContent]) -> EvaluationPlan {
  let depsMap = buildDependencyMap(keys: keys, cells: cells)
  return computeTopologicalPlan(keys: keys, depsMap: depsMap)
}

//@ verify
public func evaluateCellValue(_ content: CellContent, _ env: [CellRef: CellValue]) -> CellValue {
  return evalContent(content, env)
}

public struct SheetModel: Equatable, Sendable {
  public static let maxCells: Int = 256
  public static let maxHistory: Int = 64

  public var cells: [CellRef: CellContent] = [:]
  public var undoStack: [[CellRef: CellContent]] = []
  public var redoStack: [[CellRef: CellContent]] = []

  //@ verify
  //@ ensures \result.cells.isEmpty && \result.undoStack.isEmpty && \result.redoStack.isEmpty
  public init() {
    self.cells = [:]
    self.undoStack = []
    self.redoStack = []
  }

  //@ verify
  //@ requires ref.isValid
  //@ requires cells.count < 256
  //@ requires undoStack.count < 64
  //@ ensures undoStack.count == \old(self).undoStack.count + 1
  //@ ensures undoStack[undoStack.count - 1] == \old(self).cells
  //@ ensures redoStack.isEmpty
  //@ ensures content == .blank ==> cells[ref] == nil
  //@ ensures content != .blank ==> cells[ref] == content
  public mutating func setCell(_ ref: CellRef, content: CellContent) {
    undoStack.append(cells)
    redoStack = []
    if content == .blank {
      cells[ref] = nil
    } else {
      cells[ref] = content
    }
  }

  //@ verify
  //@ requires redoStack.count < 64
  //@ ensures \old(self).undoStack.isEmpty ==> (!\result && self == \old(self))
  //@ ensures !\old(self).undoStack.isEmpty ==> (\result && cells == \old(self).undoStack[\old(self).undoStack.count - 1] && undoStack.count == \old(self).undoStack.count - 1 && redoStack.count == \old(self).redoStack.count + 1 && redoStack[redoStack.count - 1] == \old(self).cells)
  public mutating func undo() -> Bool {
    guard !undoStack.isEmpty else {
      return false
    }
    redoStack.append(cells)
    let prev = undoStack[undoStack.count - 1]
    undoStack = Array(undoStack[0..<(undoStack.count - 1)])
    cells = prev
    return true
  }

  //@ verify
  //@ requires undoStack.count < 64
  //@ ensures \old(self).redoStack.isEmpty ==> (!\result && self == \old(self))
  //@ ensures !\old(self).redoStack.isEmpty ==> (\result && cells == \old(self).redoStack[\old(self).redoStack.count - 1] && redoStack.count == \old(self).redoStack.count - 1 && undoStack.count == \old(self).undoStack.count + 1 && undoStack[undoStack.count - 1] == \old(self).cells)
  public mutating func redo() -> Bool {
    guard !redoStack.isEmpty else {
      return false
    }
    undoStack.append(cells)
    let next = redoStack[redoStack.count - 1]
    redoStack = Array(redoStack[0..<(redoStack.count - 1)])
    cells = next
    return true
  }

  //@ verify
  //@ requires activeKeys.count <= 256
  //@ requires forall(i, (0 <= i && i < activeKeys.count) ==> forall(j, (i < j && j < activeKeys.count) ==> activeKeys[i] != activeKeys[j]))
  //@ ensures \result.order.count <= activeKeys.count
  //@ ensures forall(m, (0 <= m && m < activeKeys.count && \result.cycleCells.contains(activeKeys[m])) ==> \result.values[activeKeys[m]] == .error(.cycle))
  public func evaluate(activeKeys: [CellRef]) -> SheetEvaluation {
    let plan = computeEvaluationPlan(keys: activeKeys, cells: cells)
    var values: [CellRef: CellValue] = [:]

    for k in activeKeys {
      //@ invariant values.count <= \index
      //@ invariant forall(m, (0 <= m && m < \index && plan.cycleCells.contains(activeKeys[m])) ==> values[activeKeys[m]] == .error(.cycle))
      if plan.cycleCells.contains(k) {
        values[k] = .error(.cycle)
      }
    }

    for ref in plan.order {
      //@ invariant values.count <= activeKeys.count + \index
      //@ invariant forall(m, (0 <= m && m < activeKeys.count && plan.cycleCells.contains(activeKeys[m])) ==> values[activeKeys[m]] == .error(.cycle))
      let content = cells[ref] ?? .blank
      values[ref] = evaluateCellValue(content, values)
    }

    return SheetEvaluation(values: values, order: plan.order, ranks: plan.ranks, deps: plan.deps, cycleCells: plan.cycleCells)
  }
}
