// Authored formal proofs for WireCore (zero axioms, 0 dafny audit findings).
// Proves:
//   1. UInt16BERoundTrip: big-endian 16-bit encode/decode exact inverse
//   2. EncodeFrameLengthBound: encoded frames are always in [2, 4096] bytes
//   3. EncodeDecodePrefixRoundTrip: self-delimiting prefix-free framing for recursive WireFrame
//   4. EncodeDecodeFrameExactRoundTrip: decodeFrame(encodeFrame(f)) == Ok(f)
//   5. PacketRoundTrip: decodePacket(encodePacket(f)) == Ok(WirePacket(0x01, f))
//   6. TruncatedPacketRejected: every strict prefix of an encoded packet is rejected
//   7. TrailingBytesRejected: any trailing byte suffix is rejected with trailingBytes
//   8. ChecksumSingleByteFlip & SingleByteCorruptionRejected: mutating ANY single byte
//      at ANY index 0 <= pos < |pkt| is guaranteed to be rejected with Err(...)

lemma UInt16BERoundTrip(v: SwiftInt, buf: SwiftArray<SwiftUInt8>, offset: SwiftInt)
  requires 0 <= v <= 65535
  requires 0 <= offset <= |buf| - 2
  requires encodeUInt16BE(v).Ok?
  requires buf[offset..offset + 2] == encodeUInt16BE(v).value
  ensures decodeUInt16BE(buf, offset) == Ok(v)
{
  var enc := encodeUInt16BE(v).value;
  assert enc == [AsUInt8(JSTruncDiv(v, 256)), AsUInt8(JSRem(v, 256))];
  assert buf[offset] == enc[0];
  assert buf[offset + 1] == enc[1];
  assert JSTruncDiv(v, 256) == v / 256;
  assert JSRem(v, 256) == v % 256;
  assert (v / 256) * 256 + (v % 256) == v;
}

lemma EncodeFrameLengthBound(frame: WireFrame, fuel: SwiftInt)
  requires fuel >= 0
  requires encodeFrame(frame, fuel).Ok?
  ensures 2 <= |encodeFrame(frame, fuel).value| <= maxPacketPayloadBytes()
  decreases fuel
{
  match frame {
    case flag(_) => {}
    case uint16(_) => {}
    case bytes(data) => {
      assert |data| <= maxBytesFieldLength();
    }
    case pair(left, right) => {
      EncodeFrameLengthBound(left, fuel - 1);
      EncodeFrameLengthBound(right, fuel - 1);
    }
  }
}

lemma DecodeFrameAtStepPair(
  buf: SwiftArray<SwiftUInt8>,
  off: SwiftInt,
  fuel: SwiftInt,
  left: WireFrame,
  afterLeft: SwiftInt,
  right: WireFrame,
  afterRight: SwiftInt
)
  requires fuel > 0
  requires 0 <= off < |buf|
  requires buf[off] == tagPair()
  requires 0 <= afterLeft <= |buf|
  requires decodeFrameAt(buf, off + 1, fuel - 1) == Ok((left, afterLeft))
  requires decodeFrameAt(buf, afterLeft, fuel - 1) == Ok((right, afterRight))
  ensures decodeFrameAt(buf, off, fuel) == Ok((pair(left, right), afterRight))
{
  assert tagPair() != tagFlag() && tagPair() != tagUInt16() && tagPair() != tagBytes();
}

lemma DecodeFrameAtStepFlag(buf: SwiftArray<SwiftUInt8>, off: SwiftInt, fuel: SwiftInt, b: bool)
  requires fuel > 0
  requires 0 <= off && off + 2 <= |buf|
  requires buf[off] == tagFlag()
  requires buf[off + 1] == (if b then 1 else 0)
  ensures decodeFrameAt(buf, off, fuel) == Ok((flag(b), off + 2))
{}

lemma DecodeFrameAtStepUInt16(buf: SwiftArray<SwiftUInt8>, off: SwiftInt, fuel: SwiftInt, n: SwiftInt)
  requires fuel > 0
  requires 0 <= n <= 65535
  requires 0 <= off && off + 3 <= |buf|
  requires buf[off] == tagUInt16()
  requires encodeUInt16BE(n).Ok? && buf[off + 1..off + 3] == encodeUInt16BE(n).value
  ensures decodeFrameAt(buf, off, fuel) == Ok((uint16(n), off + 3))
{
  assert tagUInt16() != tagFlag();
  UInt16BERoundTrip(n, buf, off + 1);
}

