import Foundation

/// Typed errors thrown by the verified ASCII outline parser and formatter.
public enum OutlineCodecError: Error, Equatable, Hashable, Sendable {
  case emptyInput
  case missingSeparator
  case invalidDurationFormat
  case durationOutOfRange
  case emptyTitle
  case reservedCharacterInTitle
}

/// A parsed `(title, plannedSeconds)` entry from a `"Title | M:SS"` outline line.
public struct ParsedOutlinePart: Equatable, Hashable, Sendable {
  public let title: String
  public let plannedSeconds: Int

  public init(title: String, plannedSeconds: Int) {
    self.title = title
    self.plannedSeconds = plannedSeconds
  }
}

/// Formally verified ASCII outline & duration codec (`swiftChecked` + `asciiNoCR`).
/// Demonstrates multi-module LemmaSwift workspaces where Unicode domain models stay
/// under `opaque` while structured text parsing/formatting is proven under `asciiNoCR`.
public enum OutlineCodec {
  public static let minDurationSeconds: Int = 1
  public static let maxDurationSeconds: Int = 14_400
  public static let maxLineLength: Int = 512

  /// Converts a single decimal digit `0...9` to its ASCII character `'0'...'9'`.
  //@ verify
  //@ pure
  //@ requires digit >= 0 && digit <= 9
  public static func digitChar(_ digit: Int) -> Character {
    switch digit {
    case 0: return "0"
    case 1: return "1"
    case 2: return "2"
    case 3: return "3"
    case 4: return "4"
    case 5: return "5"
    case 6: return "6"
    case 7: return "7"
    case 8: return "8"
    default: return "9"
    }
  }

  /// Parses an ASCII digit `'0'...'9'` into `0...9`, or `nil` for any other character.
  //@ verify
  //@ pure
  public static func parseDigit(_ ch: Character) -> Int? {
    switch ch {
    case "0": return 0
    case "1": return 1
    case "2": return 2
    case "3": return 3
    case "4": return 4
    case "5": return 5
    case "6": return 6
    case "7": return 7
    case "8": return 8
    case "9": return 9
    default: return nil
    }
  }

  /// Converts a single decimal digit `0...9` to a 1-character ASCII string.
  //@ contract Converts a decimal digit 0...9 into its corresponding 1-character ASCII string "0"..."9".
  //@ verify
  //@ pure
  //@ requires digit >= 0 && digit <= 9
  //@ ensures \result.count == 1
  //@ ensures (digit == 0 ==> \result == "0") && (digit == 1 ==> \result == "1") && (digit == 2 ==> \result == "2") && (digit == 3 ==> \result == "3") && (digit == 4 ==> \result == "4") && (digit == 5 ==> \result == "5") && (digit == 6 ==> \result == "6") && (digit == 7 ==> \result == "7") && (digit == 8 ==> \result == "8") && (digit == 9 ==> \result == "9")
  public static func digitString(_ digit: Int) -> String {
    switch digit {
    case 0: return "0"
    case 1: return "1"
    case 2: return "2"
    case 3: return "3"
    case 4: return "4"
    case 5: return "5"
    case 6: return "6"
    case 7: return "7"
    case 8: return "8"
    default: return "9"
    }
  }

  /// Formats `0...59` as a zero-padded 2-digit ASCII string (`"00"..."59"`).
  //@ contract Formats an integer in 0...59 as the 2-character zero-padded string digitString(value / 10) + digitString(value % 10).
  //@ verify
  //@ pure
  //@ requires value >= 0 && value <= 59
  //@ ensures \result.count == 2
  //@ ensures \result == OutlineCodec.digitString(value / 10) + OutlineCodec.digitString(value % 10)
  public static func formatTwoDigits(_ value: Int) -> String {
    let tens = value / 10
    let ones = value % 10
    return OutlineCodec.digitString(tens) + OutlineCodec.digitString(ones)
  }

  /// Formats a minute count `0...240` as a canonical 1-to-3 digit ASCII string.
  //@ contract Formats a minute count in 0...240 as its canonical 1-to-3 character decimal string using digitString without leading zeros.
  //@ verify
  //@ pure
  //@ requires value >= 0 && value <= 240
  //@ ensures \result.count >= 1 && \result.count <= 3
  //@ ensures value < 10 ==> \result == OutlineCodec.digitString(value)
  //@ ensures (10 <= value && value < 100) ==> \result == OutlineCodec.digitString(value / 10) + OutlineCodec.digitString(value % 10)
  //@ ensures value >= 100 ==> \result == OutlineCodec.digitString(value / 100) + OutlineCodec.digitString((value % 100) / 10) + OutlineCodec.digitString(value % 10)
  public static func formatMinutes(_ value: Int) -> String {
    if value < 10 {
      return OutlineCodec.digitString(value)
    }
    if value < 100 {
      return OutlineCodec.digitString(value / 10) + OutlineCodec.digitString(value % 10)
    }
    let hundreds = value / 100
    let rem = value % 100
    return OutlineCodec.digitString(hundreds)
      + OutlineCodec.digitString(rem / 10)
      + OutlineCodec.digitString(rem % 10)
  }

