# Guarantees: RopeCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **12** verified contracts: 12 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `Rope.length` | Returns 0 for .empty, elements.count for .leaf, and the cached totalLength for .branch. | ✅ confirmed |
| `Rope.height` | Returns 0 for .empty, 1 for .leaf, and the cached height for .branch. | ✅ confirmed |
| `Rope.isEmpty` | Returns true if and only if the rope is .empty, a .leaf with empty elements, or a .branch with totalLength == 0. | ✅ confirmed |
| `Rope.balanceFactor` | Returns 0 for .empty or .leaf, and left.height - right.height for .branch. | ✅ confirmed |
| `Rope.fromArray` | Constructs a well-formed, balanced Rope from elements: .empty if elements is empty, or .leaf(elements) otherwise, with length == elements.count. | ✅ confirmed |
| `UndoEditor.empty` | Returns a valid empty UndoEditor with current == .empty, empty undo/redo stacks, and cursor == 0. | ✅ confirmed |
| `UndoEditor.canUndo` | Returns true if and only if undoStack is non-empty. | ✅ confirmed |
| `UndoEditor.canRedo` | Returns true if and only if redoStack is non-empty. | ✅ confirmed |
| `UndoEditor.insert` | On a valid editor with 0 <= index <= current.length, returns self unchanged when chunk is empty; otherwise replaces current with current.insert(chunk, at: index), appends the prior current onto undoStack, clears redoStack, and sets cursor to index + chunk.count. | ✅ confirmed |
| `UndoEditor.delete` | On a valid editor with 0 <= start, 0 <= count, and start + count <= current.length, returns self unchanged when count == 0; otherwise replaces current with current.delete(from: start, count: count), appends the prior current onto undoStack, clears redoStack, and sets cursor to start. | ✅ confirmed |
| `UndoEditor.undo` | On a valid editor, returns self unchanged when undoStack is empty; otherwise pops the last snapshot from undoStack into current, appends the prior current onto redoStack, clamps cursor to <= restored current.length, and preserves validity. | ✅ confirmed |
| `UndoEditor.redo` | On a valid editor, returns self unchanged when redoStack is empty; otherwise pops the last snapshot from redoStack into current, appends the prior current onto undoStack, clamps cursor to <= restored current.length, and preserves validity. | ✅ confirmed |

## Confirmed Guarantees

**Returns 0 for .empty, elements.count for .leaf, and the cached totalLength for .branch.** — `Rope.length`
```swift
public var length: Int
  ensures switch self { case .empty: \result == 0; case .leaf(let elements): \result == elements.count; case .branch(_, _, _, let totalLength, _): \result == totalLength }
```
- Back-translation: The length of a rope depends on its case. For an empty rope it is 0. For a leaf it is the number of elements in the leaf. For a branch it is the totalLength value stored in that node. The contract does not say that a branch's stored totalLength equals the combined lengths of its children.

**Returns 0 for .empty, 1 for .leaf, and the cached height for .branch.** — `Rope.height`
```swift
public var height: Int
  ensures switch self { case .empty: \result == 0; case .leaf: \result == 1; case .branch(_, _, _, _, let h): \result == h }
```
- Back-translation: The height of an empty rope is 0. The height of any leaf is 1, even if the leaf holds no elements. The height of a branch is the height value stored in that node. The contract does not relate a branch's stored height to its children's heights.

**Returns true if and only if the rope is .empty, a .leaf with empty elements, or a .branch with totalLength == 0.** — `Rope.isEmpty`
```swift
public var isEmpty: Bool
  ensures switch self { case .empty: \result; case .leaf(let elements): \result == elements.isEmpty; case .branch(_, _, _, let totalLength, _): \result == (totalLength == 0) }
```
- Back-translation: An empty rope reports true. A leaf reports whether its element array is empty. A branch reports whether its stored totalLength is 0. The branch case checks the cached number, not the contents of the subtrees.

**Returns 0 for .empty or .leaf, and left.height - right.height for .branch.** — `Rope.balanceFactor`
```swift
public var balanceFactor: Int
  ensures switch self { case .empty, .leaf: \result == 0; case .branch(let left, let right, _, _, _): \result == left.height - right.height }
```
- Back-translation: The balance factor is 0 for an empty rope or a leaf. For a branch it is the left child's height minus the right child's height. This is a definition of the value only. It places no bound on the difference, so it does not claim any rope is balanced.

**Constructs a well-formed, balanced Rope from elements: .empty if elements is empty, or .leaf(elements) otherwise, with length == elements.count.** — `Rope.fromArray`
```swift
public static func fromArray(_ elements: [Element]) -> Rope<Element>
  ensures \result.isWellFormed && \result.isBalanced && \result.length == elements.count
  ensures elements.isEmpty ==> \result == .empty
  ensures !elements.isEmpty ==> \result == .leaf(elements)
```
- Back-translation: Building a rope from any array gives a rope that satisfies isWellFormed and isBalanced and whose length equals the array's element count. An empty array gives the empty rope. A non-empty array gives a single leaf holding exactly that array, however large it is. The meanings of isWellFormed and isBalanced are defined elsewhere and are not shown here.

