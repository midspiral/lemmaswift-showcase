# Guarantees: TalkTimerCodec

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **11** verified contracts: 11 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `OutlineCodec.digitString` | Converts a decimal digit 0...9 into its corresponding 1-character ASCII string "0"..."9". | ✅ confirmed |
| `OutlineCodec.formatTwoDigits` | Formats an integer in 0...59 as the 2-character zero-padded string digitString(value / 10) + digitString(value % 10). | ✅ confirmed |
| `OutlineCodec.formatMinutes` | Formats a minute count in 0...240 as its canonical 1-to-3 character decimal string using digitString without leading zeros. | ✅ confirmed |
| `OutlineCodec.formatDuration` | Formats a valid part duration in minDurationSeconds...maxDurationSeconds as formatMinutes(seconds / 60) + ":" + formatTwoDigits(seconds % 60), with length 4 to 6. | ✅ confirmed |
| `OutlineCodec.parseUnsignedDigits` | Parses a string (within maxLineLength) into 0...99_999: returns nil when empty or longer than 5 characters, and equals OutlineCodec.evalDigits(Array(text), count: text.count) for length 1...5. | ✅ confirmed |
| `OutlineCodec.sliceString` | Builds a String of length hi - lo whose characters exactly equal chars[lo ..< hi] for valid bounds within maxLineLength. | ✅ confirmed |
| `OutlineCodec.trimSpaces` | Removes all leading and trailing ASCII spaces from text (length <= maxLineLength), returning the exact middle slice between the leading and trailing spaces that is either empty or has non-space first and last characters. | ✅ confirmed |
| `OutlineCodec.parseDuration` | Parses a duration string (within maxLineLength): on success returns seconds in minDurationSeconds...maxDurationSeconds, agrees with canonicalColonSeconds(text) whenever canonical (and with canonicalColonSeconds after dropping a single leading space when length >= 5), and may throw OutlineCodecError on failure. | ✅ confirmed |
| `OutlineCodec.containsPipe` | Returns true if and only if text (within maxLineLength) contains the '|' character. | ✅ confirmed |
| `OutlineCodec.formatOutlineLine` | Formats title (length <= maxLineLength - 16) and plannedSeconds into a line of length <= maxLineLength; whenever title is non-empty, has no leading/trailing space, contains no '|', and plannedSeconds is in minDurationSeconds...maxDurationSeconds, returns .success(title + " | " + formatDuration(plannedSeconds)); throws emptyTitle on empty title, and never succeeds when plannedSeconds is out of range (may throw OutlineCodecError on other invalid inputs). | ✅ confirmed |
| `OutlineCodec.parseOutlineLine` | Parses an outline line (within maxLineLength): on success returns a ParsedOutlinePart with non-empty title and plannedSeconds in minDurationSeconds...maxDurationSeconds, agrees with canonicalOutlinePart(line) whenever canonical, and may throw OutlineCodecError on failure. | ✅ confirmed |

## Confirmed Guarantees

**Converts a decimal digit 0...9 into its corresponding 1-character ASCII string "0"..."9".** — `OutlineCodec.digitString`
```swift
public static func digitString(_ digit: Int) -> String
  requires digit >= 0 && digit <= 9
  ensures \result.count == 1
  ensures (digit == 0 ==> \result == "0") && (digit == 1 ==> \result == "1") && (digit == 2 ==> \result == "2") && (digit == 3 ==> \result == "3") && (digit == 4 ==> \result == "4") && (digit == 5 ==> \result == "5") && (digit == 6 ==> \result == "6") && (digit == 7 ==> \result == "7") && (digit == 8 ==> \result == "8") && (digit == 9 ==> \result == "9")
```
- Back-translation: For any integer from 0 to 9, `digitString` returns the one-character decimal string for that digit. The ten cases cover every allowed input, so the output is completely determined. The length-1 clause already follows from those cases.

**Formats an integer in 0...59 as the 2-character zero-padded string digitString(value / 10) + digitString(value % 10).** — `OutlineCodec.formatTwoDigits`
```swift
public static func formatTwoDigits(_ value: Int) -> String
  requires value >= 0 && value <= 59
  ensures \result.count == 2
  ensures \result == OutlineCodec.digitString(value / 10) + OutlineCodec.digitString(value % 10)
```
- Back-translation: For a value from 0 to 59, the result is the tens digit followed by the ones digit. Values below 10 therefore get a leading "0". The output is completely determined in terms of `digitString`, and the length clause follows from that equality.

