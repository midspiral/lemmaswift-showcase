public indirect enum Regex: Equatable, Hashable, Sendable {
  case empty
  case epsilon
  case atom(Int)
  case anyAtom
  case concat(Regex, Regex)
  case alt(Regex, Regex)
  case star(Regex)
}
