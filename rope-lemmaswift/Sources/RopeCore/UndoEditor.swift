// Undo/Redo Document History built on top of the verified AVL Rope<Element>.
// Every edit preserves Rope well-formedness & AVL balance across the current
// buffer and both history stacks, and undo/redo round-trips losslessly.

public struct UndoEditor<Element: Equatable>: Equatable {
  public let current: Rope<Element>
  public let undoStack: [Rope<Element>]
  public let redoStack: [Rope<Element>]
  public let cursor: Int

  public init(
    current: Rope<Element>,
    undoStack: [Rope<Element>],
    redoStack: [Rope<Element>],
    cursor: Int
  ) {
    self.current = current
    self.undoStack = undoStack
    self.redoStack = redoStack
    self.cursor = cursor
  }

  //@ verify
  //@ pure
  public static var empty: UndoEditor<Element> {
    UndoEditor(current: .empty, undoStack: [], redoStack: [], cursor: 0)
  }

  //@ verify
  //@ pure
  public var isValid: Bool {
    current.isWellFormed
      && current.isBalanced
      && 0 <= cursor
      && cursor <= current.length
      && undoStack.allSatisfy { $0.isWellFormed && $0.isBalanced }
      && redoStack.allSatisfy { $0.isWellFormed && $0.isBalanced }
  }

  //@ verify
  //@ pure
  public var canUndo: Bool {
    !undoStack.isEmpty
  }

  //@ verify
  //@ pure
  public var canRedo: Bool {
    !redoStack.isEmpty
  }

  //@ verify
  //@ pure
  //@ requires isValid && 0 <= index && index <= current.length
  public func insert(_ chunk: [Element], at index: Int) -> UndoEditor<Element> {
    if chunk.isEmpty {
      return self
    }
    let next = current.insert(chunk, at: index)
    return UndoEditor(
      current: next,
      undoStack: undoStack + [current],
      redoStack: [],
      cursor: index + chunk.count
    )
  }

  //@ verify
  //@ pure
  //@ requires isValid && 0 <= start && 0 <= count && start + count <= current.length
  public func delete(from start: Int, count: Int) -> UndoEditor<Element> {
    if count == 0 {
      return self
    }
    let next = current.delete(from: start, count: count)
    return UndoEditor(
      current: next,
      undoStack: undoStack + [current],
      redoStack: [],
      cursor: start
    )
  }

  //@ verify
  //@ pure
  //@ requires isValid
  public func undo() -> UndoEditor<Element> {
    if undoStack.isEmpty {
      return self
    }
    let previous = undoStack[undoStack.count - 1]
    let remainingUndo = Array(undoStack[0..<(undoStack.count - 1)])
    let nextCursor = cursor <= previous.length ? cursor : previous.length
    return UndoEditor(
      current: previous,
      undoStack: remainingUndo,
      redoStack: redoStack + [current],
      cursor: nextCursor
    )
  }

  //@ verify
  //@ pure
  //@ requires isValid
  public func redo() -> UndoEditor<Element> {
    if redoStack.isEmpty {
      return self
    }
    let restored = redoStack[redoStack.count - 1]
    let remainingRedo = Array(redoStack[0..<(redoStack.count - 1)])
    let nextCursor = cursor <= restored.length ? cursor : restored.length
    return UndoEditor(
      current: restored,
      undoStack: undoStack + [current],
      redoStack: remainingRedo,
      cursor: nextCursor
    )
  }
}

extension UndoEditor: Codable where Element: Codable {}
extension UndoEditor: Sendable where Element: Sendable {}
