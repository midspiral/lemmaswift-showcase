import Foundation

public enum SheetError: Error, Equatable, Hashable, Sendable {
  case divByZero
  case cycle
  case overflow
  case parseError
  case invalidRef
  case typeMismatch

  //@ verify
  //@ pure
  public var displayCode: String {
    switch self {
    case .divByZero:
      return "#DIV/0!"
    case .cycle:
      return "#CYCLE!"
    case .overflow:
      return "#OVERFLOW!"
    case .parseError:
      return "#PARSE!"
    case .invalidRef:
      return "#REF!"
    case .typeMismatch:
      return "#TYPE!"
    }
  }
}

public struct CellRef: Equatable, Hashable, Comparable, Sendable {
  public static let maxColumns: UInt8 = 26
  public static let maxRows: UInt16 = 999

  public let col: UInt8
  public let row: UInt16

  //@ contract Returns true if and only if col is in 0..<26 and row is in 1...999.
  //@ verify
  //@ pure
  //@ ensures \result == (col < 26 && row >= 1 && row <= 999)
  public var isValid: Bool {
    return col < CellRef.maxColumns && row >= 1 && row <= CellRef.maxRows
  }

  //@ contract Initializes a CellRef directly with the given col and row without bounds validation.
  //@ verify
  //@ pure
  //@ ensures \result.col == col && \result.row == row
  public init(uncheckedCol col: UInt8, row: UInt16) {
    self.col = col
    self.row = row
  }

  //@ contract Returns a valid CellRef with the given col and row when col < 26 and 1 <= row <= 999, or nil otherwise.
  //@ verify
  //@ ensures switch \result { case .some(let ref): ref.col == col && ref.row == row && ref.isValid; case .none: col >= 26 || row < 1 || row > 999 }
  public init?(col: UInt8, row: UInt16) {
    guard col < CellRef.maxColumns && row >= 1 && row <= CellRef.maxRows else {
      return nil
    }
    self.col = col
    self.row = row
  }

  //@ contract Orders CellRefs lexicographically by row first, then by column.
  //@ verify
  //@ pure
  //@ ensures \result == (lhs.row < rhs.row || (lhs.row == rhs.row && lhs.col < rhs.col))
  public static func < (lhs: CellRef, rhs: CellRef) -> Bool {
    if lhs.row != rhs.row {
      return lhs.row < rhs.row
    }
    return lhs.col < rhs.col
  }

  //@ verify
  //@ pure
  //@ requires col < 26
  public static func columnLetter(_ col: UInt8) -> Character {
    let letters: [Character] = [
      "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M",
      "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z",
    ]
    return letters[Int(col)]
  }

  //@ contract Maps an uppercase ASCII letter A-Z to its 0-based column index 0..<26 whose columnLetter matches ch, returning nil for any character other than A-Z.
  //@ verify
  //@ pure
  //@ ensures switch \result { case .some(let c): c < 26 && CellRef.columnLetter(c) == ch; case .none: ch != "A" && ch != "B" && ch != "C" && ch != "D" && ch != "E" && ch != "F" && ch != "G" && ch != "H" && ch != "I" && ch != "J" && ch != "K" && ch != "L" && ch != "M" && ch != "N" && ch != "O" && ch != "P" && ch != "Q" && ch != "R" && ch != "S" && ch != "T" && ch != "U" && ch != "V" && ch != "W" && ch != "X" && ch != "Y" && ch != "Z" }
  public static func columnIndex(_ ch: Character) -> UInt8? {
    if ch == "A" { return 0 }
    if ch == "B" { return 1 }
    if ch == "C" { return 2 }
    if ch == "D" { return 3 }
    if ch == "E" { return 4 }
    if ch == "F" { return 5 }
    if ch == "G" { return 6 }
    if ch == "H" { return 7 }
    if ch == "I" { return 8 }
    if ch == "J" { return 9 }
    if ch == "K" { return 10 }
    if ch == "L" { return 11 }
    if ch == "M" { return 12 }
    if ch == "N" { return 13 }
    if ch == "O" { return 14 }
    if ch == "P" { return 15 }
    if ch == "Q" { return 16 }
    if ch == "R" { return 17 }
    if ch == "S" { return 18 }
    if ch == "T" { return 19 }
    if ch == "U" { return 20 }
    if ch == "V" { return 21 }
    if ch == "W" { return 22 }
    if ch == "X" { return 23 }
    if ch == "Y" { return 24 }
    if ch == "Z" { return 25 }
    return nil
  }

