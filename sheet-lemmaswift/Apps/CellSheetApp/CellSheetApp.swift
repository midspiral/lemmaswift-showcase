import AppKit
import Foundation
import SheetCore
import SwiftUI

@main
struct CellSheetApp: App {
  var body: some Scene {
    WindowGroup("CellSheet — Verified Reactive Spreadsheet") {
      SpreadsheetRootView()
        .frame(minWidth: 1120, minHeight: 720)
    }
    .commands {
      CommandGroup(replacing: .undoRedo) {}
    }
  }
}

private enum WorkbookPreset: String, CaseIterable, Identifiable {
  case budget = "Monthly Budget"
  case runway = "Startup Runway"
  case gradebook = "Gradebook"
  case errors = "Cycle & Error Lab"
  case blank = "Blank Sheet"

  var id: String { rawValue }
}

private func ref(_ col: UInt8, _ row: UInt16) -> CellRef {
  CellRef(uncheckedCol: col, row: row)
}

private func prettyExpr(_ expr: FormulaExpr) -> String {
  switch expr {
  case .lit(let n):
    return "\(n)"
  case .ref(let r):
    return r.format()
  case .neg(let inner):
    return "(-\(prettyExpr(inner)))"
  case .binary(let op, let l, let r):
    let sym: String
    switch op {
    case .add: sym = "+"
    case .sub: sym = "-"
    case .mul: sym = "*"
    case .div: sym = "/"
    }
    return "(\(prettyExpr(l)) \(sym) \(prettyExpr(r)))"
  case .aggregate(let op, let range):
    let name: String
    switch op {
    case .sum: name = "SUM"
    case .avg: name = "AVG"
    case .min: name = "MIN"
    case .max: name = "MAX"
    case .count: name = "COUNT"
    }
    return "\(name)(\(range.start.format()):\(range.end.format()))"
  case .ifExpr(let cmp, let cl, let cr, let t, let e):
    let sym: String
    switch cmp {
    case .eq: sym = "="
    case .ne: sym = "!="
    case .lt: sym = "<"
    case .le: sym = "<="
    case .gt: sym = ">"
    case .ge: sym = ">="
    }
    return "IF(\(prettyExpr(cl)) \(sym) \(prettyExpr(cr)), \(prettyExpr(t)), \(prettyExpr(e)))"
  }
}

private func rawString(for content: CellContent?) -> String {
  guard let content else { return "" }
  switch content {
  case .blank: return ""
  case .number(let n): return "\(n)"
  case .text(let s): return s
  case .formula(let raw, _): return raw
  case .invalidFormula(let raw, _): return raw
  }
}

private func formatNumber(_ value: Int) -> String {
  let formatter = NumberFormatter()
  formatter.numberStyle = .decimal
  formatter.groupingSeparator = ","
  return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
}

private func displayString(for value: CellValue?) -> String {
  guard let value else { return "" }
  switch value {
  case .blank: return ""
  case .number(let n): return formatNumber(n)
  case .text(let s): return s
  case .error(let e): return e.displayCode
  }
}