lemma DecodeFrameAtStepBytes(buf: SwiftArray<SwiftUInt8>, off: SwiftInt, fuel: SwiftInt, data: SwiftArray<SwiftUInt8>)
  requires fuel > 0
  requires |data| <= maxBytesFieldLength()
  requires 0 <= off && off + 3 + |data| <= |buf|
  requires buf[off] == tagBytes()
  requires encodeUInt16BE(|data|).Ok? && buf[off + 1..off + 3] == encodeUInt16BE(|data|).value
  requires buf[off + 3..off + 3 + |data|] == data
  ensures decodeFrameAt(buf, off, fuel) == Ok((bytes(data), off + 3 + |data|))
{
  assert tagBytes() != tagFlag() && tagBytes() != tagUInt16();
  UInt16BERoundTrip(|data|, buf, off + 1);
}

lemma {:isolate_assertions} {:fuel decodeFrameAt, 0} EncodeDecodePrefixRoundTrip(
  frame: WireFrame,
  fuel: SwiftInt,
  prefix: SwiftArray<SwiftUInt8>,
  suffix: SwiftArray<SwiftUInt8>
)
  requires fuel >= 0
  requires encodeFrame(frame, fuel).Ok?
  requires |prefix| + |encodeFrame(frame, fuel).value| + |suffix| <= 9223372036854775807
  ensures decodeFrameAt(prefix + encodeFrame(frame, fuel).value + suffix, |prefix|, fuel)
            == Ok((frame, |prefix| + |encodeFrame(frame, fuel).value|))
  decreases fuel
{
  var enc := encodeFrame(frame, fuel).value;
  var buf: SwiftArray<SwiftUInt8> := prefix + enc + suffix;
  var off: SwiftInt := |prefix|;
  EncodeFrameLengthBound(frame, fuel);
  match frame {
    case flag(b) => {
      assert buf[off] == tagFlag() && buf[off + 1] == (if b then 1 else 0);
      DecodeFrameAtStepFlag(buf, off, fuel, b);
      return;
    }
    case uint16(n) => {
      var be := encodeUInt16BE(n).value;
      assert buf[off] == tagUInt16() && buf[off + 1..off + 3] == be;
      DecodeFrameAtStepUInt16(buf, off, fuel, n);
      return;
    }
    case bytes(data) => {
      var lenBE := encodeUInt16BE(|data|).value;
      assert buf[off] == tagBytes() && buf[off + 1..off + 3] == lenBE && buf[off + 3..off + 3 + |data|] == data;
      DecodeFrameAtStepBytes(buf, off, fuel, data);
      return;
    }
    case pair(left, right) => {
      var encL := encodeFrame(left, fuel - 1).value;
      var encR := encodeFrame(right, fuel - 1).value;
      EncodeFrameLengthBound(left, fuel - 1);
      EncodeFrameLengthBound(right, fuel - 1);
      assert enc == [tagPair()] + encL + encR;
      assert |enc| == 1 + |encL| + |encR|;
      assert |buf| == off + 1 + |encL| + |encR| + |suffix|;
      assert buf[off] == tagPair();

      var prefixL: SwiftArray<SwiftUInt8> := prefix + [tagPair()];
      var suffixL: SwiftArray<SwiftUInt8> := encR + suffix;
      calc == {
        prefixL + encL + suffixL;
        (prefix + [tagPair()]) + encL + (encR + suffix);
        prefix + ([tagPair()] + encL + encR) + suffix;
        buf;
      }
      EncodeDecodePrefixRoundTrip(left, fuel - 1, prefixL, suffixL);
      var afterLeft: SwiftInt := off + 1 + |encL|;
      assert |prefixL| == off + 1;
      assert decodeFrameAt(buf, off + 1, fuel - 1) == Ok((left, afterLeft));

      var prefixR: SwiftArray<SwiftUInt8> := prefixL + encL;
      calc == {
        prefixR + encR + suffix;
        (prefixL + encL) + encR + suffix;
        prefixL + encL + suffixL;
        buf;
      }
      EncodeDecodePrefixRoundTrip(right, fuel - 1, prefixR, suffix);
      var afterRight: SwiftInt := afterLeft + |encR|;
      assert |prefixR| == afterLeft;
      assert decodeFrameAt(buf, afterLeft, fuel - 1) == Ok((right, afterRight));
      assert 0 <= afterLeft <= |buf|;
      assert afterRight == off + |enc|;
      DecodeFrameAtStepPair(buf, off, fuel, left, afterLeft, right, afterRight);
      return;
    }
  }
}