**Formats a minute count in 0...240 as its canonical 1-to-3 character decimal string using digitString without leading zeros.** — `OutlineCodec.formatMinutes`
```swift
public static func formatMinutes(_ value: Int) -> String
  requires value >= 0 && value <= 240
  ensures \result.count >= 1 && \result.count <= 3
  ensures value < 10 ==> \result == OutlineCodec.digitString(value)
  ensures (10 <= value && value < 100) ==> \result == OutlineCodec.digitString(value / 10) + OutlineCodec.digitString(value % 10)
  ensures value >= 100 ==> \result == OutlineCodec.digitString(value / 100) + OutlineCodec.digitString((value % 100) / 10) + OutlineCodec.digitString(value % 10)
```
- Back-translation: For 0 to 240, the result is the decimal representation of the value with no leading zeros, using 1, 2 or 3 digits according to its size. The three cases cover the whole input range, so the output is completely determined. The explicit length bound allows 1 to 3, and the exact length in each case follows from the case equalities.

**Formats a valid part duration in minDurationSeconds...maxDurationSeconds as formatMinutes(seconds / 60) + ":" + formatTwoDigits(seconds % 60), with length 4 to 6.** — `OutlineCodec.formatDuration`
```swift
public static func formatDuration(_ seconds: Int) -> String
  requires seconds >= OutlineCodec.minDurationSeconds
  requires seconds <= OutlineCodec.maxDurationSeconds
  ensures \result.count >= 4 && \result.count <= 6
  ensures \result == OutlineCodec.formatMinutes(seconds / 60) + ":" + OutlineCodec.formatTwoDigits(seconds % 60)
```
- Back-translation: For an in-range duration, the result is the whole minutes without padding, a colon, and the remaining seconds as two digits. The output is completely determined in terms of the two helper functions. The length bound follows from their length guarantees.

**Parses a string (within maxLineLength) into 0...99_999: returns nil when empty or longer than 5 characters, and equals OutlineCodec.evalDigits(Array(text), count: text.count) for length 1...5.** — `OutlineCodec.parseUnsignedDigits`
```swift
public static func parseUnsignedDigits(_ text: String) -> Int?
  requires text.count <= OutlineCodec.maxLineLength
  ensures switch \result { case .some(let v): v >= 0 && v <= 99_999; case .none: true }
  ensures (text.isEmpty || text.count > 5) ==> \result == nil
  ensures (text.count >= 1 && text.count <= 5) ==> \result == OutlineCodec.evalDigits(Array(text), count: text.count)
```
- Back-translation: Empty text and text longer than 5 characters are rejected. For lengths 1 to 5, the result is whatever `evalDigits` returns over all the characters. Any non-nil result is from 0 to 99,999. This contract does not itself say what `evalDigits` does, including how non-digit characters are treated, so the meaning of a successful parse depends on that function's definition.

**Builds a String of length hi - lo whose characters exactly equal chars[lo ..< hi] for valid bounds within maxLineLength.** — `OutlineCodec.sliceString`
```swift
public static func sliceString(_ chars: [Character], lo: Int, hi: Int) -> String
  requires chars.count <= OutlineCodec.maxLineLength
  requires 0 <= lo && lo <= hi && hi <= chars.count
  ensures \result.count == hi - lo
  ensures Array(\result) == Array(chars[lo ..< hi])
```
- Back-translation: The result is the string made of exactly the characters from index `lo` up to but not including `hi`, in order. This completely determines the character content of the result.

**Removes all leading and trailing ASCII spaces from text (length <= maxLineLength), returning the exact middle slice between the leading and trailing spaces that is either empty or has non-space first and last characters.** — `OutlineCodec.trimSpaces`
```swift
public static func trimSpaces(_ text: String) -> String
  requires text.count <= OutlineCodec.maxLineLength
  ensures \result.count <= text.count
  ensures text.isEmpty ==> \result.isEmpty
  ensures \result.isEmpty || (Array(\result)[0] != " " && Array(\result)[\result.count - 1] != " ")
  ensures exists(lo: int, exists(hi: int, 0 <= lo && lo <= hi && hi <= text.count && \result.count == hi - lo && Array(\result) == Array(Array(text)[lo ..< hi]) && forall(k: int, 0 <= k && k < lo ==> Array(text)[k] == " ") && forall(k: int, hi <= k && k < text.count ==> Array(text)[k] == " ")))
  ensures (!text.isEmpty && Array(text)[0] != " " && Array(text)[text.count - 1] != " ") ==> \result == text
  ensures (text.count >= 2 && Array(text)[0] != " " && Array(text)[text.count - 1] == " " && Array(text)[text.count - 2] != " ") ==> \result == String(text.prefix(text.count - 1))
  ensures (text.count >= 2 && Array(text)[0] == " " && Array(text)[1] != " " && Array(text)[text.count - 1] != " ") ==> \result == String(text.dropFirst(1))
```
- Back-translation: The function removes all leading and trailing " " characters and keeps the contiguous middle part unchanged. Clauses 3 and 4 together determine the result. Clauses 5 to 7 are special cases of that property. Only the literal space character is covered; the contract says nothing about removing tabs, newlines or other whitespace, and clause 4 means they are not removed.