private func buildPreset(_ preset: WorkbookPreset) -> SheetModel {
  var m = SheetModel()
  func put(_ addr: String, _ raw: String) {
    if let r = CellRef.parse(addr) {
      m.cells[r] = parseUserInput(raw)
    }
  }

  switch preset {
  case .budget:
    put("A1", "Category")
    put("B1", "Planned")
    put("C1", "Actual")
    put("D1", "Variance")
    put("E1", "Over Budget?")

    put("A2", "Housing")
    put("B2", "2400")
    put("C2", "2400")
    put("D2", "=B2 - C2")
    put("E2", "=IF(C2 > B2, 1, 0)")

    put("A3", "Groceries")
    put("B3", "700")
    put("C3", "820")
    put("D3", "=B3 - C3")
    put("E3", "=IF(C3 > B3, 1, 0)")

    put("A4", "Transit")
    put("B4", "250")
    put("C4", "190")
    put("D4", "=B4 - C4")
    put("E4", "=IF(C4 > B4, 1, 0)")

    put("A5", "Cloud / AI")
    put("B5", "300")
    put("C5", "410")
    put("D5", "=B5 - C5")
    put("E5", "=IF(C5 > B5, 1, 0)")

    put("A6", "Dining")
    put("B6", "400")
    put("C6", "360")
    put("D6", "=B6 - C6")
    put("E6", "=IF(C6 > B6, 1, 0)")

    put("A8", "Total")
    put("B8", "=SUM(B2:B6)")
    put("C8", "=SUM(C2:C6)")
    put("D8", "=B8 - C8")
    put("E8", "=SUM(E2:E6)")

    put("A9", "Average")
    put("B9", "=AVG(B2:B6)")
    put("C9", "=AVG(C2:C6)")

    put("A10", "Max Item")
    put("B10", "=MAX(B2:B6)")
    put("C10", "=MAX(C2:C6)")

    put("A12", "Monthly Income")
    put("B12", "6500")
    put("A13", "Net Savings")
    put("B13", "=B12 - C8")
    put("A14", "Savings %")
    put("B14", "=B13 * 100 / B12")

  case .runway:
    put("A1", "Month")
    put("B1", "MRR ($)")
    put("C1", "Burn ($)")
    put("D1", "Net ($)")
    put("E1", "Cash ($)")

    put("A2", "Starting Cash")
    put("E2", "500000")

    put("A3", "M1")
    put("B3", "28000")
    put("C3", "75000")
    put("D3", "=B3 - C3")
    put("E3", "=E2 + D3")

    put("A4", "M2")
    put("B4", "=B3 * 115 / 100")
    put("C4", "78000")
    put("D4", "=B4 - C4")
    put("E4", "=E3 + D4")

    put("A5", "M3")
    put("B5", "=B4 * 115 / 100")
    put("C5", "80000")
    put("D5", "=B5 - C5")
    put("E5", "=E4 + D5")

    put("A6", "M4")
    put("B6", "=B5 * 115 / 100")
    put("C6", "82000")
    put("D6", "=B6 - C6")
    put("E6", "=E5 + D6")

    put("A7", "M5")
    put("B7", "=B6 * 115 / 100")
    put("C7", "84000")
    put("D7", "=B7 - C7")
    put("E7", "=E6 + D7")

    put("A8", "M6")
    put("B8", "=B7 * 115 / 100")
    put("C8", "86000")
    put("D8", "=B8 - C8")
    put("E8", "=E7 + D8")

    put("A10", "6-Mo Total")
    put("B10", "=SUM(B3:B8)")
    put("C10", "=SUM(C3:C8)")
    put("D10", "=SUM(D3:D8)")
    put("A11", "Min Cash")
    put("E11", "=MIN(E3:E8)")
    put("A12", "Avg Burn")
    put("C12", "=AVG(C3:C8)")
    put("A13", "Runway (mo)")
    put("E13", "=IF(D8 < 0, E8 / (-D8), 99)")

  case .gradebook:
    put("A1", "Student")
    put("B1", "Midterm")
    put("C1", "Project")
    put("D1", "Final")
    put("E1", "Weighted")
    put("F1", "Pass (1/0)")

    put("A2", "Ada")
    put("B2", "94")
    put("C2", "98")
    put("D2", "96")
    put("E2", "=(B2 * 30 + C2 * 30 + D2 * 40) / 100")
    put("F2", "=IF(E2 >= 70, 1, 0)")

    put("A3", "Alan")
    put("B3", "88")
    put("C3", "92")
    put("D3", "95")
    put("E3", "=(B3 * 30 + C3 * 30 + D3 * 40) / 100")
    put("F3", "=IF(E3 >= 70, 1, 0)")

    put("A4", "Grace")
    put("B4", "91")
    put("C4", "96")
    put("D4", "90")
    put("E4", "=(B4 * 30 + C4 * 30 + D4 * 40) / 100")
    put("F4", "=IF(E4 >= 70, 1, 0)")

    put("A5", "Linus")
    put("B5", "62")
    put("C5", "74")
    put("D5", "65")
    put("E5", "=(B5 * 30 + C5 * 30 + D5 * 40) / 100")
    put("F5", "=IF(E5 >= 70, 1, 0)")

    put("A7", "Class Avg")
    put("B7", "=AVG(B2:B5)")
    put("C7", "=AVG(C2:C5)")
    put("D7", "=AVG(D2:D5)")
    put("E7", "=AVG(E2:E5)")
    put("A8", "Class High")
    put("E8", "=MAX(E2:E5)")
    put("A9", "Passed")
    put("F9", "=SUM(F2:F5)")
    put("A10", "Count")
    put("E10", "=COUNT(E2:E5)")

  case .errors:
    put("A1", "Scenario")
    put("B1", "Formula / Input")
    put("C1", "Result")

    put("A2", "Clean DAG")
    put("B2", "100")
    put("C2", "=B2 * 3 + 42")

    put("A4", "2-Node Cycle")
    put("B4", "=C4 + 1")
    put("C4", "=B4 + 1")

    put("A5", "Downstream")
    put("B5", "=C4 * 10")
    put("C5", "=B5 + 1")

    put("A7", "Divide by 0")
    put("B7", "0")
    put("C7", "=100 / B7")

    put("A8", "Int64 Overflow")
    put("B8", "4000000000")
    put("C8", "=B8 * B8")

    put("A9", "Type Mismatch")
    put("B9", "hello")
    put("C9", "=B9 + 5")

    put("A10", "Syntax Error")
    put("B10", "=SUM(A1:")
    put("C10", "=B10")

  case .blank:
    break
  }
  return m
}