  /// Formats a valid part duration (`1...14_400`s) as `"M:SS"`.
  //@ contract Formats a valid part duration in minDurationSeconds...maxDurationSeconds as formatMinutes(seconds / 60) + ":" + formatTwoDigits(seconds % 60), with length 4 to 6.
  //@ verify
  //@ pure
  //@ requires seconds >= OutlineCodec.minDurationSeconds
  //@ requires seconds <= OutlineCodec.maxDurationSeconds
  //@ ensures \result.count >= 4 && \result.count <= 6
  //@ ensures \result == OutlineCodec.formatMinutes(seconds / 60) + ":" + OutlineCodec.formatTwoDigits(seconds % 60)
  public static func formatDuration(_ seconds: Int) -> String {
    let mins = seconds / 60
    let secs = seconds % 60
    return OutlineCodec.formatMinutes(mins) + ":" + OutlineCodec.formatTwoDigits(secs)
  }

  /// Pure recursive specification of unsigned base-10 digit evaluation for 0...5 characters.
  //@ verify
  //@ pure
  //@ requires chars.count <= 5
  //@ requires 0 <= count && count <= chars.count
  //@ decreases count
  public static func evalDigits(_ chars: [Character], count: Int) -> Int? {
    if count == 0 {
      return 0
    }
    guard let prev = OutlineCodec.evalDigits(chars, count: count - 1),
          let d = OutlineCodec.parseDigit(chars[count - 1])
    else {
      return nil
    }
    if prev < 0 || prev > 9_999 || d < 0 || d > 9 {
      return nil
    }
    return prev * 10 + d
  }

  /// Parses a non-empty string of 1...5 ASCII digits into a non-negative `Int` (`0...99_999`).
  //@ contract Parses a string (within maxLineLength) into 0...99_999: returns nil when empty or longer than 5 characters, and equals OutlineCodec.evalDigits(Array(text), count: text.count) for length 1...5.
  //@ verify
  //@ requires text.count <= OutlineCodec.maxLineLength
  //@ ensures switch \result { case .some(let v): v >= 0 && v <= 99_999; case .none: true }
  //@ ensures (text.isEmpty || text.count > 5) ==> \result == nil
  //@ ensures (text.count >= 1 && text.count <= 5) ==> \result == OutlineCodec.evalDigits(Array(text), count: text.count)
  public static func parseUnsignedDigits(_ text: String) -> Int? {
    let chars = Array(text)
    if chars.isEmpty || chars.count > 5 {
      return nil
    }
    var acc = 0
    var i = 0
    while i < chars.count {
      //@ invariant 0 <= i && i <= chars.count
      //@ invariant 0 <= acc && acc <= 99_999
      //@ invariant i == 0 ==> acc == 0
      //@ invariant i == 1 ==> acc <= 9
      //@ invariant i == 2 ==> acc <= 99
      //@ invariant i == 3 ==> acc <= 999
      //@ invariant i == 4 ==> acc <= 9_999
      //@ invariant OutlineCodec.evalDigits(chars, count: i) == .some(acc)
      //@ decreases chars.count - i
      guard let d = OutlineCodec.parseDigit(chars[i]) else {
        var j = i + 1
        while j <= chars.count {
          //@ invariant i + 1 <= j && j <= chars.count + 1
          //@ invariant forall(k: int, i + 1 <= k && k < j ==> OutlineCodec.evalDigits(chars, count: k) == nil)
          //@ decreases chars.count + 1 - j
          j += 1
        }
        return nil
      }
      acc = acc * 10 + d
      i += 1
    }
    return acc
  }

  /// Builds a `String` from a slice of `Character`s `[lo ..< hi]`.
  //@ contract Builds a String of length hi - lo whose characters exactly equal chars[lo ..< hi] for valid bounds within maxLineLength.
  //@ verify
  //@ requires chars.count <= OutlineCodec.maxLineLength
  //@ requires 0 <= lo && lo <= hi && hi <= chars.count
  //@ ensures \result.count == hi - lo
  //@ ensures Array(\result) == Array(chars[lo ..< hi])
  public static func sliceString(_ chars: [Character], lo: Int, hi: Int) -> String {
    var out = ""
    var i = lo
    while i < hi {
      //@ invariant lo <= i && i <= hi
      //@ invariant out.count == i - lo
      //@ invariant Array(out) == Array(chars[lo ..< i])
      //@ decreases hi - i
      out.append(chars[i])
      i += 1
    }
    return out
  }

