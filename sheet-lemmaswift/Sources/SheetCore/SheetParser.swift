import Foundation

public enum Token: Equatable, Hashable, Sendable {
  case number(Int)
  case ident(String)
  case plus
  case minus
  case star
  case slash
  case lparen
  case rparen
  case comma
  case colon
  case eq
  case ne
  case lt
  case le
  case gt
  case ge
}

public struct ParsedNode: Equatable, Hashable, Sendable {
  public let expr: FormulaExpr
  public let nextPos: Int

  public init(expr: FormulaExpr, nextPos: Int) {
    self.expr = expr
    self.nextPos = nextPos
  }
}

//@ verify
//@ pure
public func isAsciiDigit(_ c: Character) -> Bool {
  return c == "0" || c == "1" || c == "2" || c == "3" || c == "4"
    || c == "5" || c == "6" || c == "7" || c == "8" || c == "9"
}

//@ verify
//@ pure
public func isAsciiUpper(_ c: Character) -> Bool {
  return CellRef.columnIndex(c) != nil
}

//@ contract Attempts to tokenize a formula string of length <= 256; if it succeeds, produces at most input.count tokens (may throw SheetError on invalid input).
//@ verify
//@ requires input.count <= 256
//@ ensures switch \result { case .success(let toks): toks.count <= input.count; case .failure: true }
public func tokenizeFormula(_ input: String) throws(SheetError) -> [Token] {
  let s = input.uppercased()
  var tokens: [Token] = []
  var idx = 0
  let total = s.count

  while idx < total {
    //@ invariant 0 <= idx && idx <= total
    //@ invariant tokens.count <= idx
    //@ decreases total - idx
    let ch = s[s.index(s.startIndex, offsetBy: idx)]
    if ch == " " || ch == "\t" {
      idx += 1
    } else if isAsciiDigit(ch) {
      let start = idx
      var end = idx + 1
      while end < total && isAsciiDigit(s[s.index(s.startIndex, offsetBy: end)]) {
        //@ invariant start < end && end <= total
        //@ decreases total - end
        end += 1
      }
      let slice = String(s[s.index(s.startIndex, offsetBy: start)..<s.index(s.startIndex, offsetBy: end)])
      guard let value = Int(slice, radix: 10) else {
        throw .overflow
      }
      if value == Int.min {
        throw .overflow
      }
      tokens.append(.number(value))
      idx = end
    } else if isAsciiUpper(ch) {
      let start = idx
      var end = idx + 1
      while end < total {
        //@ invariant start < end && end <= total
        //@ decreases total - end
        let nextCh = s[s.index(s.startIndex, offsetBy: end)]
        if isAsciiUpper(nextCh) || isAsciiDigit(nextCh) {
          end += 1
        } else {
          break
        }
      }
      let word = String(s[s.index(s.startIndex, offsetBy: start)..<s.index(s.startIndex, offsetBy: end)])
      tokens.append(.ident(word))
      idx = end
    } else if ch == "+" {
      tokens.append(.plus)
      idx += 1
    } else if ch == "-" {
      tokens.append(.minus)
      idx += 1
    } else if ch == "*" {
      tokens.append(.star)
      idx += 1
    } else if ch == "/" {
      tokens.append(.slash)
      idx += 1
    } else if ch == "(" {
      tokens.append(.lparen)
      idx += 1
    } else if ch == ")" {
      tokens.append(.rparen)
      idx += 1
    } else if ch == "," {
      tokens.append(.comma)
      idx += 1
    } else if ch == ":" {
      tokens.append(.colon)
      idx += 1
    } else if ch == "=" {
      tokens.append(.eq)
      idx += 1
    } else if ch == "!" {
      if idx + 1 < total && s[s.index(s.startIndex, offsetBy: idx + 1)] == "=" {
        tokens.append(.ne)
        idx += 2
      } else {
        throw .parseError
      }
    } else if ch == "<" {
      if idx + 1 < total && s[s.index(s.startIndex, offsetBy: idx + 1)] == "=" {
        tokens.append(.le)
        idx += 2
      } else if idx + 1 < total && s[s.index(s.startIndex, offsetBy: idx + 1)] == ">" {
        tokens.append(.ne)
        idx += 2
      } else {
        tokens.append(.lt)
        idx += 1
      }
    } else if ch == ">" {
      if idx + 1 < total && s[s.index(s.startIndex, offsetBy: idx + 1)] == "=" {
        tokens.append(.ge)
        idx += 2
      } else {
        tokens.append(.gt)
        idx += 1
      }
    } else {
      throw .parseError
    }
  }
  return tokens
}