private struct SpreadsheetRootView: View {
  private let numCols: Int = 10 // A..J
  private let numRows: Int = 20 // 1..20

  @State private var preset: WorkbookPreset = .budget
  @State private var sheet: SheetModel = buildPreset(.budget)
  @State private var selectedCell: CellRef = ref(1, 8) // B8
  @State private var formulaBarText: String = "=SUM(B2:B6)"
  @State private var showInspector: Bool = true
  @State private var inspectorTab: Int = 0
  @State private var showImportModal: Bool = false
  @State private var importText: String = "Item\tQty\tPrice\tTotal\nApples\t6\t3\t=B2*C2\nCoffee\t2\t14\t=B3*C3\nSum\t\t\t=SUM(D2:D3)"
  @State private var statusMessage: String = "Select any cell · edit in the formula bar · precedents (blue) & dependents (orange) update live."

  private var activeKeys: [CellRef] {
    Array(sheet.cells.keys).sorted()
  }

  private var evaluation: SheetEvaluation {
    sheet.evaluate(activeKeys: activeKeys)
  }

  private var selectedPrecedents: Set<CellRef> {
    guard let content = sheet.cells[selectedCell] else { return [] }
    if case .formula(_, let expr) = content {
      return exprDependencies(expr)
    }
    return []
  }

  private func dependents(of target: CellRef, eval: SheetEvaluation) -> Set<CellRef> {
    var out: Set<CellRef> = []
    for (k, deps) in eval.deps {
      if deps.contains(target) {
        out.insert(k)
      }
    }
    return out
  }

  private func selectCell(_ cell: CellRef) {
    selectedCell = cell
    formulaBarText = rawString(for: sheet.cells[cell])
  }

  private func commitFormulaBar() {
    let trimmed = formulaBarText.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.count > 256 {
      statusMessage = "Formula exceeds verified 256-character limit."
      return
    }
    if sheet.cells.count >= SheetModel.maxCells && sheet.cells[selectedCell] == nil && !trimmed.isEmpty {
      statusMessage = "Sheet reached verified 256-cell limit."
      return
    }
    let parsed = parseUserInput(trimmed)
    if sheet.undoStack.count >= SheetModel.maxHistory {
      sheet.undoStack = Array(sheet.undoStack.dropFirst())
    }
    sheet.setCell(selectedCell, content: parsed)
    formulaBarText = rawString(for: sheet.cells[selectedCell])
    statusMessage = "Updated \(selectedCell.format()) — evaluated \(evaluation.order.count) acyclic cell(s), \(evaluation.cycleCells.count) cycle cell(s)."
  }

