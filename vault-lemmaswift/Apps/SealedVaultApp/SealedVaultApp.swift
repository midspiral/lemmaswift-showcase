import Foundation
import SwiftUI
import VaultCore

@main
struct SealedVaultApp: App {
  var body: some Scene {
    WindowGroup("SealedVault — Verified Envelope & Keyring Studio") {
      VaultStudioView()
        .frame(minWidth: 1040, minHeight: 680)
    }
  }
}

private enum WireSegment: String, CaseIterable {
  case magic = "Magic"
  case suite = "Suite"
  case nonce = "Nonce"
  case tag = "Adler-32 Tag"
  case length = "Varint Len"
  case cipher = "Ciphertext"

  var color: Color {
    switch self {
    case .magic: return .purple
    case .suite: return .indigo
    case .nonce: return .blue
    case .tag: return .orange
    case .length: return .cyan
    case .cipher: return .teal
    }
  }
}

private struct EnvelopePreset: Identifiable {
  let id: String
  let name: String
  let suite: CipherSuite
  let seed: UInt32
  let plaintext: String
}

private struct VaultStudioView: View {
  @State private var selectedTab = 0

  var body: some View {
    TabView(selection: $selectedTab) {
      EnvelopeLabView()
        .tabItem { Label("Envelope Lab", systemImage: "lock.shield") }
        .tag(0)

      KeyringPolicyView()
        .tabItem { Label("UUID Keyring & Policy", systemImage: "key.fill") }
        .tag(1)

      ProofOverviewView()
        .tabItem { Label("Verified Proofs", systemImage: "checkmark.seal.fill") }
        .tag(2)
    }
  }
}

// MARK: - Tab 1: Envelope Lab

private struct EnvelopeLabView: View {
  private let presets: [EnvelopePreset] = [
    EnvelopePreset(
      id: "audit",
      name: "Signed Audit Record",
      suite: .authenticated,
      seed: 0xCAFE_BABE,
      plaintext: "vault://audit/2026-12-04?status=verified&axioms=0"
    ),
    EnvelopePreset(
      id: "session",
      name: "Session Key Exchange",
      suite: .keyedMask,
      seed: 0x1337_C0DE,
      plaintext: "ephemeral-key=8F1A9C2D;epoch=42"
    ),
    EnvelopePreset(
      id: "heartbeat",
      name: "Empty Heartbeat",
      suite: .xorStream,
      seed: 0x0000_0001,
      plaintext: ""
    ),
  ]

  @State private var plaintext = "vault://audit/2026-12-04?status=verified&axioms=0"
  @State private var suite: CipherSuite = .authenticated
  @State private var seedHex = "CAFEBABE"
  @State private var nonce: UInt32 = 0x0001_2345
  @State private var cleanWire = Data()
  @State private var activeWire = Data()
  @State private var varintLength = 1
  @State private var testSlicedData = false
  @State private var hexInput = ""
  @State private var receiptId = UUID()

  private var parsedSeed: UInt32 {
    UInt32(seedHex.trimmingCharacters(in: .whitespacesAndNewlines), radix: 16) ?? 0xCAFE_BABE
  }

  private var wireForDecode: Data {
    if testSlicedData {
      var prefixed = Data([0xAA, 0xBB, 0xCC])
      prefixed.append(contentsOf: activeWire)
      return prefixed.dropFirst(3) // non-zero startIndex == 3
    }
    return activeWire
  }

  private var decodeResult: Result<OpenedEnvelope, VaultError> {
    do {
      return .success(try SealedEnvelope.open(wireForDecode, seed: parsedSeed))
    } catch {
      return .failure(error)
    }
  }

  private func segment(for index: Int) -> WireSegment {
    if index < 4 { return .magic }
    if index == 4 { return .suite }
    if index < 9 { return .nonce }
    if index < 13 { return .tag }
    if index < 13 + varintLength { return .length }
    return .cipher
  }