//@ verify
//@ pure
public func parseAggOpName(_ name: String) -> AggOp? {
  if name == "SUM" {
    return .sum
  } else if name == "AVG" {
    return .avg
  } else if name == "MIN" {
    return .min
  } else if name == "MAX" {
    return .max
  } else if name == "COUNT" {
    return .count
  }
  return nil
}

//@ verify
//@ pure
public func tokenToCmpOp(_ tok: Token) -> CmpOp? {
  switch tok {
  case .eq: return .eq
  case .ne: return .ne
  case .lt: return .lt
  case .le: return .le
  case .gt: return .gt
  case .ge: return .ge
  default: return nil
  }
}

//@ contract Progress contract for additive parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure).
//@ verify
//@ requires 0 <= pos && pos <= tokens.count
//@ requires tokens.count <= 256
//@ requires 0 <= fuel && fuel <= 64
//@ ensures switch \result { case .success(let node): pos < node.nextPos && node.nextPos <= tokens.count; case .failure: true }
//@ decreases fuel * 5 + 4
public func parseAddSub(_ tokens: [Token], at pos: Int, fuel: Int) throws(SheetError) -> ParsedNode {
  guard fuel > 0 else {
    throw .parseError
  }
  let first = try parseMulDiv(tokens, at: pos, fuel: fuel)
  var expr = first.expr
  var cur = first.nextPos

  while cur < tokens.count {
    //@ invariant pos < cur && cur <= tokens.count
    //@ decreases tokens.count - cur
    let tok = tokens[cur]
    if tok == .plus {
      let rhs = try parseMulDiv(tokens, at: cur + 1, fuel: fuel - 1)
      expr = .binary(.add, expr, rhs.expr)
      cur = rhs.nextPos
    } else if tok == .minus {
      let rhs = try parseMulDiv(tokens, at: cur + 1, fuel: fuel - 1)
      expr = .binary(.sub, expr, rhs.expr)
      cur = rhs.nextPos
    } else {
      break
    }
  }
  return ParsedNode(expr: expr, nextPos: cur)
}

//@ contract Progress contract for multiplicative parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure).
//@ verify
//@ requires 0 <= pos && pos <= tokens.count
//@ requires tokens.count <= 256
//@ requires 0 <= fuel && fuel <= 64
//@ ensures switch \result { case .success(let node): pos < node.nextPos && node.nextPos <= tokens.count; case .failure: true }
//@ decreases fuel * 5 + 3
public func parseMulDiv(_ tokens: [Token], at pos: Int, fuel: Int) throws(SheetError) -> ParsedNode {
  guard fuel > 0 else {
    throw .parseError
  }
  let first = try parseUnary(tokens, at: pos, fuel: fuel)
  var expr = first.expr
  var cur = first.nextPos

  while cur < tokens.count {
    //@ invariant pos < cur && cur <= tokens.count
    //@ decreases tokens.count - cur
    let tok = tokens[cur]
    if tok == .star {
      let rhs = try parseUnary(tokens, at: cur + 1, fuel: fuel - 1)
      expr = .binary(.mul, expr, rhs.expr)
      cur = rhs.nextPos
    } else if tok == .slash {
      let rhs = try parseUnary(tokens, at: cur + 1, fuel: fuel - 1)
      expr = .binary(.div, expr, rhs.expr)
      cur = rhs.nextPos
    } else {
      break
    }
  }
  return ParsedNode(expr: expr, nextPos: cur)
}

//@ contract Progress contract for unary parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure).
//@ verify
//@ requires 0 <= pos && pos <= tokens.count
//@ requires tokens.count <= 256
//@ requires 0 <= fuel && fuel <= 64
//@ ensures switch \result { case .success(let node): pos < node.nextPos && node.nextPos <= tokens.count; case .failure: true }
//@ decreases fuel * 5 + 2
public func parseUnary(_ tokens: [Token], at pos: Int, fuel: Int) throws(SheetError) -> ParsedNode {
  guard fuel > 0 && pos < tokens.count else {
    throw .parseError
  }
  if tokens[pos] == .minus {
    let inner = try parseUnary(tokens, at: pos + 1, fuel: fuel - 1)
    return ParsedNode(expr: .neg(inner.expr), nextPos: inner.nextPos)
  }
  return try parsePrimary(tokens, at: pos, fuel: fuel)
}