**Returns a valid empty UndoEditor with current == .empty, empty undo/redo stacks, and cursor == 0.** — `UndoEditor.empty`
```swift
public static var empty: UndoEditor<Element>
  ensures \result.isValid && \result.current == .empty && \result.undoStack.isEmpty && \result.redoStack.isEmpty && \result.cursor == 0
```
- Back-translation: The empty editor is valid (per isValid, which is not shown). Its current rope is the empty rope, its undo and redo stacks have no entries, and its cursor is 0.

**Returns true if and only if undoStack is non-empty.** — `UndoEditor.canUndo`
```swift
public var canUndo: Bool
  ensures \result == !undoStack.isEmpty
```
- Back-translation: canUndo is true exactly when the undo stack is not empty. This is a definitional equation.

**Returns true if and only if redoStack is non-empty.** — `UndoEditor.canRedo`
```swift
public var canRedo: Bool
  ensures \result == !redoStack.isEmpty
```
- Back-translation: canRedo is true exactly when the redo stack is not empty. This is a definitional equation.

**On a valid editor with 0 <= index <= current.length, returns self unchanged when chunk is empty; otherwise replaces current with current.insert(chunk, at: index), appends the prior current onto undoStack, clears redoStack, and sets cursor to index + chunk.count.** — `UndoEditor.insert`
```swift
public func insert(_ chunk: [Element], at index: Int) -> UndoEditor<Element>
  requires isValid && 0 <= index && index <= current.length
  ensures chunk.isEmpty ==> \result == self
  ensures !chunk.isEmpty ==> (\result.current == current.insert(chunk, at: index) && \result.undoStack == undoStack + [current] && \result.redoStack.isEmpty && \result.cursor == index + chunk.count)
```
- Back-translation: For a valid editor and an index from 0 to the current length, inserting an empty chunk returns the editor unchanged, including its redo stack. Inserting a non-empty chunk sets the current rope to current.insert(chunk, at: index), appends the old current rope to the end of the undo stack, clears the redo stack and sets the cursor to index + chunk.count. The contract does not say that the result is valid, unlike the contracts for undo and redo. It also describes the new rope only in terms of Rope.insert, whose behaviour is not stated here.

**On a valid editor with 0 <= start, 0 <= count, and start + count <= current.length, returns self unchanged when count == 0; otherwise replaces current with current.delete(from: start, count: count), appends the prior current onto undoStack, clears redoStack, and sets cursor to start.** — `UndoEditor.delete`
```swift
public func delete(from start: Int, count: Int) -> UndoEditor<Element>
  requires isValid && 0 <= start && 0 <= count && start + count <= current.length
  ensures count == 0 ==> \result == self
  ensures count > 0 ==> (\result.current == current.delete(from: start, count: count) && \result.undoStack == undoStack + [current] && \result.redoStack.isEmpty && \result.cursor == start)
```
- Back-translation: For a valid editor and an in-range span, deleting 0 elements returns the editor unchanged, including its redo stack. Deleting a positive number of elements sets the current rope to current.delete(from: start, count: count), appends the old current rope to the end of the undo stack, clears the redo stack and sets the cursor to start. The contract does not say that the result is valid, unlike the contracts for undo and redo. It also describes the new rope only in terms of Rope.delete, whose behaviour is not stated here.

**On a valid editor, returns self unchanged when undoStack is empty; otherwise pops the last snapshot from undoStack into current, appends the prior current onto redoStack, clamps cursor to <= restored current.length, and preserves validity.** — `UndoEditor.undo`
```swift
public func undo() -> UndoEditor<Element>
  requires isValid
  ensures \result.isValid
  ensures undoStack.isEmpty ==> \result == self
  ensures !undoStack.isEmpty ==> (\result.current == undoStack[undoStack.count - 1] && \result.undoStack == Array(undoStack[0..<(undoStack.count - 1)]) && \result.redoStack == redoStack + [current] && \result.cursor == (cursor <= undoStack[undoStack.count - 1].length ? cursor : undoStack[undoStack.count - 1].length))
```
- Back-translation: Undoing a valid editor always gives a valid editor. If the undo stack is empty, nothing changes. Otherwise the last entry of the undo stack becomes the current rope and is removed from that stack, and the old current rope is appended to the redo stack. The cursor keeps its old value if that is at most the restored rope's length, and otherwise becomes that length. The cursor is clamped, not restored to its position before the edit.

**On a valid editor, returns self unchanged when redoStack is empty; otherwise pops the last snapshot from redoStack into current, appends the prior current onto undoStack, clamps cursor to <= restored current.length, and preserves validity.** — `UndoEditor.redo`
```swift
public func redo() -> UndoEditor<Element>
  requires isValid
  ensures \result.isValid
  ensures redoStack.isEmpty ==> \result == self
  ensures !redoStack.isEmpty ==> (\result.current == redoStack[redoStack.count - 1] && \result.redoStack == Array(redoStack[0..<(redoStack.count - 1)]) && \result.undoStack == undoStack + [current] && \result.cursor == (cursor <= redoStack[redoStack.count - 1].length ? cursor : redoStack[redoStack.count - 1].length))
```
- Back-translation: Redoing a valid editor always gives a valid editor. If the redo stack is empty, nothing changes. Otherwise the last entry of the redo stack becomes the current rope and is removed from that stack, and the old current rope is appended to the undo stack. The cursor keeps its old value if that is at most the new rope's length, and otherwise becomes that length. The cursor is clamped, not restored to where the original edit left it.

