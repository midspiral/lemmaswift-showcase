import Foundation
import SheetCore

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
  if !condition() {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
  }
}

func makeRef(_ col: UInt8, _ row: UInt16) -> CellRef {
  guard let ref = CellRef(col: col, row: row) else {
    fatalError("Invalid test CellRef(\(col), \(row))")
  }
  return ref
}

func runAllTests() {
  // 1. CellRef format/parse bijection across all 26 columns & sample rows 1..999
  for col in UInt8(0)..<26 {
    for row in [UInt16(1), 2, 9, 10, 42, 99, 100, 512, 999] {
      let ref = makeRef(col, row)
      let formatted = ref.format()
      check(CellRef.parse(formatted) == ref, "format/parse bijection for \(formatted)")
      check(CellRef.parse(formatted.lowercased()) == ref, "lowercase parse for \(formatted)")
    }
  }
  check(CellRef.parse("A0") == nil, "row 0 invalid")
  check(CellRef.parse("A01") == nil, "leading zero invalid")
  check(CellRef.parse("A+1") == nil && CellRef.parse("A-1") == nil, "signed row invalid")
  check(CellRef.parse("A1000") == nil, "row 1000 invalid")
  check(CellRef(col: 26, row: 1) == nil, "col 26 invalid")
  check(makeRef(0, 1) < makeRef(1, 1) && makeRef(25, 1) < makeRef(0, 2), "CellRef strict total order")

  // 2. CellRange normalization & expansion
  let rFwd = CellRange(start: makeRef(0, 1), end: makeRef(2, 3))
  let rRev = CellRange(start: makeRef(2, 3), end: makeRef(0, 1))
  check(rFwd.cellCount == 9 && rRev.cellCount == 9, "CellRange cellCount")
  check(rFwd.expandCells() == rRev.expandCells(), "CellRange normalized expansion")
  check(Set(rFwd.expandCells()).count == 9, "CellRange distinct cells")
  check(rFwd.contains(makeRef(1, 2)) && !rFwd.contains(makeRef(3, 2)), "CellRange contains")

  // 3. CheckedArith exact 64-bit arithmetic & overflow/div0 safety
  check(CheckedArith.add(10, 20) == .number(30), "add")
  check(CheckedArith.add(Int.max, 1) == .error(.overflow), "add overflow")
  check(CheckedArith.sub(Int.min + 1, 1) == .error(.overflow), "sub to Int.min rejected")
  check(CheckedArith.mul(1_000_000_000, 1_000_000_000) == .number(1_000_000_000_000_000_000), "mul 1e18")
  check(CheckedArith.mul(-3_000_000_000, 3_000_000_000) == .number(-9_000_000_000_000_000_000), "mul -9e18")
  check(CheckedArith.mul(4_000_000_000, 4_000_000_000) == .error(.overflow), "mul overflow")
  check(CheckedArith.mul(Int.max, 2) == .error(.overflow), "mul Int.max * 2 overflow")
  check(CheckedArith.div(10, 0) == .error(.divByZero), "div by zero")
  check(CheckedArith.div(Int.min, -1) == .error(.overflow), "Int.min / -1 overflow")
  check(CheckedArith.neg(Int.min) == .error(.overflow), "neg Int.min overflow")

  // 4. Formula parser: precedence, unary minus, aggregates, IF, case-insensitivity
  do {
    let e1 = try parseFormula("=2 + 3 * 4")
    check(evalExpr(e1, [:]) == .number(14), "operator precedence 2 + 3 * 4 == 14")
    let e2 = try parseFormula("=(2 + 3) * -4")
    check(evalExpr(e2, [:]) == .number(-20), "parentheses and unary minus")
    let e3 = try parseFormula("=if(10 >= 5, 100 + 20, 0)")
    check(evalExpr(e3, [:]) == .number(120), "IF true branch")
    let e4 = try parseFormula("=IF(3 <> 3, 1, 99)")
    check(evalExpr(e4, [:]) == .number(99), "IF false branch with <>")
  } catch {
    check(false, "valid formulas threw: \(error)")
  }
  do {
    _ = try parseFormula("=SUM(A1:)")
    check(false, "malformed aggregate must throw")
  } catch let err {
    check(err == .parseError || err == .invalidRef, "malformed formula throws SheetError")
  }

  // 5. Full reactive spreadsheet evaluation: aggregates, dependencies, topological order, fixed point
  var sheet = SheetModel()
  let a1 = makeRef(0, 1) // "Rent"
  let b1 = makeRef(1, 1) // 2200
  let a2 = makeRef(0, 2) // "Food"
  let b2 = makeRef(1, 2) // 650
  let a3 = makeRef(0, 3) // "Utils"
  let b3 = makeRef(1, 3) // 150
  let b4 = makeRef(1, 4) // =SUM(B1:B3) => 3000
  let b5 = makeRef(1, 5) // =AVG(B1:B3) => 1000
  let b6 = makeRef(1, 6) // =MIN(B1:B3) => 150
  let b7 = makeRef(1, 7) // =MAX(B1:B3) => 2200
  let b8 = makeRef(1, 8) // =COUNT(A1:B3) => 3 (skips text labels!)
  let b9 = makeRef(1, 9) // =IF(B4 > 2500, B4 - 2500, 0) => 500

  sheet.setCell(a1, content: parseUserInput("Rent"))
  sheet.setCell(b1, content: parseUserInput("2200"))
  sheet.setCell(a2, content: parseUserInput("Food"))
  sheet.setCell(b2, content: parseUserInput("650"))
  sheet.setCell(a3, content: parseUserInput("Utils"))
  sheet.setCell(b3, content: parseUserInput("150"))
  sheet.setCell(b4, content: parseUserInput("=SUM(B1:B3)"))
  sheet.setCell(b5, content: parseUserInput("=AVG(B1:B3)"))
  sheet.setCell(b6, content: parseUserInput("=MIN(B1:B3)"))
  sheet.setCell(b7, content: parseUserInput("=MAX(B1:B3)"))
  sheet.setCell(b8, content: parseUserInput("=COUNT(A1:B3)"))
  sheet.setCell(b9, content: parseUserInput("=IF(B4 > 2500, B4 - 2500, 0)"))

  let keys = Array(sheet.cells.keys).sorted()
  let ev = sheet.evaluate(activeKeys: keys)
  check(ev.cycleCells.isEmpty, "acyclic budget has zero cycle cells")
  check(ev.values[b4] == .number(3000), "SUM == 3000")
  check(ev.values[b5] == .number(1000), "AVG == 1000")
  check(ev.values[b6] == .number(150), "MIN == 150")
  check(ev.values[b7] == .number(2200), "MAX == 2200")
  check(ev.values[b8] == .number(3), "COUNT skips text labels")
  check(ev.values[b9] == .number(500), "IF dependent on SUM == 500")
  check((ev.ranks[b4] ?? 999) < (ev.ranks[b9] ?? 0), "topological order: B4 before B9")

  // Verify fixed-point equation at runtime for every evaluated cell
  for ref in ev.order {
    let content = sheet.cells[ref] ?? .blank
    check(ev.values[ref] == evalContent(content, ev.values), "fixed point holds at \(ref.format())")
  }

  // 6. Cycle detection + downstream cycle propagation + non-cycle isolation
  let c1 = makeRef(2, 1) // =C2 + 1
  let c2 = makeRef(2, 2) // =C1 + 1
  let c3 = makeRef(2, 3) // =C2 * 2 (downstream of cycle)
  sheet.setCell(c1, content: parseUserInput("=C2 + 1"))
  sheet.setCell(c2, content: parseUserInput("=C1 + 1"))
  sheet.setCell(c3, content: parseUserInput("=C2 * 2"))
  let evCycle = sheet.evaluate(activeKeys: Array(sheet.cells.keys).sorted())
  check(evCycle.cycleCells == Set([c1, c2, c3]), "cycle + downstream cells isolated")
  check(evCycle.values[c1] == .error(.cycle), "C1 == #CYCLE!")
  check(evCycle.values[c2] == .error(.cycle), "C2 == #CYCLE!")
  check(evCycle.values[c3] == .error(.cycle), "C3 == #CYCLE!")
  check(evCycle.values[b9] == .number(500), "acyclic cells still evaluate cleanly alongside cycle")

  // 7. Lossless Undo / Redo round-trip
  let beforeEdit = sheet.cells
  sheet.setCell(b1, content: parseUserInput("9999"))
  let afterEdit = sheet.cells
  check(sheet.cells[b1] == .number(9999), "edit applied")
  check(sheet.undo(), "undo returns true")
  check(sheet.cells == beforeEdit, "undo restores exact prior sheet")
  check(sheet.redo(), "redo returns true")
  check(sheet.cells == afterEdit, "redo restores exact edited sheet")

  print("ALL SHEETCORE SWIFT 6 TESTS PASSED!")
}

runAllTests()
