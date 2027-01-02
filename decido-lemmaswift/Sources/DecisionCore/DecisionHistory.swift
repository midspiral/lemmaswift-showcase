import Foundation

/// Generic, formally verified bounded undo/redo history stack for editing decisions.
public struct DecisionHistory<State: Equatable>: Equatable {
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
    maxDepth >= 1
      && maxDepth <= DecisionLimits.maxHistoryEntries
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

  /// Creates a fresh history rooted at `initial`, clamping `maxDepth` into `1...maxHistoryEntries`.
  //@ contract Creates a valid DecisionHistory with current == initial, empty past and future stacks, and maxDepth clamped into 1...maxHistoryEntries.
  //@ verify
  //@ ensures \result.isValid
  //@ ensures \result.current == initial
  //@ ensures \result.past.isEmpty && \result.future.isEmpty
  //@ ensures maxDepth < 1 ==> \result.maxDepth == 1
  //@ ensures maxDepth > DecisionLimits.maxHistoryEntries ==> \result.maxDepth == DecisionLimits.maxHistoryEntries
  //@ ensures (1 <= maxDepth && maxDepth <= DecisionLimits.maxHistoryEntries) ==> \result.maxDepth == maxDepth
  public static func make(initial: State, maxDepth: Int) -> DecisionHistory<State> {
    let clampedDepth: Int
    if maxDepth < 1 {
      clampedDepth = 1
    } else if maxDepth > DecisionLimits.maxHistoryEntries {
      clampedDepth = DecisionLimits.maxHistoryEntries
    } else {
      clampedDepth = maxDepth
    }
    return DecisionHistory(past: [], current: initial, future: [], maxDepth: clampedDepth)
  }

  /// Records a new snapshot, pushing `current` onto `past` and clearing `future`.
  //@ contract Preserves validity and maxDepth; leaves self unchanged if nextState == current, otherwise sets current to nextState, clears future, and pushes old current onto past (appending without dropping entries when past had room).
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

  /// Steps backward to the previous state, pushing `current` onto `future`.
  //@ contract Preserves validity and maxDepth; returns false without changing self when past is empty, otherwise returns true, pops the last past state into current, and pushes old current onto future (without dropping entries when future had room).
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

  /// Steps forward to the next undone state, pushing `current` back onto `past`.
  //@ contract Preserves validity and maxDepth; returns false without changing self when future is empty, otherwise returns true, pops the last future state into current, and pushes old current onto past (without dropping entries when past had room).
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
    let next = future[future.count - 1]
    future = Array(future[0 ..< (future.count - 1)])

    var nextPast = past
    if nextPast.count == maxDepth {
      nextPast = Array(nextPast[1 ..< nextPast.count])
    }
    nextPast.append(current)
    past = nextPast
    current = next
    return true
  }
}

extension DecisionHistory: Sendable where State: Sendable {}