  private func sealCurrent() {
    let payload = Data(plaintext.utf8)
    let vl = Data.encodeVarintUInt32(UInt32(payload.count)).count
    if let sealed = try? SealedEnvelope.seal(payload: payload, suite: suite, seed: parsedSeed, nonce: nonce) {
      varintLength = vl
      cleanWire = sealed
      activeWire = sealed
      hexInput = sealed.toHexString()
    }
  }

  private func suiteLabel(_ s: CipherSuite) -> String {
    switch s {
    case .xorStream: return "xorStream (1)"
    case .keyedMask: return "keyedMask (2)"
    case .authenticated: return "authenticated (3)"
    }
  }

  private func errorDescription(_ err: VaultError) -> String {
    switch err {
    case .truncated: return "VaultError.truncated — wire shorter than required header or varint"
    case .malformedVarint: return "VaultError.malformedVarint — LEB128 varint exceeded 32 bits"
    case .badMagic: return "VaultError.badMagic — magic header is not 56 4C 54 31 ('VLT1')"
    case .unsupportedSuite: return "VaultError.unsupportedSuite — unknown CipherSuite rawValue"
    case .lengthMismatch: return "VaultError.lengthMismatch — varint length does not match remaining bytes"
    case .tagMismatch: return "VaultError.tagMismatch — seeded Adler-32 integrity check failed"
    case .keyRevoked: return "VaultError.keyRevoked"
    case .keyAlreadyExists: return "VaultError.keyAlreadyExists"
    case .keyNotFound: return "VaultError.keyNotFound"
    case .deadlineOverflow: return "VaultError.deadlineOverflow"
    case .payloadTooLarge: return "VaultError.payloadTooLarge — payload exceeds 65,536 bytes"
    case .invalidTimestamp: return "VaultError.invalidTimestamp"
    }
  }