**Parses a duration string (within maxLineLength): on success returns seconds in minDurationSeconds...maxDurationSeconds, agrees with canonicalColonSeconds(text) whenever canonical (and with canonicalColonSeconds after dropping a single leading space when length >= 5), and may throw OutlineCodecError on failure.** — `OutlineCodec.parseDuration`
```swift
public static func parseDuration(_ text: String) throws(OutlineCodecError) -> Int
  requires text.count <= OutlineCodec.maxLineLength
  ensures switch \result { case .success(let s): s >= OutlineCodec.minDurationSeconds && s <= OutlineCodec.maxDurationSeconds; case .failure: true }
  ensures switch OutlineCodec.canonicalColonSeconds(text) { case .some(let v): \result == .success(v); case .none: true }
  ensures switch OutlineCodec.canonicalColonSeconds(text.count >= 5 && Array(text)[0] == " " ? String(text.dropFirst(1)) : "") { case .some(let v): \result == .success(v); case .none: true }
```
- Back-translation: Any successful parse gives an in-range number of seconds. Inputs that `canonicalColonSeconds` recognizes must parse to its value. So must inputs of at least 5 characters that are one space followed by a recognized string. For all other inputs the contract allows either failure or success with any in-range value. It never requires failure for any input and does not say which error is thrown. The strength of clauses 2 and 3 depends on `canonicalColonSeconds`, which is not shown.

**Returns true if and only if text (within maxLineLength) contains the '|' character.** — `OutlineCodec.containsPipe`
```swift
public static func containsPipe(_ text: String) -> Bool
  requires text.count <= OutlineCodec.maxLineLength
  ensures \result <==> exists(i: int, 0 <= i && i < Array(text).count && Array(text)[i] == "|")
  ensures !\result <==> forall(i: int, 0 <= i && i < Array(text).count ==> Array(text)[i] != "|")
```
- Back-translation: `containsPipe` returns true if and only if the text contains a pipe character. This completely determines the result. The second ensures clause is the logical negation of the first, so it adds no new information.

**Formats title (length <= maxLineLength - 16) and plannedSeconds into a line of length <= maxLineLength; whenever title is non-empty, has no leading/trailing space, contains no '|', and plannedSeconds is in minDurationSeconds...maxDurationSeconds, returns .success(title + " | " + formatDuration(plannedSeconds)); throws emptyTitle on empty title, and never succeeds when plannedSeconds is out of range (may throw OutlineCodecError on other invalid inputs).** — `OutlineCodec.formatOutlineLine`
```swift
public static func formatOutlineLine(
    title: String,
    plannedSeconds: Int
  ) throws(OutlineCodecError) -> String
  requires title.count <= OutlineCodec.maxLineLength - 16
  ensures switch \result { case .success(let line): line.count <= OutlineCodec.maxLineLength && !title.isEmpty && plannedSeconds >= OutlineCodec.minDurationSeconds && plannedSeconds <= OutlineCodec.maxDurationSeconds; case .failure(let e): (title.isEmpty ==> e == .emptyTitle) }
  ensures (!title.isEmpty && Array(title)[0] != " " && Array(title)[title.count - 1] != " " && forall(i: int, 0 <= i && i < Array(title).count ==> Array(title)[i] != "|") && plannedSeconds >= OutlineCodec.minDurationSeconds && plannedSeconds <= OutlineCodec.maxDurationSeconds) ==> \result == .success(title + " | " + OutlineCodec.formatDuration(plannedSeconds))
```
- Back-translation: An empty title always causes an `emptyTitle` error, because success requires a non-empty title. An out-of-range duration always causes a failure, but the error is not specified when the title is non-empty. A clean title with an in-range duration always produces "title | duration". For a non-empty title that has a leading or trailing space or contains a pipe, with an in-range duration, the contract allows either failure or success. A success there is only bounded in length; its content is unspecified.

**Parses an outline line (within maxLineLength): on success returns a ParsedOutlinePart with non-empty title and plannedSeconds in minDurationSeconds...maxDurationSeconds, agrees with canonicalOutlinePart(line) whenever canonical, and may throw OutlineCodecError on failure.** — `OutlineCodec.parseOutlineLine`
```swift
public static func parseOutlineLine(_ line: String) throws(OutlineCodecError) -> ParsedOutlinePart
  requires line.count <= OutlineCodec.maxLineLength
  ensures switch \result { case .success(let p): !p.title.isEmpty && p.plannedSeconds >= OutlineCodec.minDurationSeconds && p.plannedSeconds <= OutlineCodec.maxDurationSeconds; case .failure: true }
  ensures switch OutlineCodec.canonicalOutlinePart(line) { case .some(let expected): \result == .success(expected); case .none: true }
```
- Back-translation: Every successfully parsed part has a non-empty title and an in-range duration. Lines that `canonicalOutlinePart` recognizes must parse successfully to its result. For other lines the contract allows failure, or success with any part meeting those two invariants, even one unrelated to the input. It never requires rejection and does not specify errors. It also does not state a round trip with `formatOutlineLine`; whether one follows depends on `canonicalOutlinePart`, which is not shown.

