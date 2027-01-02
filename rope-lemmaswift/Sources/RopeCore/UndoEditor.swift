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

  //@ contract Returns a valid empty UndoEditor with current == .empty, empty undo/redo stacks, and cursor == 0.
  //@ verify
  //@ pure
  //@ ensures \result.isValid && \result.current == .empty && \result.undoStack.isEmpty && \result.redoStack.isEmpty && \result.cursor == 0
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

  //@ contract Returns true if and only if undoStack is non-empty.
  //@ verify
  //@ pure
  //@ ensures \result == !undoStack.isEmpty
  public var canUndo: Bool {
    !undoStack.isEmpty
  }

  //@ contract Returns true if and only if redoStack is non-empty.
  //@ verify
  //@ pure
  //@ ensures \result == !redoStack.isEmpty
  public var canRedo: Bool {
    !redoStack.isEmpty
  }

  //@ contract On a valid editor with 0 <= index <= current.length, returns self unchanged when chunk is empty; otherwise replaces current with current.insert(chunk, at: index), appends the prior current onto undoStack, clears redoStack, and sets cursor to index + chunk.count.
  //@ verify
  //@ pure
  //@ requires isValid && 0 <= index && index <= current.length
  //@ ensures chunk.isEmpty ==> \result == self
  //@ ensures !chunk.isEmpty ==> (\result.current == current.insert(chunk, at: index) && \result.undoStack == undoStack + [current] && \result.redoStack.isEmpty && \result.cursor == index + chunk.count)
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

  //@ contract On a valid editor with 0 <= start, 0 <= count, and start + count <= current.length, returns self unchanged when count == 0; otherwise replaces current with current.delete(from: start, count: count), appends the prior current onto undoStack, clears redoStack, and sets cursor to start.
  //@ verify
  //@ pure
  //@ requires isValid && 0 <= start && 0 <= count && start + count <= current.length
  //@ ensures count == 0 ==> \result == self
  //@ ensures count > 0 ==> (\result.current == current.delete(from: start, count: count) && \result.undoStack == undoStack + [current] && \result.redoStack.isEmpty && \result.cursor == start)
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

  //@ contract On a valid editor, returns self unchanged when undoStack is empty; otherwise pops the last snapshot from undoStack into current, appends the prior current onto redoStack, clamps cursor to <= restored current.length, and preserves validity.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result.isValid
  //@ ensures undoStack.isEmpty ==> \result == self
  //@ ensures !undoStack.isEmpty ==> (\result.current == undoStack[undoStack.count - 1] && \result.undoStack == Array(undoStack[0..<(undoStack.count - 1)]) && \result.redoStack == redoStack + [current] && \result.cursor == (cursor <= undoStack[undoStack.count - 1].length ? cursor : undoStack[undoStack.count - 1].length))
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

  //@ contract On a valid editor, returns self unchanged when redoStack is empty; otherwise pops the last snapshot from redoStack into current, appends the prior current onto undoStack, clamps cursor to <= restored current.length, and preserves validity.
  //@ verify
  //@ pure
  //@ requires isValid
  //@ ensures \result.isValid
  //@ ensures redoStack.isEmpty ==> \result == self
  //@ ensures !redoStack.isEmpty ==> (\result.current == redoStack[redoStack.count - 1] && \result.redoStack == Array(redoStack[0..<(redoStack.count - 1)]) && \result.undoStack == undoStack + [current] && \result.cursor == (cursor <= redoStack[redoStack.count - 1].length ? cursor : redoStack[redoStack.count - 1].length))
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