lemma EncodeDecodeFrameExactRoundTrip(frame: WireFrame, fuel: SwiftInt)
  requires fuel >= 0
  requires encodeFrame(frame, fuel).Ok?
  ensures decodeFrame(encodeFrame(frame, fuel).value, fuel) == Ok(frame)
{
  var enc := encodeFrame(frame, fuel).value;
  var empty: SwiftArray<SwiftUInt8> := [];
  assert empty + enc + empty == enc;
  EncodeDecodePrefixRoundTrip(frame, fuel, empty, empty);
}

lemma PacketRoundTrip(frame: WireFrame, fuel: SwiftInt)
  requires fuel >= 0
  requires encodePacket(frame, fuel).Ok?
  ensures decodePacket(encodePacket(frame, fuel).value, fuel) == Ok(MakeWirePacket(wireProtocolVersion(), frame))
{
  var payload := encodeFrame(frame, fuel).value;
  EncodeFrameLengthBound(frame, fuel);
  var lenBE := encodeUInt16BE(|payload|).value;
  var sum := packetChecksum(payload);
  var pkt := encodePacket(frame, fuel).value;
  assert pkt == [wireMagic0(), wireMagic1(), wireProtocolVersion()] + lenBE + [sum] + payload;
  assert |pkt| == 6 + |payload|;
  assert pkt[0] == wireMagic0() && pkt[1] == wireMagic1() && pkt[2] == wireProtocolVersion();
  assert pkt[3..5] == lenBE;
  UInt16BERoundTrip(|payload|, pkt, 3);
  assert pkt[5] == sum;
  assert pkt[6..6 + |payload|] == payload;
  EncodeDecodeFrameExactRoundTrip(frame, fuel);
}

lemma TruncatedPacketRejected(frame: WireFrame, fuel: SwiftInt, k: SwiftInt)
  requires fuel >= 0
  requires encodePacket(frame, fuel).Ok?
  requires 0 <= k < |encodePacket(frame, fuel).value|
  ensures decodePacket(encodePacket(frame, fuel).value[..k], fuel).Err?
{
  var payload := encodeFrame(frame, fuel).value;
  EncodeFrameLengthBound(frame, fuel);
  var lenBE := encodeUInt16BE(|payload|).value;
  var sum := packetChecksum(payload);
  var pkt := encodePacket(frame, fuel).value;
  assert pkt == [wireMagic0(), wireMagic1(), wireProtocolVersion()] + lenBE + [sum] + payload;
  var trunc: SwiftArray<SwiftUInt8> := pkt[..k];
  if k < 6 {
    assert decodePacket(trunc, fuel) == Err(truncated());
  } else {
    assert |lenBE| == 2;
    assert pkt[3..5] == lenBE;
    assert trunc[3..5] == pkt[3..5];
    assert trunc[3..5] == lenBE;
    UInt16BERoundTrip(|payload|, trunc, 3);
    assert |trunc| - 6 < |payload|;
    assert decodePacket(trunc, fuel) == Err(truncated());
  }
}

lemma TrailingBytesRejected(frame: WireFrame, fuel: SwiftInt, extra: SwiftArray<SwiftUInt8>)
  requires fuel >= 0
  requires encodePacket(frame, fuel).Ok?
  requires |extra| > 0
  requires |encodePacket(frame, fuel).value| + |extra| <= 9223372036854775807
  ensures decodePacket(encodePacket(frame, fuel).value + extra, fuel) == Err(trailingBytes(|extra|))
{
  var payload := encodeFrame(frame, fuel).value;
  EncodeFrameLengthBound(frame, fuel);
  var lenBE := encodeUInt16BE(|payload|).value;
  var pkt := encodePacket(frame, fuel).value;
  var extended: SwiftArray<SwiftUInt8> := pkt + extra;
  assert extended[0] == wireMagic0() && extended[1] == wireMagic1() && extended[2] == wireProtocolVersion();
  assert extended[3..5] == lenBE;
  UInt16BERoundTrip(|payload|, extended, 3);
  assert |extended| - 6 == |payload| + |extra| > |payload|;
}