  //@ verify
  //@ pure
  //@ requires digit < 10
  public static func digitChar(_ digit: UInt16) -> Character {
    let digits: [Character] = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]
    return digits[Int(digit)]
  }

  //@ contract Formats a valid CellRef as a string of length 2 to 4 (2 for rows 1...9, 3 for 10...99, 4 for 100...999) starting with CellRef.columnLetter(col).
  //@ verify
  //@ requires isValid
  //@ ensures 2 <= \result.count && \result.count <= 4
  //@ ensures \result.first == CellRef.columnLetter(col)
  //@ ensures row < 10 ==> \result.count == 2
  //@ ensures (10 <= row && row < 100) ==> \result.count == 3
  //@ ensures row >= 100 ==> \result.count == 4
  public func format() -> String {
    var out = ""
    out.append(CellRef.columnLetter(col))
    if row >= 100 {
      out.append(CellRef.digitChar(row / 100))
      out.append(CellRef.digitChar((row / 10) % 10))
      out.append(CellRef.digitChar(row % 10))
    } else if row >= 10 {
      out.append(CellRef.digitChar(row / 10))
      out.append(CellRef.digitChar(row % 10))
    } else {
      out.append(CellRef.digitChar(row))
    }
    return out
  }

  //@ contract Attempts to parse a raw string (length <= 32) as a CellRef; whenever it returns a non-nil CellRef, that CellRef is valid (and strings shorter than 2 or longer than 4 characters always return nil).
  //@ verify
  //@ requires raw.count <= 32
  //@ ensures switch \result { case .some(let ref): ref.isValid && 2 <= raw.count && raw.count <= 4; case .none: true }
  public static func parse(_ raw: String) -> CellRef? {
    let norm = raw.uppercased()
    guard norm.count >= 2 && norm.count <= 4 else {
      return nil
    }
    let firstIdx = norm.startIndex
    guard let colIdx = CellRef.columnIndex(norm[firstIdx]) else {
      return nil
    }
    let secondIdx = norm.index(firstIdx, offsetBy: 1)
    let rowStr = String(norm[secondIdx..<norm.endIndex])
    if rowStr.hasPrefix("+") || rowStr.hasPrefix("-") || rowStr.hasPrefix("0") {
      return nil
    }
    guard let rowNum = UInt16(rowStr, radix: 10) else {
      return nil
    }
    return CellRef(col: colIdx, row: rowNum)
  }
}

public struct CellRange: Equatable, Hashable, Sendable {
  public static let maxExpandedCells: Int = 256

  public let start: CellRef
  public let end: CellRef

  public init(start: CellRef, end: CellRef) {
    self.start = start
    self.end = end
  }

  //@ contract Returns true if and only if both start and end are valid cell references.
  //@ verify
  //@ pure
  //@ ensures \result == (start.isValid && end.isValid)
  public var isValid: Bool {
    return start.isValid && end.isValid
  }

  //@ contract Returns the smaller column index of start and end.
  //@ verify
  //@ pure
  //@ ensures \result == (start.col <= end.col ? start.col : end.col)
  public var minCol: UInt8 {
    return min(start.col, end.col)
  }

  //@ contract Returns the larger column index of start and end.
  //@ verify
  //@ pure
  //@ ensures \result == (start.col >= end.col ? start.col : end.col)
  public var maxCol: UInt8 {
    return max(start.col, end.col)
  }

