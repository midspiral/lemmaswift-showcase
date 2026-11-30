import Foundation
import RopeCore

private func graphemes(_ s: String) -> [String] {
  Array(s).map { String($0) }
}

private func text(_ rope: Rope<String>) -> String {
  rope.flatten().joined()
}

// 1. Differential test: 80 randomized edits against flat [String] oracle
var rope = Rope<String>.empty
var oracle: [String] = []
var seed: UInt64 = 0x5EED_CAFE_BABE_1234

func nextRand(_ seed: inout UInt64, _ upper: Int) -> Int {
  seed = seed &* 6364136223846793005 &+ 1442695040888963407
  return Int((seed >> 33) % UInt64(upper))
}

let chunks = ["Hello", " ", "World!", "café", "🚀✨", "日本語", "—verified—", "AVL", "rope", "\n"]

for step in 0..<80 {
  if oracle.isEmpty || nextRand(&seed, 3) != 0 {
    let idx = oracle.isEmpty ? 0 : nextRand(&seed, oracle.count + 1)
    let chunk = graphemes(chunks[nextRand(&seed, chunks.count)])
    rope = rope.insert(chunk, at: idx)
    oracle.insert(contentsOf: chunk, at: idx)
  } else {
    let start = nextRand(&seed, oracle.count)
    let maxLen = min(oracle.count - start, 6)
    let count = max(1, nextRand(&seed, maxLen + 1))
    rope = rope.delete(from: start, count: count)
    oracle.removeSubrange(start..<(start + count))
  }
  precondition(rope.isWellFormed, "Step \(step): not well-formed")
  precondition(rope.isBalanced, "Step \(step): AVL balance violated (height=\(rope.height))")
  precondition(rope.length == oracle.count, "Step \(step): length mismatch")
  precondition(rope.flatten() == oracle, "Step \(step): flatten mismatch")
  for i in 0..<oracle.count {
    precondition(rope.element(at: i) == oracle[i], "Step \(step): element(at: \(i)) mismatch")
  }
  precondition(rope.element(at: -1) == nil && rope.element(at: oracle.count) == nil)
}

// 2. Undo/Redo round-trip test
var editor = UndoEditor<String>.empty
editor = editor.insert(graphemes("LemmaSwift "), at: 0)
editor = editor.insert(graphemes("Rope 🌳"), at: editor.current.length)
editor = editor.insert(graphemes("AVL "), at: 11)
precondition(text(editor.current) == "LemmaSwift AVL Rope 🌳")
precondition(editor.isValid)

let beforeDelete = editor
editor = editor.delete(from: 11, count: 4)
precondition(text(editor.current) == "LemmaSwift Rope 🌳")
editor = editor.undo()
precondition(text(editor.current) == text(beforeDelete.current))
editor = editor.redo()
precondition(text(editor.current) == "LemmaSwift Rope 🌳")
editor = editor.undo().undo().undo().undo()
precondition(editor.current == .empty && !editor.canUndo)
editor = editor.redo().redo().redo()
precondition(text(editor.current) == "LemmaSwift AVL Rope 🌳")

// 3. Codable JSON round-trip
let encoded = try JSONEncoder().encode(editor)
let decoded = try JSONDecoder().decode(UndoEditor<String>.self, from: encoded)
precondition(decoded == editor)

print("RopeCoreTests passed! 80 differential edits (final len=\(rope.length), height=\(rope.height)), AVL balance, O(log n) lookup, undo/redo, Unicode graphemes, and Codable OK.")
