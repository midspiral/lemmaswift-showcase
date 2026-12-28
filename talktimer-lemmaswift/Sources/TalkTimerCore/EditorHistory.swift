import Foundation

/// Bounds for `EditHistory` capacity under `swiftChecked`.
public enum HistoryLimits {
  public static let minDepth: Int = 1
  public static let maxDepth: Int = 200
  public static let defaultDepth: Int = 50
}

/// Generic, formally verified bounded undo/redo history stack.
/// Demonstrates LemmaSwift `Equatable`-constrained generics (`State: Equatable`),
/// `mutating` contracts with `\old(...)`, and exact undo/redo inverse laws.
public struct EditHistory<State: Equatable>: Equatable {
  public var past: [State]
  public var current: State
  public var future: [State]
  public let maxDepth: Int

  public init(past: [State], current: State, future: [State], maxDepth: Int) {
    self.past = past
    self.current = current
    self.future = future
    self.maxDepth = maxDepth
  }

  /// Structural validity invariant: bounded capacity and stacks within `maxDepth`.
  //@ verify
  //@ pure
  public var isValid: Bool {
    maxDepth >= HistoryLimits.minDepth
      && maxDepth <= HistoryLimits.maxDepth
      && past.count <= maxDepth
      && future.count <= maxDepth
  }

  /// Whether an undo step is available.
  //@ verify
  //@ pure
  public var canUndo: Bool {
    !past.isEmpty
  }

  /// Whether a redo step is available.
  //@ verify
  //@ pure
  public var canRedo: Bool {
    !future.isEmpty
  }

  /// Creates a fresh history rooted at `initial`, clamping `maxDepth` into `1...200`.
  //@ verify
  //@ ensures \result.isValid
  //@ ensures \result.current == initial
  //@ ensures \result.past.isEmpty && \result.future.isEmpty
  public static func make(initial: State, maxDepth: Int) -> EditHistory<State> {
    let clampedDepth: Int
    if maxDepth < HistoryLimits.minDepth {
      clampedDepth = HistoryLimits.minDepth
    } else if maxDepth > HistoryLimits.maxDepth {
      clampedDepth = HistoryLimits.maxDepth
    } else {
      clampedDepth = maxDepth
    }
    return EditHistory(past: [], current: initial, future: [], maxDepth: clampedDepth)
  }

  /// Records a new state snapshot, pushing `current` onto `past` and clearing `future`.
  /// Recording an identical state (`nextState == current`) is a guaranteed no-op.
  //@ verify
  //@ requires isValid
  //@ ensures isValid
  //@ ensures maxDepth == \old(maxDepth)
  //@ ensures nextState == \old(current) ==> self == \old(self)
  //@ ensures nextState != \old(current) ==> (current == nextState && future.isEmpty && !past.isEmpty && past[past.count - 1] == \old(current))
  //@ ensures (nextState != \old(current) && \old(past).count < maxDepth) ==> (past.count == \old(past).count + 1 && Array(past[0 ..< \old(past).count]) == \old(past))
  public mutating func record(_ nextState: State) {
    if nextState == current {
      return
    }
    var nextPast = past
    if nextPast.count == maxDepth {
      nextPast = Array(nextPast[1 ..< nextPast.count])
    }
    nextPast.append(current)
    past = nextPast
    current = nextState
    future = []
  }

  /// Steps backward to the most recent state in `past`, pushing the displaced state onto `future`.
  //@ verify
  //@ requires isValid
  //@ ensures isValid
  //@ ensures maxDepth == \old(maxDepth)
  //@ ensures \old(past).isEmpty ==> (!\result && self == \old(self))
  //@ ensures !\old(past).isEmpty ==> (\result && current == \old(past)[\old(past).count - 1] && past == Array(\old(past)[0 ..< (\old(past).count - 1)]) && !future.isEmpty && future[future.count - 1] == \old(current))
  //@ ensures (!\old(past).isEmpty && \old(future).count < maxDepth) ==> (future.count == \old(future).count + 1 && Array(future[0 ..< \old(future).count]) == \old(future))
  public mutating func undo() -> Bool {
    if past.isEmpty {
      return false
    }
    let previous = past[past.count - 1]
    past = Array(past[0 ..< (past.count - 1)])

    var nextFuture = future
    if nextFuture.count == maxDepth {
      nextFuture = Array(nextFuture[1 ..< nextFuture.count])
    }
    nextFuture.append(current)
    future = nextFuture
    current = previous
    return true
  }

  /// Steps forward to the most recent undone state in `future`, pushing `current` back onto `past`.
  //@ verify
  //@ requires isValid
  //@ ensures isValid
  //@ ensures maxDepth == \old(maxDepth)
  //@ ensures \old(future).isEmpty ==> (!\result && self == \old(self))
  //@ ensures !\old(future).isEmpty ==> (\result && current == \old(future)[\old(future).count - 1] && future == Array(\old(future)[0 ..< (\old(future).count - 1)]) && !past.isEmpty && past[past.count - 1] == \old(current))
  //@ ensures (!\old(future).isEmpty && \old(past).count < maxDepth) ==> (past.count == \old(past).count + 1 && Array(past[0 ..< \old(past).count]) == \old(past))
  public mutating func redo() -> Bool {
    if future.isEmpty {
      return false
    }
    let restored = future[future.count - 1]
    future = Array(future[0 ..< (future.count - 1)])

    var nextPast = past
    if nextPast.count == maxDepth {
      nextPast = Array(nextPast[1 ..< nextPast.count])
    }
    nextPast.append(current)
    past = nextPast
    current = restored
    return true
  }
}

extension EditHistory: Sendable where State: Sendable {}