  /// Trims leading and trailing ASCII space characters (`' '`) from `text`.
  //@ contract Removes all leading and trailing ASCII spaces from text (length <= maxLineLength), returning the exact middle slice between the leading and trailing spaces that is either empty or has non-space first and last characters.
  //@ verify
  //@ requires text.count <= OutlineCodec.maxLineLength
  //@ ensures \result.count <= text.count
  //@ ensures text.isEmpty ==> \result.isEmpty
  //@ ensures \result.isEmpty || (Array(\result)[0] != " " && Array(\result)[\result.count - 1] != " ")
  //@ ensures exists(lo: int, exists(hi: int, 0 <= lo && lo <= hi && hi <= text.count && \result.count == hi - lo && Array(\result) == Array(Array(text)[lo ..< hi]) && forall(k: int, 0 <= k && k < lo ==> Array(text)[k] == " ") && forall(k: int, hi <= k && k < text.count ==> Array(text)[k] == " ")))
  //@ ensures (!text.isEmpty && Array(text)[0] != " " && Array(text)[text.count - 1] != " ") ==> \result == text
  //@ ensures (text.count >= 2 && Array(text)[0] != " " && Array(text)[text.count - 1] == " " && Array(text)[text.count - 2] != " ") ==> \result == String(text.prefix(text.count - 1))
  //@ ensures (text.count >= 2 && Array(text)[0] == " " && Array(text)[1] != " " && Array(text)[text.count - 1] != " ") ==> \result == String(text.dropFirst(1))
  public static func trimSpaces(_ text: String) -> String {
    let chars = Array(text)
    var lo = 0
    while lo < chars.count && chars[lo] == " " {
      //@ invariant 0 <= lo && lo <= chars.count
      //@ invariant forall(k: int, 0 <= k && k < lo ==> chars[k] == " ")
      //@ decreases chars.count - lo
      lo += 1
    }
    var hi = chars.count
    while hi > lo && chars[hi - 1] == " " {
      //@ invariant lo <= hi && hi <= chars.count
      //@ invariant forall(k: int, hi <= k && k < chars.count ==> chars[k] == " ")
      //@ decreases hi - lo
      hi -= 1
    }
    return OutlineCodec.sliceString(chars, lo: lo, hi: hi)
  }

  /// Pure quantifier-free specification of a canonical trimmed `"M:SS"` duration string.
  //@ verify
  //@ pure
  //@ requires trimmed.count <= OutlineCodec.maxLineLength
  public static func canonicalColonSeconds(_ trimmed: String) -> Int? {
    let chars = Array(trimmed)
    if chars.count < 4 || chars.count > 6 {
      return nil
    }
    let c = chars.count - 3
    if chars[0] == " " || chars[chars.count - 1] == " " || chars[c] != ":" {
      return nil
    }
    if chars[0] == ":" || (c > 1 && chars[1] == ":") || (c > 2 && chars[2] == ":") {
      return nil
    }
    if chars[c + 1] == ":" || chars[c + 2] == ":" {
      return nil
    }
    guard let m = OutlineCodec.evalDigits(Array(chars[0 ..< c]), count: c),
          let s = OutlineCodec.evalDigits(Array(chars[(c + 1) ..< chars.count]), count: 2)
    else {
      return nil
    }
    if m < 0 || m > 240 || s < 0 || s > 59 {
      return nil
    }
    let total = m * 60 + s
    if total < OutlineCodec.minDurationSeconds || total > OutlineCodec.maxDurationSeconds {
      return nil
    }
    return total
  }

