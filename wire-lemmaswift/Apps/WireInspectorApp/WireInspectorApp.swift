import SwiftUI
import WireCore

@main
struct WireInspectorApp: App {
  var body: some Scene {
    WindowGroup("WireCore — Verified Binary Packet Inspector") {
      InspectorView()
        .frame(minWidth: 920, minHeight: 620)
    }
  }
}

enum ByteRegion: String {
  case magic = "Magic"
  case version = "Version"
  case length = "Length"
  case checksum = "Checksum"
  case payload = "Payload"

  var color: Color {
    switch self {
    case .magic: return .purple
    case .version: return .indigo
    case .length: return .blue
    case .checksum: return .orange
    case .payload: return .teal
    }
  }
}

struct PresetPacket: Identifiable {
  let id: String
  let title: String
  let subtitle: String
  let frame: WireFrame
}

struct InspectorView: View {
  private let presets: [PresetPacket] = [
    PresetPacket(
      id: "telemetry",
      title: "Sensor Telemetry",
      subtitle: "pair(flag(true), uint16(4242))",
      frame: .pair(.flag(true), .uint16(4242))
    ),
    PresetPacket(
      id: "payload",
      title: "Signed Payload",
      subtitle: "pair(bytes([DE AD BE EF]), uint16(512))",
      frame: .pair(.bytes([0xDE, 0xAD, 0xBE, 0xEF]), .uint16(512))
    ),
    PresetPacket(
      id: "nested",
      title: "Nested Frame Tree",
      subtitle: "pair(pair(bytes, flag), pair(uint16, bytes))",
      frame: .pair(
        .pair(.bytes([0x01, 0x02, 0x03]), .flag(false)),
        .pair(.uint16(65535), .bytes([0x4C, 0x53, 0xFF]))
      )
    ),
  ]

  @State private var selectedPresetID = "nested"
  @State private var rawBytes: [UInt8] = []
  @State private var cleanBytes: [UInt8] = []
  @State private var selectedByteIndex: Int? = nil

  private var decodedResult: Result<WirePacket, WireError> {
    do {
      return .success(try decodePacket(rawBytes, fuel: 16))
    } catch {
      return .failure(error)
    }
  }

  private func region(for index: Int) -> ByteRegion {
    switch index {
    case 0, 1: return .magic
    case 2: return .version
    case 3, 4: return .length
    case 5: return .checksum
    default: return .payload
    }
  }

  private func loadPreset(_ preset: PresetPacket) {
    selectedPresetID = preset.id
    if let encoded = try? encodePacket(preset.frame, fuel: 16) {
      cleanBytes = encoded
      rawBytes = encoded
      selectedByteIndex = nil
    }
  }

  private func describeFrame(_ frame: WireFrame) -> String {
    switch frame {
    case .flag(let b): return "flag(\(b))"
    case .uint16(let n): return "uint16(\(n))"
    case .bytes(let bs):
      let hex = bs.map { String(format: "%02X", $0) }.joined(separator: " ")
      return "bytes([\(hex)])"
    case .pair(let l, let r): return "pair(\(describeFrame(l)), \(describeFrame(r)))"
    }
  }

  private func describeError(_ err: WireError) -> String {
    switch err {
    case .truncated: return "WireError.truncated — packet ended before required bytes"
    case .invalidTag(let t): return String(format: "WireError.invalidTag(0x%02X)", t)
    case .invalidBoolByte(let b): return String(format: "WireError.invalidBoolByte(0x%02X)", b)
    case .invalidMagic: return "WireError.invalidMagic — header is not 4C 53 ('LS')"
    case .unsupportedVersion(let v): return String(format: "WireError.unsupportedVersion(0x%02X)", v)
    case .checksumMismatch(let exp, let act):
      return String(format: "WireError.checksumMismatch(expected: 0x%02X, actual: 0x%02X)", exp, act)
    case .trailingBytes(let n): return "WireError.trailingBytes(\(n))"
    case .payloadTooLarge(let n): return "WireError.payloadTooLarge(\(n))"
    case .valueOutOfRange(let n): return "WireError.valueOutOfRange(\(n))"
    case .nestingTooDeep: return "WireError.nestingTooDeep"
    }
  }