  //@ contract Returns the smaller row number of start and end.
  //@ verify
  //@ pure
  //@ ensures \result == (start.row <= end.row ? start.row : end.row)
  public var minRow: UInt16 {
    return min(start.row, end.row)
  }

  //@ contract Returns the larger row number of start and end.
  //@ verify
  //@ pure
  //@ ensures \result == (start.row >= end.row ? start.row : end.row)
  public var maxRow: UInt16 {
    return max(start.row, end.row)
  }

  //@ contract For a valid range, returns the positive total number of cells in the inclusive rectangle spanned by start and end.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result >= 1
  //@ ensures \result == (Int(maxRow) - Int(minRow) + 1) * (Int(maxCol) - Int(minCol) + 1)
  public var cellCount: Int {
    let rows = Int(maxRow) - Int(minRow) + 1
    let cols = Int(maxCol) - Int(minCol) + 1
    if rows < 1 || rows > 999 || cols < 1 || cols > 26 {
      return 1
    }
    return rows * cols
  }

  //@ contract Returns true if and only if ref is valid and lies inclusively within [minCol...maxCol] and [minRow...maxRow].
  //@ verify
  //@ pure
  //@ ensures \result == (ref.isValid && minCol <= ref.col && ref.col <= maxCol && minRow <= ref.row && ref.row <= maxRow)
  public func contains(_ ref: CellRef) -> Bool {
    return ref.isValid
      && minCol <= ref.col && ref.col <= maxCol
      && minRow <= ref.row && ref.row <= maxRow
  }

  //@ verify
  //@ pure
  //@ requires isValid
  //@ requires c0 <= c && c <= c1 + 1 && r0 <= r && r <= r1 + 1
  //@ requires c0 == Int(minCol) && c1 == Int(maxCol) && r0 == Int(minRow) && r1 == Int(maxRow)
  //@ requires cellCount <= 256
  //@ decreases (r1 + 1 - r) * 28 + (c1 + 1 - c)
  public func expandFrom(r: Int, c: Int, r0: Int, r1: Int, c0: Int, c1: Int) -> [CellRef] {
    if r > r1 {
      return []
    }
    if c > c1 {
      return expandFrom(r: r + 1, c: c0, r0: r0, r1: r1, c0: c0, c1: c1)
    }
    let ref = CellRef(uncheckedCol: UInt8(c), row: UInt16(r))
    let rest = expandFrom(r: r, c: c + 1, r0: r0, r1: r1, c0: c0, c1: c1)
    return rest.count < 256 ? ([ref] + rest) : rest
  }

  //@ verify
  //@ pure
  //@ requires isValid
  //@ requires cellCount <= 256
  public func expandCells() -> [CellRef] {
    return expandFrom(
      r: Int(minRow),
      c: Int(minCol),
      r0: Int(minRow),
      r1: Int(maxRow),
      c0: Int(minCol),
      c1: Int(maxCol)
    )
  }
}

public enum BinaryOp: Equatable, Hashable, Sendable {
  case add
  case sub
  case mul
  case div
}

public enum CmpOp: Equatable, Hashable, Sendable {
  case eq
  case ne
  case lt
  case le
  case gt
  case ge
}

public enum AggOp: Equatable, Hashable, Sendable {
  case sum
  case avg
  case min
  case max
  case count
}

public indirect enum FormulaExpr: Equatable, Hashable, Sendable {
  case lit(Int)
  case ref(CellRef)
  case neg(FormulaExpr)
  case binary(BinaryOp, FormulaExpr, FormulaExpr)
  case aggregate(AggOp, CellRange)
  case ifExpr(CmpOp, FormulaExpr, FormulaExpr, FormulaExpr, FormulaExpr)
}

public enum CellValue: Equatable, Hashable, Sendable {
  case blank
  case number(Int)
  case text(String)
  case error(SheetError)
}

public enum CellContent: Equatable, Hashable, Sendable {
  case blank
  case number(Int)
  case text(String)
  case formula(String, FormulaExpr)
  case invalidFormula(String, SheetError)
}