  var body: some View {
    HStack(spacing: 0) {
      ScrollView {
        VStack(alignment: .leading, spacing: 14) {
          Text("SealedEnvelope Codec")
            .font(.title2.bold())
          Text("Foundation.Data slices · UInt32/UInt8 · LEB128 · Adler-32 · typed & untyped throws")
            .font(.caption)
            .foregroundStyle(.secondary)

          Divider()
          Text("Presets").font(.headline)
          ForEach(presets) { preset in
            Button {
              plaintext = preset.plaintext
              suite = preset.suite
              seedHex = String(format: "%08X", preset.seed)
              sealCurrent()
            } label: {
              VStack(alignment: .leading, spacing: 2) {
                Text(preset.name).font(.subheadline.weight(.semibold))
                Text(suiteLabel(preset.suite)).font(.caption2).foregroundStyle(.secondary)
              }
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding(8)
              .background(Color.accentColor.opacity(0.08))
              .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
          }

          Divider()
          Text("Seal Parameters").font(.headline)
          TextField("Plaintext", text: $plaintext)
            .textFieldStyle(.roundedBorder)
            .onChange(of: plaintext) { _, _ in sealCurrent() }

          Picker("CipherSuite", selection: $suite) {
            Text("xorStream (1)").tag(CipherSuite.xorStream)
            Text("keyedMask (2)").tag(CipherSuite.keyedMask)
            Text("authenticated (3)").tag(CipherSuite.authenticated)
          }
          .onChange(of: suite) { _, _ in sealCurrent() }

          HStack {
            Text("Seed (hex)")
              .font(.caption)
            TextField("CAFEBABE", text: $seedHex)
              .textFieldStyle(.roundedBorder)
              .font(.system(.caption, design: .monospaced))
              .onChange(of: seedHex) { _, _ in sealCurrent() }
          }

          HStack {
            Text("Nonce: \(String(format: "0x%08X", nonce))")
              .font(.system(.caption, design: .monospaced))
            Spacer()
            Button("Mint Nonce") {
              if let kr = VaultKeyring(minNonce: 0x0001_0000, maxNonce: 0xFFFF_FFFE) {
                nonce = kr.mintNonce()
                sealCurrent()
              }
            }
          }

          Divider()
          Text("Fault Injection & Slice Mode").font(.headline)
          Toggle("Decode via dropFirst(3) slice (startIndex = 3)", isOn: $testSlicedData)
            .font(.caption)
          HStack(spacing: 8) {
            Button("Truncate") {
              if !activeWire.isEmpty {
                activeWire.removeLast()
                hexInput = activeWire.toHexString()
              }
            }
            Button("Append 0xAA") {
              activeWire.append(0xAA)
              hexInput = activeWire.toHexString()
            }
            Button("Reset") {
              activeWire = cleanWire
              hexInput = cleanWire.toHexString()
            }
          }
        }
        .padding()
      }
      .frame(width: 295)
      .background(Color(nsColor: .controlBackgroundColor))

      Divider()

      VStack(alignment: .leading, spacing: 14) {
        HStack {
          Text("Wire Bytes (\(activeWire.count) B) — click any byte to flip bit 0")
            .font(.headline)
          Spacer()
          HStack(spacing: 6) {
            ForEach(WireSegment.allCases, id: \.rawValue) { seg in
              Text(seg.rawValue)
                .font(.caption2.bold())
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(seg.color.opacity(0.18))
                .foregroundStyle(seg.color)
                .clipShape(Capsule())
            }
          }
        }

        ScrollView {
          LazyVGrid(columns: Array(repeating: GridItem(.fixed(42), spacing: 6), count: 14), spacing: 6) {
            ForEach(0..<activeWire.count, id: \.self) { idx in
              let byte = activeWire[activeWire.startIndex + idx]
              let seg = segment(for: idx)
              let isTampered = idx >= cleanWire.count || cleanWire[cleanWire.startIndex + idx] != byte
              Button {
                activeWire[activeWire.startIndex + idx] ^= 0x01
                hexInput = activeWire.toHexString()
              } label: {
                VStack(spacing: 1) {
                  Text(String(format: "%02d", idx))
                    .font(.system(size: 8, design: .monospaced))
                    .foregroundStyle(.secondary)
                  Text(String(format: "%02X", byte))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                }
                .frame(width: 40, height: 38)
                .background(isTampered ? Color.red.opacity(0.24) : seg.color.opacity(0.15))
                .overlay(
                  RoundedRectangle(cornerRadius: 6)
                    .stroke(isTampered ? Color.red : seg.color.opacity(0.55), lineWidth: isTampered ? 2 : 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
              }
              .buttonStyle(.plain)
            }
          }
          .padding(4)
        }
        .frame(maxHeight: 220)

        VStack(alignment: .leading, spacing: 6) {
          HStack {
            Text("Hex Wire (`Data.toHexString()` / `Data(hexString:)`)")
              .font(.subheadline.weight(.semibold))
            Spacer()
            Button("Apply Hex") {
              if let parsed = Data(hexString: hexInput) {
                activeWire = parsed
              }
            }
            .disabled(Data(hexString: hexInput) == nil)
          }
          TextField("Hex bytes", text: $hexInput)
            .font(.system(.caption, design: .monospaced))
            .textFieldStyle(.roundedBorder)
        }

        Divider()

        HStack {
          Text("Verified Decoder Output")
            .font(.headline)
          Spacer()
          Text("input.startIndex = \(wireForDecode.startIndex) · verifyIntegrity = \(SealedEnvelope.verifyIntegrity(wireForDecode, seed: parsedSeed) ? "true" : "false")")
            .font(.system(.caption, design: .monospaced))
            .foregroundStyle(.secondary)
        }

        switch decodeResult {
        case .success(let opened):
          let receipt = EnvelopeReceipt(
            vaultId: receiptId,
            suite: opened.suite,
            nonce: opened.nonce,
            payloadCount: opened.payload.count,
            tag: opened.tag
          )
          VStack(alignment: .leading, spacing: 8) {
            Label("AUTHENTICATED & UNSEALED", systemImage: "checkmark.seal.fill")
              .font(.title3.bold())
              .foregroundStyle(.green)
            HStack(spacing: 16) {
              Text("Suite: \(suiteLabel(opened.suite))")
              Text(String(format: "Nonce: 0x%08X", opened.nonce))
              Text(String(format: "Adler-32: 0x%08X", opened.tag))
              Text("Receipt match: \(receipt.matchesTag(opened.tag) ? "OK" : "FAIL")")
            }
            .font(.system(.caption, design: .monospaced))
            Text(String(decoding: opened.payload, as: UTF8.self))
              .font(.system(.body, design: .monospaced))
              .textSelection(.enabled)
              .padding(10)
              .frame(maxWidth: .infinity, alignment: .leading)
              .background(Color.green.opacity(0.08))
              .clipShape(RoundedRectangle(cornerRadius: 8))
          }
        case .failure(let err):
          VStack(alignment: .leading, spacing: 8) {
            Label("REJECTED BY VERIFIED DECODER", systemImage: "xmark.octagon.fill")
              .font(.title3.bold())
              .foregroundStyle(.red)
            Text(errorDescription(err))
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
      if cleanWire.isEmpty {
        sealCurrent()
      }
    }
  }
}

// MARK: - Tab 2: UUID Keyring & Policy

private struct KeyringPolicyView: View {
  @State private var keyring: VaultKeyring = VaultKeyring(minNonce: 1000, maxNonce: 9_999_999)!
  @State private var orderedIds: [UUID] = []
  @State private var newLabel = "edge-signer"
  @State private var newRole: EnvelopeRole = .editor
  @State private var newTTL = "3600"
  @State private var newMaxBytes = "4096"
  @State private var statusBanner = "Enroll keys or revoke any UUID to verify permanent revocation."
  @State private var statusIsError = false
  @State private var peerA = "alice-8F1A"
  @State private var peerB = "bob-2C9E"

  private var nowTimestamp: VaultTimestamp {
    VaultTimestamp(seconds: 1_765_000_000, nanos: 0)!
  }

  private func roleName(_ r: EnvelopeRole) -> String {
    switch r {
    case .owner: return "owner"
    case .editor: return "editor"
    case .viewer: return "viewer"
    case .revoked: return "revoked"
    }
  }

  private func actionName(_ a: VaultAction) -> String {
    switch a {
    case .read: return "read"
    case .seal: return "seal"
    case .rotate: return "rotate"
    case .revoke: return "revoke"
    }
  }

  private func enrollKey(id: UUID, ttl: UInt64) {
    let maxBytes = min(max(Int(newMaxBytes) ?? 4096, 0), 65536)
    do {
      try keyring.enroll(
        id: id,
        seed: keyring.mintNonce(),
        role: newRole,
        label: newLabel.isEmpty ? "unnamed" : newLabel,
        createdAt: nowTimestamp,
        ttlSeconds: ttl,
        maxPayloadBytes: maxBytes
      )
      if !orderedIds.contains(id) {
        orderedIds.append(id)
      }
      statusBanner = "Enrolled UUID \(id.uuidString.prefix(8))… (isValid = \(keyring.isValid))"
      statusIsError = false
    } catch {
      statusBanner = "Rejected by verified enroll(): VaultError.\(error)"
      statusIsError = true
    }
  }

  var body: some View {
    VStack(spacing: 0) {
      // Top invariant metrics strip
      HStack(spacing: 20) {
        Label(keyring.isValid ? "Invariant isValid: TRUE" : "INVALID", systemImage: "checkmark.shield.fill")
          .foregroundStyle(keyring.isValid ? .green : .red)
          .font(.subheadline.bold())
        Text("Active: \(keyring.activeIds.count)")
        Text("Revoked: \(keyring.revokedIds.count)")
        Text("Active Budget: \(keyring.totalActiveBudget(ids: orderedIds, now: nowTimestamp)) B")
        Text("Disjoint: \(keyring.activeIds.isDisjoint(with: keyring.revokedIds) ? "YES" : "NO")")
        Spacer()
      }
      .font(.system(.caption, design: .monospaced))
      .padding(.horizontal)
      .padding(.vertical, 10)
      .background(Color(nsColor: .controlBackgroundColor))

      Divider()

      HStack(spacing: 0) {
        // Left: Keyring enrollment & revocation list
        VStack(alignment: .leading, spacing: 12) {
          Text("Foundation.UUID Keyring")
            .font(.headline)

          HStack {
            TextField("Label", text: $newLabel).textFieldStyle(.roundedBorder)
            Picker("Role", selection: $newRole) {
              Text("owner").tag(EnvelopeRole.owner)
              Text("editor").tag(EnvelopeRole.editor)
              Text("viewer").tag(EnvelopeRole.viewer)
            }
            .frame(width: 110)
          }

          HStack {
            Text("TTL(s)").font(.caption)
            TextField("3600", text: $newTTL).textFieldStyle(.roundedBorder).frame(width: 85)
            Text("Max B").font(.caption)
            TextField("4096", text: $newMaxBytes).textFieldStyle(.roundedBorder).frame(width: 75)
            Button("Enroll New UUID") {
              enrollKey(id: UUID(), ttl: UInt64(newTTL) ?? 3600)
            }
            .buttonStyle(.borderedProminent)
            Button("Test Overflow TTL") {
              enrollKey(id: UUID(), ttl: UInt64.max)
            }
          }

          Text(statusBanner)
            .font(.system(.caption, design: .monospaced))
            .foregroundStyle(statusIsError ? .red : .green)
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((statusIsError ? Color.red : Color.green).opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 6))

          List(orderedIds, id: \.self) { id in
            if let rec = keyring.records[id] {
              let isRevoked = keyring.revokedIds.contains(id)
              HStack {
                VStack(alignment: .leading, spacing: 2) {
                  Text("\(rec.label) [\(roleName(rec.role))]")
                    .font(.subheadline.weight(.semibold))
                    .strikethrough(isRevoked)
                  Text(id.uuidString)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(rec.maxPayloadBytes) B")
                  .font(.system(.caption, design: .monospaced))
                if isRevoked {
                  Button("Try Re-Enroll") {
                    enrollKey(id: id, ttl: 3600)
                  }
                  .tint(.orange)
                } else {
                  Button("Revoke") {
                    keyring.revoke(ids: [id])
                    statusBanner = "Revoked \(id.uuidString.prefix(8))… permanently."
                    statusIsError = false
                  }
                  .tint(.red)
                }
              }
            }
          }
          .listStyle(.bordered)
        }
        .padding()
        .frame(maxWidth: .infinity)

        Divider()

        // Right: Policy matrix & commutative fingerprint pairing
        VStack(alignment: .leading, spacing: 18) {
          Text("Role × Action Lattice (`isActionAllowed`)")
            .font(.headline)

          let roles: [EnvelopeRole] = [.owner, .editor, .viewer, .revoked]
          let actions: [VaultAction] = [.read, .seal, .rotate, .revoke]
          Grid(horizontalSpacing: 12, verticalSpacing: 8) {
            GridRow {
              Text("Role").bold()
              ForEach(actions, id: \.self) { act in
                Text(actionName(act)).bold()
              }
            }
            Divider()
            ForEach(roles, id: \.rawValue) { r in
              GridRow {
                Text(roleName(r)).font(.system(.caption, design: .monospaced))
                ForEach(actions, id: \.self) { act in
                  let ok = isActionAllowed(role: r, action: act)
                  Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle")
                    .foregroundStyle(ok ? .green : .secondary)
                }
              }
            }
          }
          .padding(12)
          .background(Color(nsColor: .controlBackgroundColor))
          .clipShape(RoundedRectangle(cornerRadius: 8))

          Divider()

          Text("Commutative Safety Fingerprint (`asciiNoCR` `<=`)")
            .font(.headline)
          HStack {
            TextField("Peer A", text: $peerA).textFieldStyle(.roundedBorder)
            TextField("Peer B", text: $peerB).textFieldStyle(.roundedBorder)
          }
          let fpAB = VaultKeyring.canonicalPairFingerprint(peerA, peerB)
          let fpBA = VaultKeyring.canonicalPairFingerprint(peerB, peerA)
          VStack(alignment: .leading, spacing: 4) {
            Text("pair(A, B) = \(fpAB)")
            Text("pair(B, A) = \(fpBA)")
            Label(fpAB == fpBA ? "Symmetric (proven for all ASCII strings)" : "Mismatch", systemImage: "equal.circle.fill")
              .foregroundStyle(.green)
          }
          .font(.system(.caption, design: .monospaced))
          .padding(10)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(Color.blue.opacity(0.08))
          .clipShape(RoundedRectangle(cornerRadius: 8))

          Spacer()
        }
        .padding()
        .frame(width: 400)
      }
    }
    .onAppear {
      if orderedIds.isEmpty {
        newLabel = "root-owner"
        newRole = .owner
        enrollKey(id: UUID(), ttl: 86_400)
        newLabel = "ci-editor"
        newRole = .editor
        enrollKey(id: UUID(), ttl: 3_600)
        newLabel = "audit-viewer"
        newRole = .viewer
        enrollKey(id: UUID(), ttl: 3_600)
      }
    }
  }
}

// MARK: - Tab 3: Verified Proofs

private struct ProofOverviewView: View {
  private let theorems: [(String, String)] = [
    ("VaultTimestampStrictTotalOrder", "Irreflexive, asymmetric, transitive, trichotomous Comparable order on (UInt64, UInt32)."),
    ("EarliestLatestCommutativeAndBounded", "min/max over VaultTimestamp are commutative and bounded."),
    ("RolePrivilegeHierarchyMonotone", "revoked ⊂ viewer ⊂ editor ⊂ owner across all VaultActions (tuple switch + fallthrough)."),
    ("CanonicalPairFingerprintCommutative", "pair(a, b) == pair(b, a) for all ASCII strings up to 1,024 chars."),
    ("RevocationIsPermanentAcrossReEnroll", "Once a Foundation.UUID is revoked, re-enrollment always fails with .keyRevoked and leaves state unchanged."),
    ("FilterActiveExactMembership", "filterActive returns exactly candidates present in activeIds."),
    ("DataXorSelfInverse", "Throwing `^` operator is self-inverse ((a ^ b) ^ b == a) even on sliced Foundation.Data."),
    ("PackReadUInt32BERoundTrip", "packUInt32BE -> readUInt32BE recovers exact UInt32 inside arbitrary sliced Data with non-zero startIndex."),
    ("Adler32SingleByteTamperDetected", "Flipping any single byte strictly changes seeded RFC 1950 Adler-32 mod 65521."),
    ("HexByteEncodeDecodeRoundTrip", "Every UInt8 encodes to 2 uppercase hex digits that ParseAsciiRadixSigned(..., 16) recovers exactly."),
  ]

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 14) {
        HStack {
          VStack(alignment: .leading, spacing: 4) {
            Text("VaultCore Formal Verification Summary")
              .font(.title2.bold())
            Text("integerModel = swiftChecked · textProfile = asciiNoCR · 0 dafny audit findings (0 axioms, 0 assumes)")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
          Spacer()
          Label("ZERO-AXIOM VERIFIED", systemImage: "checkmark.seal.fill")
            .font(.subheadline.bold())
            .foregroundStyle(.green)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.green.opacity(0.12))
            .clipShape(Capsule())
        }

        Divider()

        ForEach(theorems, id: \.0) { name, detail in
          HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
              .foregroundStyle(.green)
              .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
              Text(name)
                .font(.system(.subheadline, design: .monospaced).bold())
              Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
          }
          .padding(10)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(Color(nsColor: .controlBackgroundColor))
          .clipShape(RoundedRectangle(cornerRadius: 8))
        }
      }
      .padding(20)
    }
  }
}