  /// Parses `"M:SS"` (with `0 <= SS <= 59`) or plain integer seconds into `1...14_400`.
  //@ contract Parses a duration string (within maxLineLength): on success returns seconds in minDurationSeconds...maxDurationSeconds, agrees with canonicalColonSeconds(text) whenever canonical (and with canonicalColonSeconds after dropping a single leading space when length >= 5), and may throw OutlineCodecError on failure.
  //@ verify
  //@ requires text.count <= OutlineCodec.maxLineLength
  //@ ensures switch \result { case .success(let s): s >= OutlineCodec.minDurationSeconds && s <= OutlineCodec.maxDurationSeconds; case .failure: true }
  //@ ensures switch OutlineCodec.canonicalColonSeconds(text) { case .some(let v): \result == .success(v); case .none: true }
  //@ ensures switch OutlineCodec.canonicalColonSeconds(text.count >= 5 && Array(text)[0] == " " ? String(text.dropFirst(1)) : "") { case .some(let v): \result == .success(v); case .none: true }
  public static func parseDuration(_ text: String) throws(OutlineCodecError) -> Int {
    let trimmed = OutlineCodec.trimSpaces(text)
    let chars = Array(trimmed)
    if chars.isEmpty {
      throw .emptyInput
    }
    var colonIndex = -1
    var i = 0
    while i < chars.count {
      //@ invariant 0 <= i && i <= chars.count
      //@ invariant colonIndex == -1 || (0 <= colonIndex && colonIndex < i && chars[colonIndex] == ":")
      //@ invariant colonIndex == -1 ==> forall(k: int, 0 <= k && k < i ==> chars[k] != ":")
      //@ invariant colonIndex != -1 ==> forall(k: int, 0 <= k && k < i && k != colonIndex ==> chars[k] != ":")
      //@ decreases chars.count - i
      if chars[i] == ":" {
        if colonIndex != -1 {
          throw .invalidDurationFormat
        }
        colonIndex = i
      }
      i += 1
    }

    if colonIndex == -1 {
      guard let total = OutlineCodec.parseUnsignedDigits(trimmed) else {
        throw .invalidDurationFormat
      }
      if total < OutlineCodec.minDurationSeconds || total > OutlineCodec.maxDurationSeconds {
        throw .durationOutOfRange
      }
      return total
    }

    let minPart = OutlineCodec.sliceString(chars, lo: 0, hi: colonIndex)
    let secPart = OutlineCodec.sliceString(chars, lo: colonIndex + 1, hi: chars.count)
    if secPart.count != 2 {
      throw .invalidDurationFormat
    }
    guard let mins = OutlineCodec.parseUnsignedDigits(minPart),
          let secs = OutlineCodec.parseUnsignedDigits(secPart)
    else {
      throw .invalidDurationFormat
    }
    if secs < 0 || secs > 59 || mins > 240 {
      throw .durationOutOfRange
    }
    let total = mins * 60 + secs
    if total < OutlineCodec.minDurationSeconds || total > OutlineCodec.maxDurationSeconds {
      throw .durationOutOfRange
    }
    return total
  }

  /// Checks whether `text` contains the reserved outline delimiter `'|'`.
  //@ contract Returns true if and only if text (within maxLineLength) contains the '|' character.
  //@ verify
  //@ requires text.count <= OutlineCodec.maxLineLength
  //@ ensures \result <==> exists(i: int, 0 <= i && i < Array(text).count && Array(text)[i] == "|")
  //@ ensures !\result <==> forall(i: int, 0 <= i && i < Array(text).count ==> Array(text)[i] != "|")
  public static func containsPipe(_ text: String) -> Bool {
    let chars = Array(text)
    var i = 0
    while i < chars.count {
      //@ invariant 0 <= i && i <= chars.count
      //@ invariant forall(k: int, 0 <= k && k < i ==> chars[k] != "|")
      //@ decreases chars.count - i
      if chars[i] == "|" {
        return true
      }
      i += 1
    }
    return false
  }

  /// Formats one outline entry as `"Title | M:SS"`.
  //@ contract Formats title (length <= maxLineLength - 16) and plannedSeconds into a line of length <= maxLineLength; whenever title is non-empty, has no leading/trailing space, contains no '|', and plannedSeconds is in minDurationSeconds...maxDurationSeconds, returns .success(title + " | " + formatDuration(plannedSeconds)); throws emptyTitle on empty title, and never succeeds when plannedSeconds is out of range (may throw OutlineCodecError on other invalid inputs).
  //@ verify
  //@ requires title.count <= OutlineCodec.maxLineLength - 16
  //@ ensures switch \result { case .success(let line): line.count <= OutlineCodec.maxLineLength && !title.isEmpty && plannedSeconds >= OutlineCodec.minDurationSeconds && plannedSeconds <= OutlineCodec.maxDurationSeconds; case .failure(let e): (title.isEmpty ==> e == .emptyTitle) }
  //@ ensures (!title.isEmpty && Array(title)[0] != " " && Array(title)[title.count - 1] != " " && forall(i: int, 0 <= i && i < Array(title).count ==> Array(title)[i] != "|") && plannedSeconds >= OutlineCodec.minDurationSeconds && plannedSeconds <= OutlineCodec.maxDurationSeconds) ==> \result == .success(title + " | " + OutlineCodec.formatDuration(plannedSeconds))
  public static func formatOutlineLine(
    title: String,
    plannedSeconds: Int
  ) throws(OutlineCodecError) -> String {
    let cleanTitle = OutlineCodec.trimSpaces(title)
    if cleanTitle.isEmpty {
      throw .emptyTitle
    }
    if OutlineCodec.containsPipe(cleanTitle) {
      throw .reservedCharacterInTitle
    }
    if plannedSeconds < OutlineCodec.minDurationSeconds
      || plannedSeconds > OutlineCodec.maxDurationSeconds
    {
      throw .durationOutOfRange
    }
    return cleanTitle + " | " + OutlineCodec.formatDuration(plannedSeconds)
  }

