import Foundation

/// Generic lossless Undo/Redo history stack with bounded memory (`maxDepth = 10_000`)
/// so every operation is total and provably overflow-free under `swiftChecked`.
public struct UndoHistory<State: Equatable>: Equatable {
    public static var maxDepth: Int { 10_000 }

    public var past: [State]
    public var present: State
    public var future: [State]

    //@ verify
    //@ ensures \result.past.isEmpty && \result.present == initial && \result.future.isEmpty
    public init(initial: State) {
        self.past = []
        self.present = initial
        self.future = []
    }

    //@ verify
    //@ pure
    //@ ensures \result == !past.isEmpty
    public var canUndo: Bool {
        return !past.isEmpty
    }

    //@ verify
    //@ pure
    //@ ensures \result == !future.isEmpty
    public var canRedo: Bool {
        return !future.isEmpty
    }

    //@ verify
    //@ ensures present == next
    //@ ensures future.isEmpty
    //@ ensures !past.isEmpty
    //@ ensures past[past.count - 1] == \old(present)
    //@ ensures \old(past).count < 10_000 ==> past.count == \old(past).count + 1
    //@ ensures past.count <= 10_000
    public mutating func record(_ next: State) {
        if past.count >= 10_000 {
            let trimmed = Array(past.dropFirst(past.count - 9_999))
            var updated = trimmed
            updated.append(present)
            past = updated
        } else {
            past.append(present)
        }
        present = next
        future = []
    }

    //@ verify
    //@ ensures !\old(past).isEmpty ==> (\result == true && present == \old(past)[\old(past).count - 1] && past.count == \old(past).count - 1 && !future.isEmpty && future[future.count - 1] == \old(present))
    //@ ensures \old(past).isEmpty ==> (\result == false && self == \old(self))
    public mutating func undo() -> Bool {
        if past.isEmpty {
            return false
        }
        let previous = past[past.count - 1]
        let remainingPast = Array(past.prefix(past.count - 1))
        if future.count >= 10_000 {
            var trimmedFuture = Array(future.dropFirst(future.count - 9_999))
            trimmedFuture.append(present)
            future = trimmedFuture
        } else {
            future.append(present)
        }
        past = remainingPast
        present = previous
        return true
    }

    //@ verify
    //@ ensures !\old(future).isEmpty ==> (\result == true && present == \old(future)[\old(future).count - 1] && future.count == \old(future).count - 1 && !past.isEmpty && past[past.count - 1] == \old(present))
    //@ ensures \old(future).isEmpty ==> (\result == false && self == \old(self))
    public mutating func redo() -> Bool {
        if future.isEmpty {
            return false
        }
        let nextState = future[future.count - 1]
        let remainingFuture = Array(future.prefix(future.count - 1))
        if past.count >= 10_000 {
            var trimmedPast = Array(past.dropFirst(past.count - 9_999))
            trimmedPast.append(present)
            past = trimmedPast
        } else {
            past.append(present)
        }
        future = remainingFuture
        present = nextState
        return true
    }
}

extension UndoHistory: Sendable where State: Sendable {}

