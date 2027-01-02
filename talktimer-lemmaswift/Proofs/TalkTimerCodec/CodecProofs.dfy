// Standalone authored round-trip proofs for TalkTimerCodec (0 dafny audit findings).
// Proves digit round-trip, two-digit & minute formatting round-trip, universal
// duration format/parse round-trip over all 1...14,400 seconds, and outline line round-trip.

lemma DigitCharRoundTrip(d: SwiftInt)
  requires 0 <= d <= 9
  ensures OutlineCodec_parseDigit(OutlineCodec_digitChar(d)) == Some(d)
  ensures |OutlineCodec_digitString(d)| == 1
  ensures OutlineCodec_parseDigit(StringChars(OutlineCodec_digitString(d))[0]) == Some(d)
  ensures StringChars(OutlineCodec_digitString(d))[0] != (' ' as SwiftCharacter)
  ensures StringChars(OutlineCodec_digitString(d))[0] != (':' as SwiftCharacter)
  ensures StringChars(OutlineCodec_digitString(d))[0] != ('|' as SwiftCharacter)
{
}

lemma FormatTwoDigitsEvalRoundTrip(s: SwiftInt)
  requires 0 <= s <= 59
  ensures var txt := OutlineCodec_formatTwoDigits(s);
          |txt| == 2
          && OutlineCodec_evalDigits(StringChars(txt), 2) == Some(s)
          && StringChars(txt)[0] != (' ' as SwiftCharacter)
          && StringChars(txt)[1] != (' ' as SwiftCharacter)
          && StringChars(txt)[0] != (':' as SwiftCharacter)
          && StringChars(txt)[1] != (':' as SwiftCharacter)
          && StringChars(txt)[0] != ('|' as SwiftCharacter)
          && StringChars(txt)[1] != ('|' as SwiftCharacter)
{
  var tens: SwiftInt := s / 10;
  var ones: SwiftInt := s % 10;
  DigitCharRoundTrip(tens);
  DigitCharRoundTrip(ones);
  var txt := OutlineCodec_formatTwoDigits(s);
  var cs := StringChars(txt);
  assert cs[0] == StringChars(OutlineCodec_digitString(tens))[0];
  assert cs[1] == StringChars(OutlineCodec_digitString(ones))[0];
  assert OutlineCodec_evalDigits(cs, 0) == Some(0);
  assert OutlineCodec_evalDigits(cs, 1) == Some(tens);
  assert OutlineCodec_evalDigits(cs, 2) == Some(s);
}

lemma {:isolate_assertions} FormatMinutesEvalRoundTrip(m: SwiftInt)
  requires 0 <= m <= 240
  ensures var txt := OutlineCodec_formatMinutes(m);
          1 <= |txt| <= 3
          && OutlineCodec_evalDigits(StringChars(txt), |txt| as SwiftInt) == Some(m)
          && forall i :: 0 <= i < |txt| ==>
               StringChars(txt)[i] != (' ' as SwiftCharacter)
               && StringChars(txt)[i] != (':' as SwiftCharacter)
               && StringChars(txt)[i] != ('|' as SwiftCharacter)
{
  var txt := OutlineCodec_formatMinutes(m);
  var cs := StringChars(txt);
  if m < 10 {
    DigitCharRoundTrip(m);
    assert |cs| == 1;
    assert OutlineCodec_evalDigits(cs, 0) == Some(0);
    assert OutlineCodec_evalDigits(cs, 1) == Some(m);
    return;
  }
  if m < 100 {
    var d1: SwiftInt := m / 10;
    var d0: SwiftInt := m % 10;
    DigitCharRoundTrip(d1);
    DigitCharRoundTrip(d0);
    assert |cs| == 2;
    assert cs[0] == StringChars(OutlineCodec_digitString(d1))[0];
    assert cs[1] == StringChars(OutlineCodec_digitString(d0))[0];
    assert OutlineCodec_evalDigits(cs, 0) == Some(0);
    assert OutlineCodec_evalDigits(cs, 1) == Some(d1);
    assert OutlineCodec_evalDigits(cs, 2) == Some(m);
    return;
  }
  var d2: SwiftInt := m / 100;
  var rem: SwiftInt := m % 100;
  var d1: SwiftInt := rem / 10;
  var d0: SwiftInt := rem % 10;
  DigitCharRoundTrip(d2);
  DigitCharRoundTrip(d1);
  DigitCharRoundTrip(d0);
  var s2 := OutlineCodec_digitString(d2);
  var s1 := OutlineCodec_digitString(d1);
  var s0 := OutlineCodec_digitString(d0);
  assert txt == ConcatString(ConcatString(s2, s1), s0);
  assert |cs| == 3;
  assert cs[0] == StringChars(s2)[0];
  assert cs[1] == StringChars(s1)[0];
  assert cs[2] == StringChars(s0)[0];
  assert OutlineCodec_evalDigits(cs, 0) == Some(0);
  assert OutlineCodec_evalDigits(cs, 1) == Some(d2);
  assert OutlineCodec_evalDigits(cs, 2) == Some(d2 * 10 + d1);
  assert OutlineCodec_evalDigits(cs, 3) == Some(m);
}