  private func performUndo() {
    if sheet.redoStack.count >= SheetModel.maxHistory {
      sheet.redoStack = Array(sheet.redoStack.dropFirst())
    }
    if sheet.undo() {
      formulaBarText = rawString(for: sheet.cells[selectedCell])
      statusMessage = "Undid edit (lossless snapshot restored)."
    }
  }

  private func performRedo() {
    if sheet.undoStack.count >= SheetModel.maxHistory {
      sheet.undoStack = Array(sheet.undoStack.dropFirst())
    }
    if sheet.redo() {
      formulaBarText = rawString(for: sheet.cells[selectedCell])
      statusMessage = "Redid edit."
    }
  }

  private func copyTSV(eval: SheetEvaluation) {
    var maxR = 1
    var maxC = 0
    for k in sheet.cells.keys {
      maxR = max(maxR, Int(k.row))
      maxC = max(maxC, Int(k.col))
    }
    var lines: [String] = []
    for r in 1...maxR {
      var cols: [String] = []
      for c in 0...maxC {
        let cell = ref(UInt8(c), UInt16(r))
        if let val = eval.values[cell] {
          switch val {
          case .blank: cols.append("")
          case .number(let n): cols.append("\(n)")
          case .text(let s): cols.append(s)
          case .error(let e): cols.append(e.displayCode)
          }
        } else {
          cols.append("")
        }
      }
      lines.append(cols.joined(separator: "\t"))
    }
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(lines.joined(separator: "\n"), forType: .string)
    statusMessage = "Copied \(maxR)×\(maxC + 1) evaluated grid as TSV to clipboard."
  }

  private func importDelimited(_ text: String) {
    var next = SheetModel()
    let rows = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    var count = 0
    for (rIdx, line) in rows.prefix(numRows).enumerated() {
      let sep: Character = line.contains("\t") ? "\t" : ","
      let parts = line.split(separator: sep, omittingEmptySubsequences: false)
      for (cIdx, part) in parts.prefix(numCols).enumerated() {
        let raw = String(part).trimmingCharacters(in: .whitespaces)
        if !raw.isEmpty && raw.count <= 256 && count < SheetModel.maxCells {
          let cell = ref(UInt8(cIdx), UInt16(rIdx + 1))
          next.cells[cell] = parseUserInput(raw)
          count += 1
        }
      }
    }
    sheet = next
    selectCell(ref(0, 1))
    statusMessage = "Imported \(count) cell(s) from CSV/TSV."
  }