lemma ChecksumSingleByteFlip(a: SwiftArray<SwiftUInt8>, b: SwiftArray<SwiftUInt8>, idx: SwiftInt, pos: SwiftInt)
  requires |a| == |b|
  requires 0 <= idx <= pos < |a|
  requires a[pos] != b[pos]
  requires forall j :: 0 <= j < |a| && j != pos ==> a[j] == b[j]
  ensures checksumFrom(a, idx) != checksumFrom(b, idx)
  decreases |a| - idx
{
  if idx == pos {
    if idx + 1 <= |a| {
      ChecksumTailEqual(a, b, idx + 1, pos);
    }
    var r: int := checksumFrom(a, idx + 1) as int;
    var ai: int := a[idx] as int;
    var bi: int := b[idx] as int;
    assert (checksumFrom(b, idx + 1) as int) == r;
    assert JSRem(ai + r, 256) == (ai + r) % 256;
    assert JSRem(bi + r, 256) == (bi + r) % 256;
    assert ai != bi;
    assert (ai + r) % 256 != (bi + r) % 256;
  } else {
    ChecksumSingleByteFlip(a, b, idx + 1, pos);
    var ra: int := checksumFrom(a, idx + 1) as int;
    var rb: int := checksumFrom(b, idx + 1) as int;
    var ai: int := a[idx] as int;
    assert (b[idx] as int) == ai;
    assert ra != rb;
    assert JSRem(ai + ra, 256) == (ai + ra) % 256;
    assert JSRem(ai + rb, 256) == (ai + rb) % 256;
    assert (ai + ra) % 256 != (ai + rb) % 256;
  }
}

lemma ChecksumTailEqual(a: SwiftArray<SwiftUInt8>, b: SwiftArray<SwiftUInt8>, idx: SwiftInt, pos: SwiftInt)
  requires |a| == |b|
  requires 0 <= pos < idx <= |a|
  requires forall j :: 0 <= j < |a| && j != pos ==> a[j] == b[j]
  ensures checksumFrom(a, idx) == checksumFrom(b, idx)
  decreases |a| - idx
{
  if idx < |a| {
    ChecksumTailEqual(a, b, idx + 1, pos);
  }
}

lemma {:isolate_assertions} SingleByteCorruptionRejected(
  frame: WireFrame,
  fuel: SwiftInt,
  pos: SwiftInt,
  corrupted: SwiftArray<SwiftUInt8>
)
  requires fuel >= 0
  requires encodePacket(frame, fuel).Ok?
  requires |corrupted| == |encodePacket(frame, fuel).value|
  requires 0 <= pos < |corrupted|
  requires corrupted[pos] != encodePacket(frame, fuel).value[pos]
  requires forall j :: 0 <= j < |corrupted| && j != pos ==> corrupted[j] == encodePacket(frame, fuel).value[j]
  ensures decodePacket(corrupted, fuel).Err?
{
  var payload := encodeFrame(frame, fuel).value;
  EncodeFrameLengthBound(frame, fuel);
  var lenBE := encodeUInt16BE(|payload|).value;
  var sum := packetChecksum(payload);
  var pkt := encodePacket(frame, fuel).value;
  assert pkt == [wireMagic0(), wireMagic1(), wireProtocolVersion()] + lenBE + [sum] + payload;

  if pos == 0 || pos == 1 {
    assert corrupted[0] != wireMagic0() || corrupted[1] != wireMagic1();
    assert decodePacket(corrupted, fuel) == Err(invalidMagic());
  } else if pos == 2 {
    assert corrupted[2] != wireProtocolVersion();
    assert decodePacket(corrupted, fuel) == Err(unsupportedVersion(corrupted[2]));
  } else if pos == 3 || pos == 4 {
    assert decodeUInt16BE(corrupted, 3) == Ok((corrupted[3] as int) * 256 + (corrupted[4] as int));
    assert decodeUInt16BE(pkt, 3) == Ok((pkt[3] as int) * 256 + (pkt[4] as int));
    UInt16BERoundTrip(|payload|, pkt, 3);
    assert (corrupted[3] as int) * 256 + (corrupted[4] as int) != |payload|;
  } else if pos == 5 {
    assert corrupted[3..5] == lenBE;
    UInt16BERoundTrip(|payload|, corrupted, 3);
    assert corrupted[6..6 + |payload|] == payload;
    assert packetChecksum(corrupted[6..6 + |payload|]) == sum;
    assert corrupted[5] != sum;
  } else {
    assert corrupted[3..5] == lenBE;
    UInt16BERoundTrip(|payload|, corrupted, 3);
    var badPayload: SwiftArray<SwiftUInt8> := corrupted[6..6 + |payload|];
    assert |badPayload| == |payload|;
    assert badPayload[pos - 6] != payload[pos - 6];
    ChecksumSingleByteFlip(payload, badPayload, 0, pos - 6);
    assert packetChecksum(badPayload) != sum;
    assert corrupted[5] == sum;
  }
}
