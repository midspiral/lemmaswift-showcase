public enum RBColor: Equatable, Hashable, Sendable {
  case red
  case black
}

public indirect enum RBTree<Value: Equatable>: Equatable {
  case empty
  case node(RBColor, RBTree<Value>, Int, Value, RBTree<Value>)
}

extension RBTree: Hashable where Value: Hashable {}
extension RBTree: Sendable where Value: Sendable {}