lemma FormatDurationIsCanonical(seconds: SwiftInt)
  requires 1 <= seconds <= 14400
  ensures var formatted := OutlineCodec_formatDuration(seconds);
          4 <= |formatted| <= 6
          && OutlineCodec_canonicalColonSeconds(formatted) == Some(seconds)
          && forall i :: 0 <= i < |formatted| ==> StringChars(formatted)[i] != ('|' as SwiftCharacter)
{
  var mins: SwiftInt := seconds / 60;
  var secs: SwiftInt := seconds % 60;
  FormatMinutesEvalRoundTrip(mins);
  FormatTwoDigitsEvalRoundTrip(secs);
  var minStr := OutlineCodec_formatMinutes(mins);
  var secStr := OutlineCodec_formatTwoDigits(secs);
  var formatted := OutlineCodec_formatDuration(seconds);
  var c: int := |minStr|;
  var cs := StringChars(formatted);
  assert cs[0..c] == StringChars(minStr);
  assert cs[c] == (':' as SwiftCharacter);
  assert cs[c + 1..|cs|] == StringChars(secStr);
}

lemma FirstPipeIndexNone(chars: SwiftArray<SwiftCharacter>, start: SwiftInt)
  requires |chars| <= 512
  requires 0 <= start <= |chars|
  requires forall i :: start <= i < |chars| ==> chars[i] != ('|' as SwiftCharacter)
  ensures OutlineCodec_firstPipeIndex(chars, start) == -1
  decreases |chars| - start
{
  if start < |chars| {
    FirstPipeIndexNone(chars, start + 1);
  }
}

lemma FirstPipeIndexAt(chars: SwiftArray<SwiftCharacter>, start: SwiftInt, target: SwiftInt)
  requires |chars| <= 512
  requires 0 <= start <= target < |chars|
  requires chars[target] == ('|' as SwiftCharacter)
  requires forall i :: start <= i < target ==> chars[i] != ('|' as SwiftCharacter)
  ensures OutlineCodec_firstPipeIndex(chars, start) == target
  decreases target - start
{
  if start < target {
    FirstPipeIndexAt(chars, start + 1, target);
  }
}

method FormatThenParseDurationRoundTrip(seconds: SwiftInt)
  requires 1 <= seconds <= 14400
{
  FormatDurationIsCanonical(seconds);
  var formatted := OutlineCodec_formatDuration(seconds);
  var parsed := OutlineCodec_parseDuration(formatted);
  assert parsed == Ok(seconds);
}

method {:isolate_assertions} FormatThenParseOutlineLineRoundTrip(title: SwiftText, seconds: SwiftInt)
  requires 1 <= |title| <= 496
  requires StringChars(title)[0] != (' ' as SwiftCharacter)
  requires StringChars(title)[|title| - 1] != (' ' as SwiftCharacter)
  requires forall i :: 0 <= i < |title| ==> StringChars(title)[i] != ('|' as SwiftCharacter)
  requires 1 <= seconds <= 14400
{
  FormatDurationIsCanonical(seconds);
  var lineRes := OutlineCodec_formatOutlineLine(title, seconds);
  assert lineRes.Ok?;
  var line := lineRes.value;
  var dur := OutlineCodec_formatDuration(seconds);
  assert line == ConcatString(ConcatString(title, " | "), dur);
  var cs := StringChars(line);
  var p: SwiftInt := (|title| + 1) as SwiftInt;
  FirstPipeIndexAt(cs, 0, p);
  FirstPipeIndexNone(cs, p + 1);
  assert OutlineCodec_firstPipeIndex(cs, 0) == p;
  assert OutlineCodec_firstPipeIndex(cs, p + 1) == -1;
  assert cs[(p as int) - 1] == (' ' as SwiftCharacter);
  assert cs[(p as int) + 1] == (' ' as SwiftCharacter);
  assert cs[0] != (' ' as SwiftCharacter) && cs[(p as int) - 2] != (' ' as SwiftCharacter);
  assert DropFirst(line, (p as int) + 2) == dur;
  assert PrefixSeq(line, (p as int) - 1) == title;
  assert OutlineCodec_canonicalColonSeconds(dur) == Some(seconds);
  assert 2 <= (p as int) && (p as int) < |cs| - 2;
  assert !(p < 2 || p >= ((|cs| as int) - 2));
  assert !(cs[0] == (' ' as SwiftCharacter) || cs[(p as int) - 2] == (' ' as SwiftCharacter) || cs[(p as int) - 1] != (' ' as SwiftCharacter) || cs[(p as int) + 1] != (' ' as SwiftCharacter));
  assert OutlineCodec_canonicalOutlinePart(line) == Some(MakeParsedOutlinePart(title, seconds));
  var parsed := OutlineCodec_parseOutlineLine(line);
  assert parsed == Ok(MakeParsedOutlinePart(title, seconds));
}