  var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 14) {
        Text("Verified WireCore")
          .font(.title2.bold())
        Text("Swift 6 typed throws(WireError) + UInt8 under swiftChecked")
          .font(.caption)
          .foregroundStyle(.secondary)

        Divider()
        Text("Presets").font(.headline)
        ForEach(presets) { preset in
          Button {
            loadPreset(preset)
          } label: {
            VStack(alignment: .leading, spacing: 3) {
              Text(preset.title).font(.subheadline.weight(.semibold))
              Text(preset.subtitle).font(.caption2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(selectedPresetID == preset.id ? Color.accentColor.opacity(0.16) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 8))
          }
          .buttonStyle(.plain)
        }

        Divider()
        Text("Fault Injection").font(.headline)
        HStack(spacing: 8) {
          Button("Truncate Last") {
            if !rawBytes.isEmpty { rawBytes.removeLast() }
          }
          Button("Append Garbage") {
            rawBytes.append(0xAA)
          }
        }
        Button("Reset Clean Packet") {
          rawBytes = cleanBytes
          selectedByteIndex = nil
        }

        Spacer()
        VStack(alignment: .leading, spacing: 4) {
          Label("Round-trip proven", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("Single-byte flip detected", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("Zero buffer overruns", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
          Label("0 axioms · swiftChecked", systemImage: "lock.shield.fill").foregroundStyle(.blue)
        }
        .font(.caption)
      }
      .padding()
      .frame(width: 260)
      .background(Color(nsColor: .controlBackgroundColor))

      Divider()

      VStack(alignment: .leading, spacing: 16) {
        HStack {
          Text("Wire Bytes (\(rawBytes.count) bytes) — click any byte to corrupt +1")
            .font(.headline)
          Spacer()
          HStack(spacing: 8) {
            ForEach([ByteRegion.magic, .version, .length, .checksum, .payload], id: \.rawValue) { r in
              Text(r.rawValue)
                .font(.caption2.bold())
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(r.color.opacity(0.2))
                .foregroundStyle(r.color)
                .clipShape(Capsule())
            }
          }
        }

        ScrollView {
          LazyVGrid(columns: Array(repeating: GridItem(.fixed(44), spacing: 6), count: 12), spacing: 8) {
            ForEach(Array(rawBytes.enumerated()), id: \.offset) { idx, byte in
              let reg = region(for: idx)
              let isMutated = idx >= cleanBytes.count || cleanBytes[idx] != byte
              Button {
                rawBytes[idx] = UInt8((Int(rawBytes[idx]) + 1) % 256)
                selectedByteIndex = idx
              } label: {
                VStack(spacing: 2) {
                  Text(String(format: "%02d", idx))
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.secondary)
                  Text(String(format: "%02X", byte))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                }
                .frame(width: 42, height: 42)
                .background(isMutated ? Color.red.opacity(0.25) : reg.color.opacity(0.16))
                .overlay(
                  RoundedRectangle(cornerRadius: 6)
                    .stroke(isMutated ? Color.red : reg.color.opacity(0.6), lineWidth: isMutated ? 2 : 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
              }
              .buttonStyle(.plain)
            }
          }
          .padding(4)
        }
        .frame(maxHeight: 240)

        Divider()

        Text("Verified Parser Output (`decodePacket`)")
          .font(.headline)

        switch decodedResult {
        case .success(let packet):
          VStack(alignment: .leading, spacing: 8) {
            Label("VALID PACKET (v\(packet.version))", systemImage: "checkmark.circle.fill")
              .font(.title3.bold())
              .foregroundStyle(.green)
            Text(describeFrame(packet.frame))
              .font(.system(.body, design: .monospaced))
              .textSelection(.enabled)
              .padding(10)
              .frame(maxWidth: .infinity, alignment: .leading)
              .background(Color.green.opacity(0.08))
              .clipShape(RoundedRectangle(cornerRadius: 8))
          }
        case .failure(let err):
          VStack(alignment: .leading, spacing: 8) {
            Label("REJECTED BY VERIFIED PARSER", systemImage: "xmark.octagon.fill")
              .font(.title3.bold())
              .foregroundStyle(.red)
            Text(describeError(err))
              .font(.system(.body, design: .monospaced))
              .textSelection(.enabled)
              .padding(10)
              .frame(maxWidth: .infinity, alignment: .leading)
              .background(Color.red.opacity(0.08))
              .clipShape(RoundedRectangle(cornerRadius: 8))
          }
        }

        Spacer()
      }
      .padding()
    }
    .onAppear {
      if rawBytes.isEmpty, let first = presets.last {
        loadPreset(first)
      }
    }
  }
}