  var body: some View {
    let eval = evaluation
    let precedents = selectedPrecedents
    let depsOfSelected = dependents(of: selectedCell, eval: eval)

    VStack(spacing: 0) {
      // Top Toolbar
      HStack(spacing: 12) {
        HStack(spacing: 6) {
          Image(systemName: "tablecells.badge.ellipsis")
            .font(.title3)
            .foregroundStyle(Color.accentColor)
          Text("CellSheet")
            .font(.headline.bold())
        }

        Picker("Workbook", selection: $preset) {
          ForEach(WorkbookPreset.allCases) { p in
            Text(p.rawValue).tag(p)
          }
        }
        .pickerStyle(.menu)
        .frame(width: 170)
        .onChange(of: preset) { _, next in
          sheet = buildPreset(next)
          selectCell(next == .budget ? ref(1, 8) : (next == .errors ? ref(1, 4) : ref(0, 1)))
          statusMessage = "Loaded preset '\(next.rawValue)'."
        }

        Divider().frame(height: 18)

        Button {
          performUndo()
        } label: {
          Label("Undo (\(sheet.undoStack.count))", systemImage: "arrow.uturn.backward")
        }
        .disabled(sheet.undoStack.isEmpty)
        .keyboardShortcut("z", modifiers: .command)

        Button {
          performRedo()
        } label: {
          Label("Redo (\(sheet.redoStack.count))", systemImage: "arrow.uturn.forward")
        }
        .disabled(sheet.redoStack.isEmpty)
        .keyboardShortcut("z", modifiers: [.command, .shift])

        Divider().frame(height: 18)

        Button {
          showImportModal = true
        } label: {
          Label("Import CSV/TSV", systemImage: "square.and.arrow.down")
        }

        Button {
          copyTSV(eval: eval)
        } label: {
          Label("Copy TSV", systemImage: "doc.on.doc")
        }

        Spacer()

        HStack(spacing: 6) {
          Image(systemName: eval.cycleCells.isEmpty ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
            .foregroundStyle(eval.cycleCells.isEmpty ? .green : .red)
          Text(
            eval.cycleCells.isEmpty
              ? "196 obligations · 0 axioms · DAG fixed point"
              : "\(eval.cycleCells.count) #CYCLE! cell(s) isolated"
          )
          .font(.system(.caption, design: .monospaced).weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background((eval.cycleCells.isEmpty ? Color.green : Color.red).opacity(0.12))
        .clipShape(Capsule())

        Button {
          showInspector.toggle()
        } label: {
          Image(systemName: "sidebar.right")
        }
        .help("Toggle Inspector")
      }
      .padding(.horizontal, 14)
      .padding(.vertical, 9)
      .background(Color(nsColor: .windowBackgroundColor))

      Divider()

      // Formula Bar
      HStack(spacing: 10) {
        Text(selectedCell.format())
          .font(.system(.body, design: .monospaced).bold())
          .frame(width: 54, height: 26)
          .background(Color.accentColor.opacity(0.14))
          .foregroundStyle(Color.accentColor)
          .clipShape(RoundedRectangle(cornerRadius: 6))

        Text("fx")
          .font(.system(.callout, design: .serif).italic().bold())
          .foregroundStyle(.secondary)

        TextField("Enter number, text, or formula (e.g. =SUM(B2:B6), =IF(B2>100, 1, 0))", text: $formulaBarText)
          .textFieldStyle(.roundedBorder)
          .font(.system(.body, design: .monospaced))
          .onSubmit {
            commitFormulaBar()
          }

        Button("Apply") {
          commitFormulaBar()
        }
        .buttonStyle(.borderedProminent)

        Button("Clear") {
          formulaBarText = ""
          commitFormulaBar()
        }

        Menu("Insert fn") {
          Button("=SUM(B2:B6)") { formulaBarText = "=SUM(B2:B6)" }
          Button("=AVG(B2:B6)") { formulaBarText = "=AVG(B2:B6)" }
          Button("=MIN(B2:B6)") { formulaBarText = "=MIN(B2:B6)" }
          Button("=MAX(B2:B6)") { formulaBarText = "=MAX(B2:B6)" }
          Button("=COUNT(B2:B6)") { formulaBarText = "=COUNT(B2:B6)" }
          Button("=IF(B2 > 100, B2, 0)") { formulaBarText = "=IF(B2 > 100, B2, 0)" }
        }
        .frame(width: 96)

        Text("= \(displayString(for: eval.values[selectedCell]))")
          .font(.system(.caption, design: .monospaced).bold())
          .foregroundStyle(isErrorValue(eval.values[selectedCell]) ? .red : .secondary)
          .lineLimit(1)
          .frame(minWidth: 72, alignment: .trailing)
      }
      .padding(.horizontal, 14)
      .padding(.vertical, 8)
      .background(Color(nsColor: .controlBackgroundColor))

      Divider()

      // Main Workspace: Grid + Inspector
      HStack(spacing: 0) {
        // Spreadsheet Grid
        ScrollView([.horizontal, .vertical]) {
          VStack(spacing: 0) {
            // Column Headers
            HStack(spacing: 0) {
              Text("")
                .frame(width: 40, height: 26)
                .background(Color(nsColor: .controlBackgroundColor))
                .overlay(Rectangle().stroke(Color.gray.opacity(0.25), lineWidth: 0.5))

              ForEach(0..<numCols, id: \.self) { c in
                let isSelectedCol = Int(selectedCell.col) == c
                Text(String(CellRef.columnLetter(UInt8(c))))
                  .font(.system(.caption, design: .monospaced).bold())
                  .frame(width: 108, height: 26)
                  .background(isSelectedCol ? Color.accentColor.opacity(0.18) : Color(nsColor: .controlBackgroundColor))
                  .foregroundStyle(isSelectedCol ? Color.accentColor : .primary)
                  .overlay(Rectangle().stroke(Color.gray.opacity(0.25), lineWidth: 0.5))
              }
            }

            // Rows
            ForEach(1...numRows, id: \.self) { r in
              HStack(spacing: 0) {
                let isSelectedRow = Int(selectedCell.row) == r
                Text("\(r)")
                  .font(.system(.caption, design: .monospaced))
                  .frame(width: 40, height: 30)
                  .background(isSelectedRow ? Color.accentColor.opacity(0.18) : Color(nsColor: .controlBackgroundColor))
                  .foregroundStyle(isSelectedRow ? Color.accentColor : .secondary)
                  .overlay(Rectangle().stroke(Color.gray.opacity(0.25), lineWidth: 0.5))

                ForEach(0..<numCols, id: \.self) { c in
                  let cell = ref(UInt8(c), UInt16(r))
                  let val = eval.values[cell]
                  let content = sheet.cells[cell]
                  let isSelected = cell == selectedCell
                  let isPrecedent = precedents.contains(cell)
                  let isDependent = depsOfSelected.contains(cell)
                  let isCycle = eval.cycleCells.contains(cell)
                  let isHeaderRow = r == 1 && isTextValue(val)
                  let isFormulaCell: Bool = {
                    if case .formula = content { return true }
                    return false
                  }()

                  Button {
                    selectCell(cell)
                  } label: {
                    ZStack(alignment: .topTrailing) {
                      HStack(spacing: 4) {
                        if isNumberValue(val) {
                          Spacer(minLength: 0)
                        }
                        Text(displayString(for: val))
                          .font(
                            isHeaderRow
                              ? .system(.caption, design: .default).bold()
                              : .system(.caption, design: isNumberValue(val) || isErrorValue(val) ? .monospaced : .default)
                                  .weight(isErrorValue(val) ? .bold : .regular)
                          )
                          .foregroundStyle(cellTextColor(val: val, isHeader: isHeaderRow))
                          .lineLimit(1)
                          .truncationMode(.tail)
                        if !isNumberValue(val) {
                          Spacer(minLength: 0)
                        }
                      }
                      .padding(.horizontal, 7)
                      .frame(width: 108, height: 30)
                      .background(
                        cellBackground(
                          isSelected: isSelected,
                          isCycle: isCycle,
                          isPrecedent: isPrecedent,
                          isDependent: isDependent,
                          isHeader: isHeaderRow
                        )
                      )

                      if isFormulaCell && !isCycle {
                        Circle()
                          .fill(Color.accentColor.opacity(0.65))
                          .frame(width: 5, height: 5)
                          .padding(3)
                      }
                    }
                    .overlay(
                      Rectangle().stroke(
                        isSelected
                          ? Color.accentColor
                          : (isPrecedent ? Color.blue.opacity(0.7) : (isDependent ? Color.orange.opacity(0.7) : Color.gray.opacity(0.22))),
                        lineWidth: isSelected ? 2 : (isPrecedent || isDependent ? 1.25 : 0.5)
                      )
                    )
                  }
                  .buttonStyle(.plain)
                }
              }
            }
          }
          .padding(12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)

        if showInspector {
          Divider()
          InspectorSidebarView(
            selectedCell: selectedCell,
            sheet: sheet,
            evaluation: eval,
            precedents: Array(precedents).sorted(),
            dependents: Array(depsOfSelected).sorted(),
            inspectorTab: $inspectorTab,
            onJump: { target in selectCell(target) }
          )
          .frame(width: 310)
        }
      }

      Divider()

      // Footer Status Bar
      HStack(spacing: 16) {
        Text(statusMessage)
          .font(.caption)
          .foregroundStyle(.secondary)
          .lineLimit(1)
        Spacer()
        HStack(spacing: 10) {
          LegendDot(color: .blue, label: "Precedent")
          LegendDot(color: .orange, label: "Dependent")
          LegendDot(color: .red, label: "Cycle")
        }
        .font(.caption2)
      }
      .padding(.horizontal, 14)
      .padding(.vertical, 6)
      .background(Color(nsColor: .controlBackgroundColor))
    }
    .sheet(isPresented: $showImportModal) {
      VStack(alignment: .leading, spacing: 12) {
        Text("Import CSV or TSV")
          .font(.title3.bold())
        Text("Paste tab-separated (Excel/Numbers) or comma-separated rows. Formulas starting with '=' are parsed by the verified parser.")
          .font(.caption)
          .foregroundStyle(.secondary)
        TextEditor(text: $importText)
          .font(.system(.caption, design: .monospaced))
          .frame(minHeight: 180)
          .border(Color.gray.opacity(0.3))
        HStack {
          Spacer()
          Button("Cancel") { showImportModal = false }
          Button("Import Grid") {
            importDelimited(importText)
            showImportModal = false
          }
          .buttonStyle(.borderedProminent)
        }
      }
      .padding(20)
      .frame(width: 520, height: 320)
    }
  }

  private func isNumberValue(_ val: CellValue?) -> Bool {
    if case .number = val { return true }
    return false
  }

  private func isTextValue(_ val: CellValue?) -> Bool {
    if case .text = val { return true }
    return false
  }

  private func isErrorValue(_ val: CellValue?) -> Bool {
    if case .error = val { return true }
    return false
  }

  private func cellTextColor(val: CellValue?, isHeader: Bool) -> Color {
    if case .error = val { return .red }
    if isHeader { return .primary }
    return .primary
  }

  private func cellBackground(
    isSelected: Bool,
    isCycle: Bool,
    isPrecedent: Bool,
    isDependent: Bool,
    isHeader: Bool
  ) -> Color {
    if isCycle { return Color.red.opacity(0.16) }
    if isSelected { return Color.accentColor.opacity(0.11) }
    if isPrecedent { return Color.blue.opacity(0.12) }
    if isDependent { return Color.orange.opacity(0.12) }
    if isHeader { return Color.gray.opacity(0.08) }
    return Color(nsColor: .textBackgroundColor)
  }
}

private struct LegendDot: View {
  let color: Color
  let label: String

  var body: some View {
    HStack(spacing: 4) {
      Circle().fill(color.opacity(0.75)).frame(width: 7, height: 7)
      Text(label).foregroundStyle(.secondary)
    }
  }
}

private struct InspectorSidebarView: View {
  let selectedCell: CellRef
  let sheet: SheetModel
  let evaluation: SheetEvaluation
  let precedents: [CellRef]
  let dependents: [CellRef]
  @Binding var inspectorTab: Int
  let onJump: (CellRef) -> Void

  private let theorems: [(String, String)] = [
    ("TopologicalEvalIsExactFixedPoint", "Single-pass DAG evaluation satisfies values[c] == evalContent(cells[c], values) for every acyclic cell."),
    ("FixedPointUniqueness", "Any two fixed-point environments agreeing on blank cells must match identically on every acyclic cell."),
    ("AcyclicGraphHasZeroCycleCells", "Cycle detection completeness: any sheet admitting a valid ranking produces 0 #CYCLE! errors."),
    ("CheckedMulExactAndOverflowComplete", "Exact 64-bit multiplication & overflow detection across all Int64 pairs without trapping."),
    ("RangeExpansionExactProperties", "A1:C5 range expansion proves exact cardinality, membership bijection, and zero duplicates."),
    ("ColumnLetterIndexBijection / RowDigits", "CellRef A1..Z999 formatting & radix-10 parsing round-trip cleanly."),
    ("UndoRedoLosslessRoundTrip", "setCell -> undo restores exact prior cells; undo -> redo restores exact edit."),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Picker("", selection: $inspectorTab) {
        Text("Cell & DAG").tag(0)
        Text("Verified Proofs").tag(1)
      }
      .pickerStyle(.segmented)
      .padding(12)

      Divider()

      if inspectorTab == 0 {
        ScrollView {
          VStack(alignment: .leading, spacing: 14) {
            HStack {
              Text("Cell \(selectedCell.format())")
                .font(.title3.bold())
              Spacer()
              if let rank = evaluation.ranks[selectedCell] {
                Text("Eval #\(rank + 1) / \(evaluation.order.count)")
                  .font(.system(.caption2, design: .monospaced).bold())
                  .padding(.horizontal, 8)
                  .padding(.vertical, 3)
                  .background(Color.green.opacity(0.14))
                  .foregroundStyle(.green)
                  .clipShape(Capsule())
              } else if evaluation.cycleCells.contains(selectedCell) {
                Text("#CYCLE!")
                  .font(.system(.caption2, design: .monospaced).bold())
                  .padding(.horizontal, 8)
                  .padding(.vertical, 3)
                  .background(Color.red.opacity(0.15))
                  .foregroundStyle(.red)
                  .clipShape(Capsule())
              }
            }

            VStack(alignment: .leading, spacing: 4) {
              Text("Evaluated Value").font(.caption).foregroundStyle(.secondary)
              Text(displayString(for: evaluation.values[selectedCell]).isEmpty ? "(blank)" : displayString(for: evaluation.values[selectedCell]))
                .font(.system(.title3, design: .monospaced).bold())
            }

            if let content = sheet.cells[selectedCell] {
              if case .formula(_, let expr) = content {
                VStack(alignment: .leading, spacing: 4) {
                  Text("Parsed Formula AST").font(.caption).foregroundStyle(.secondary)
                  Text(prettyExpr(expr))
                    .font(.system(.caption, design: .monospaced))
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(nsColor: .textBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
              } else if case .invalidFormula(_, let err) = content {
                Label("Parse Error: \(err.displayCode)", systemImage: "xmark.octagon.fill")
                  .font(.caption.bold())
                  .foregroundStyle(.red)
              }
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
              Text("Precedents (\(precedents.count)) — reads from")
                .font(.caption.bold())
                .foregroundStyle(.blue)
              if precedents.isEmpty {
                Text("None").font(.caption).foregroundStyle(.secondary)
              } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 6)], spacing: 6) {
                  ForEach(precedents, id: \.self) { p in
                    Button(p.format()) { onJump(p) }
                      .buttonStyle(.bordered)
                      .tint(.blue)
                      .controlSize(.small)
                  }
                }
              }
            }

            VStack(alignment: .leading, spacing: 6) {
              Text("Dependents (\(dependents.count)) — used by")
                .font(.caption.bold())
                .foregroundStyle(.orange)
              if dependents.isEmpty {
                Text("None").font(.caption).foregroundStyle(.secondary)
              } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 6)], spacing: 6) {
                  ForEach(dependents, id: \.self) { d in
                    Button(d.format()) { onJump(d) }
                      .buttonStyle(.bordered)
                      .tint(.orange)
                      .controlSize(.small)
                  }
                }
              }
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
              Text("Topological Evaluation Order")
                .font(.caption.bold())
              Text(evaluation.order.map { $0.format() }.joined(separator: " → "))
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            }
          }
          .padding(14)
        }
      } else {
        ScrollView {
          VStack(alignment: .leading, spacing: 10) {
            Text("196 Obligations · 0 Audit Findings")
              .font(.subheadline.bold())
              .foregroundStyle(.green)
            Text("swiftChecked · asciiNoCR · zero axioms")
              .font(.caption2)
              .foregroundStyle(.secondary)

            ForEach(theorems, id: \.0) { name, desc in
              VStack(alignment: .leading, spacing: 3) {
                Text(name)
                  .font(.system(.caption, design: .monospaced).bold())
                Text(desc)
                  .font(.caption2)
                  .foregroundStyle(.secondary)
              }
              .padding(8)
              .frame(maxWidth: .infinity, alignment: .leading)
              .background(Color(nsColor: .textBackgroundColor))
              .clipShape(RoundedRectangle(cornerRadius: 6))
            }
          }
          .padding(14)
        }
      }
    }
    .background(Color(nsColor: .controlBackgroundColor))
  }
}