//@ contract Progress contract for primary parsing: given bounded tokens, pos, and fuel, if parsing succeeds then node.nextPos strictly advances past pos and stays within tokens.count (may throw SheetError on failure).
//@ verify
//@ requires 0 <= pos && pos <= tokens.count
//@ requires tokens.count <= 256
//@ requires 0 <= fuel && fuel <= 64
//@ ensures switch \result { case .success(let node): pos < node.nextPos && node.nextPos <= tokens.count; case .failure: true }
//@ decreases fuel * 5 + 1
public func parsePrimary(_ tokens: [Token], at pos: Int, fuel: Int) throws(SheetError) -> ParsedNode {
  guard fuel > 0 && pos < tokens.count else {
    throw .parseError
  }
  switch tokens[pos] {
  case .number(let n):
    return ParsedNode(expr: .lit(n), nextPos: pos + 1)

  case .lparen:
    let inner = try parseAddSub(tokens, at: pos + 1, fuel: fuel - 1)
    guard inner.nextPos < tokens.count && tokens[inner.nextPos] == .rparen else {
      throw .parseError
    }
    return ParsedNode(expr: inner.expr, nextPos: inner.nextPos + 1)

  case .ident(let name):
    if name == "IF" {
      guard pos + 1 < tokens.count && tokens[pos + 1] == .lparen else {
        throw .parseError
      }
      let lhs = try parseAddSub(tokens, at: pos + 2, fuel: fuel - 1)
      guard lhs.nextPos < tokens.count, let cmp = tokenToCmpOp(tokens[lhs.nextPos]) else {
        throw .parseError
      }
      let rhs = try parseAddSub(tokens, at: lhs.nextPos + 1, fuel: fuel - 1)
      guard rhs.nextPos < tokens.count && tokens[rhs.nextPos] == .comma else {
        throw .parseError
      }
      let thenNode = try parseAddSub(tokens, at: rhs.nextPos + 1, fuel: fuel - 1)
      guard thenNode.nextPos < tokens.count && tokens[thenNode.nextPos] == .comma else {
        throw .parseError
      }
      let elseNode = try parseAddSub(tokens, at: thenNode.nextPos + 1, fuel: fuel - 1)
      guard elseNode.nextPos < tokens.count && tokens[elseNode.nextPos] == .rparen else {
        throw .parseError
      }
      return ParsedNode(
        expr: .ifExpr(cmp, lhs.expr, rhs.expr, thenNode.expr, elseNode.expr),
        nextPos: elseNode.nextPos + 1
      )
    }

    if let aggOp = parseAggOpName(name) {
      // Expect: AGG(A1:B5)
      guard pos + 5 < tokens.count
        && tokens[pos + 1] == .lparen
        && tokens[pos + 3] == .colon
        && tokens[pos + 5] == .rparen else {
        throw .parseError
      }
      guard case .ident(let startName) = tokens[pos + 2],
            case .ident(let endName) = tokens[pos + 4] else {
        throw .invalidRef
      }
      guard startName.count <= 32 && endName.count <= 32,
            let startRef = CellRef.parse(startName),
            let endRef = CellRef.parse(endName) else {
        throw .invalidRef
      }
      let range = CellRange(start: startRef, end: endRef)
      guard range.cellCount <= CellRange.maxExpandedCells else {
        throw .invalidRef
      }
      return ParsedNode(expr: .aggregate(aggOp, range), nextPos: pos + 6)
    }

    guard name.count <= 32, let ref = CellRef.parse(name) else {
      throw .invalidRef
    }
    return ParsedNode(expr: .ref(ref), nextPos: pos + 1)

  default:
    throw .parseError
  }
}

//@ verify
//@ requires raw.count <= 256
public func parseFormula(_ raw: String) throws(SheetError) -> FormulaExpr {
  let body: String
  if raw.hasPrefix("=") {
    let second = raw.index(raw.startIndex, offsetBy: 1)
    body = String(raw[second..<raw.endIndex])
  } else {
    body = raw
  }
  let tokens = try tokenizeFormula(body)
  guard !tokens.isEmpty else {
    throw .parseError
  }
  let parsed = try parseAddSub(tokens, at: 0, fuel: 32)
  guard parsed.nextPos == tokens.count else {
    throw .parseError
  }
  return parsed.expr
}

//@ verify
//@ requires raw.count <= 256
public func parseUserInput(_ raw: String) -> CellContent {
  if raw.isEmpty {
    return .blank
  }
  if raw.hasPrefix("=") {
    do {
      let expr = try parseFormula(raw)
      return .formula(raw, expr)
    } catch {
      return .invalidFormula(raw, error)
    }
  }
  if let num = Int(raw, radix: 10), num != Int.min {
    return .number(num)
  }
  return .text(raw)
}