  /// Finds the index of the first `'|'` at or after `start`, or `-1` if none exists.
  //@ verify
  //@ pure
  //@ requires chars.count <= OutlineCodec.maxLineLength
  //@ requires 0 <= start && start <= chars.count
  //@ decreases chars.count - start
  public static func firstPipeIndex(_ chars: [Character], start: Int) -> Int {
    if start >= chars.count {
      return -1
    }
    if chars[start] == "|" {
      return start
    }
    return OutlineCodec.firstPipeIndex(chars, start: start + 1)
  }

  /// Pure quantifier-free specification of a canonical `"Title | M:SS"` outline line.
  //@ verify
  //@ pure
  //@ requires line.count <= OutlineCodec.maxLineLength
  public static func canonicalOutlinePart(_ line: String) -> ParsedOutlinePart? {
    let chars = Array(line)
    let p = OutlineCodec.firstPipeIndex(chars, start: 0)
    if p < 2 || p >= chars.count - 2 {
      return nil
    }
    if OutlineCodec.firstPipeIndex(chars, start: p + 1) != -1 {
      return nil
    }
    if chars[0] == " " || chars[p - 2] == " " || chars[p - 1] != " " || chars[p + 1] != " " {
      return nil
    }
    guard let secs = OutlineCodec.canonicalColonSeconds(String(line.dropFirst(p + 2))) else {
      return nil
    }
    return ParsedOutlinePart(title: String(line.prefix(p - 1)), plannedSeconds: secs)
  }

  /// Parses one outline line `"Title | M:SS"` (or `"Title | 90"`).
  //@ contract Parses an outline line (within maxLineLength): on success returns a ParsedOutlinePart with non-empty title and plannedSeconds in minDurationSeconds...maxDurationSeconds, agrees with canonicalOutlinePart(line) whenever canonical, and may throw OutlineCodecError on failure.
  //@ verify
  //@ requires line.count <= OutlineCodec.maxLineLength
  //@ ensures switch \result { case .success(let p): !p.title.isEmpty && p.plannedSeconds >= OutlineCodec.minDurationSeconds && p.plannedSeconds <= OutlineCodec.maxDurationSeconds; case .failure: true }
  //@ ensures switch OutlineCodec.canonicalOutlinePart(line) { case .some(let expected): \result == .success(expected); case .none: true }
  public static func parseOutlineLine(_ line: String) throws(OutlineCodecError) -> ParsedOutlinePart {
    let chars = Array(line)
    if chars.isEmpty {
      throw .emptyInput
    }
    let pipeIndex = OutlineCodec.firstPipeIndex(chars, start: 0)
    if pipeIndex < 0 || pipeIndex >= chars.count {
      throw .missingSeparator
    }
    if OutlineCodec.firstPipeIndex(chars, start: pipeIndex + 1) != -1 {
      throw .reservedCharacterInTitle
    }
    let rawTitle = OutlineCodec.sliceString(chars, lo: 0, hi: pipeIndex)
    let rawDuration = OutlineCodec.sliceString(chars, lo: pipeIndex + 1, hi: chars.count)
    //@ assert rawTitle == String(line.prefix(pipeIndex))
    //@ assert rawDuration == String(line.dropFirst(pipeIndex + 1))
    //@ assert pipeIndex >= 2 ==> String(rawTitle.prefix(pipeIndex - 1)) == String(line.prefix(pipeIndex - 1))
    //@ assert pipeIndex + 2 < line.count ==> String(rawDuration.dropFirst(1)) == String(line.dropFirst(pipeIndex + 2))
    let cleanTitle = OutlineCodec.trimSpaces(rawTitle)
    if cleanTitle.isEmpty {
      throw .emptyTitle
    }
    let seconds = try OutlineCodec.parseDuration(rawDuration)
    return ParsedOutlinePart(title: cleanTitle, plannedSeconds: seconds)
  }
}
