import Foundation
import RopeCore
import SwiftUI

@MainActor
@Observable
final class RopeEditorStore {
  var editor: UndoEditor<String> = .empty
  var insertIndex: Int = 0
  var insertText: String = "AVL "
  var deleteStart: Int = 0
  var deleteCount: Int = 4
  var probeIndex: Int = 0
  var lastAction: String = "Initialized balanced AVL Rope"

  init() {
    loadShowcaseDocument()
  }

  var flatText: String {
    editor.current.flatten().joined()
  }

  var length: Int {
    editor.current.length
  }

  var probedCharacter: String? {
    editor.current.element(at: probeIndex)
  }

  func insertChunk(_ text: String, at index: Int) {
    let graphemes = Array(text).map { String($0) }
    guard !graphemes.isEmpty else { return }
    let clamped = max(0, min(index, editor.current.length))
    editor = editor.insert(graphemes, at: clamped)
    insertIndex = editor.cursor
    probeIndex = min(probeIndex, max(0, editor.current.length - 1))
    lastAction = "Inserted \"\(text)\" at index \(clamped) → height=\(editor.current.height), balanced=\(editor.current.isBalanced)"
  }

  func deleteRange(start: Int, count: Int) {
    guard editor.current.length > 0, count > 0 else { return }
    let clampedStart = max(0, min(start, editor.current.length - 1))
    let clampedCount = max(1, min(count, editor.current.length - clampedStart))
    editor = editor.delete(from: clampedStart, count: clampedCount)
    insertIndex = editor.cursor
    deleteStart = min(deleteStart, max(0, editor.current.length - 1))
    probeIndex = min(probeIndex, max(0, editor.current.length - 1))
    lastAction = "Deleted \(clampedCount) graphemes at \(clampedStart) → height=\(editor.current.height), balanced=\(editor.current.isBalanced)"
  }

  func performUndo() {
    guard editor.canUndo else { return }
    editor = editor.undo()
    insertIndex = editor.cursor
    probeIndex = min(probeIndex, max(0, editor.current.length - 1))
    lastAction = "Undo → restored len=\(editor.current.length), height=\(editor.current.height)"
  }

  func performRedo() {
    guard editor.canRedo else { return }
    editor = editor.redo()
    insertIndex = editor.cursor
    probeIndex = min(probeIndex, max(0, editor.current.length - 1))
    lastAction = "Redo → restored len=\(editor.current.length), height=\(editor.current.height)"
  }

  func loadShowcaseDocument() {
    var ed = UndoEditor<String>.empty
    ed = ed.insert(Array("LemmaSwift ").map { String($0) }, at: 0)
    ed = ed.insert(Array("Rope 🌳").map { String($0) }, at: ed.current.length)
    ed = ed.insert(Array("AVL ").map { String($0) }, at: 11)
    ed = ed.insert(Array("— café ✨ ").map { String($0) }, at: 15)
    ed = ed.insert(Array("verified!").map { String($0) }, at: ed.current.length)
    editor = ed
    insertIndex = 11
    deleteStart = 11
    deleteCount = 4
    probeIndex = 12
    lastAction = "Loaded 5-chunk balanced AVL Rope (height=\(ed.current.height), len=\(ed.current.length))"
  }

  func clearDocument() {
    editor = .empty
    insertIndex = 0
    deleteStart = 0
    probeIndex = 0
    lastAction = "Cleared Rope to .empty"
  }
}
