import CRDTCore
import SwiftUI

struct ContentView: View {
  @State private var store = SyncSimulatorStore()
  @State private var showingProofsSheet = false

  var body: some View {
    VStack(spacing: 0) {
      topControlBar
      Divider()
      networkMeshBar
      Divider()

      // 3 Side-by-Side Device Replicas
      HStack(spacing: 14) {
        ForEach(Replica.allCases) { replica in
          DevicePaneView(replica: replica, store: store)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
      }
      .padding(14)

      Divider()
      eventTapeFooter
    }
    .frame(minWidth: 1080, minHeight: 720)
    .sheet(isPresented: $showingProofsSheet) {
      VerifiedTheoremsSheet()
    }
  }

  private var topControlBar: some View {
    HStack(spacing: 14) {
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 8) {
          Text("CRDT Sync Lab")
            .font(.title3.weight(.bold))
          Button {
            showingProofsSheet = true
          } label: {
            Label("107 Proofs · 0 Axioms", systemImage: "checkmark.seal.fill")
              .font(.caption.weight(.semibold))
              .padding(.horizontal, 8)
              .padding(.vertical, 3)
              .background(Capsule().fill(Color.indigo.opacity(0.16)))
              .foregroundStyle(.indigo)
          }
          .buttonStyle(.plain)
          .help("Inspect machine-checked Dafny theorems")
        }
        Text("Formally Verified Strong Eventual Consistency (CRDTCore · LemmaSwift)")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Spacer()

      // Convergence Status Badge
      HStack(spacing: 8) {
        Circle()
          .fill(store.isConverged ? Color.green : Color.orange)
          .frame(width: 9, height: 9)
        Text(
          store.isConverged
            ? "CONVERGED — Bit-for-Bit Identical"
            : "DIVERGED — \(store.convergedPairsCount)/3 Pairs Match"
        )
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(store.isConverged ? .green : .orange)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .background(
        Capsule().fill(
          store.isConverged
            ? Color.green.opacity(0.14)
            : Color.orange.opacity(0.14)
        )
      )

      Spacer()

      // Scenario & Sync Controls
      Menu {
        Button("Offline 3-Device Conflict") { store.loadOfflineConflictScenario() }
        Button("Add-Wins Concurrent Tag Race") { store.loadAddWinsScenario() }
        Divider()
        Button("Clean Converged Reset") { store.resetClean() }
      } label: {
        Label("Scenarios", systemImage: "sparkles")
      }
      .menuStyle(.borderedButton)

      Button {
        store.verifyAllSixPermutations()
      } label: {
        Label("Check 6 Orders", systemImage: "arrow.triangle.2.circlepath")
      }
      .buttonStyle(.bordered)

      Button {
        store.syncAllRandomOrder()
      } label: {
        Label("Sync All (Random Order)", systemImage: "bolt.horizontal.circle.fill")
      }
      .buttonStyle(.borderedProminent)
      .tint(.indigo)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }

  private var networkMeshBar: some View {
    HStack(spacing: 12) {
      Text("NETWORK MESH")
        .font(.caption2.weight(.bold))
        .foregroundStyle(.secondary)

      ForEach(NetworkLink.allCases) { link in
        linkChip(link)
      }

      Spacer()

      if let result = store.lastSixOrderCheck {
        Text(result)
          .font(.caption.weight(.semibold).monospaced())
          .foregroundStyle(.green)
          .padding(.horizontal, 10)
          .padding(.vertical, 4)
          .background(Capsule().fill(Color.green.opacity(0.14)))
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 8)
    .background(Color(nsColor: .windowBackgroundColor).opacity(0.5))
  }

  @ViewBuilder
  private func linkChip(_ link: NetworkLink) -> some View {
    let isOnline = store.onlineLinks.contains(link)
    let textColor: Color = isOnline ? .primary : .orange
    let syncColor: Color = isOnline ? .teal : Color.secondary.opacity(0.4)
    let fillColor: Color = isOnline ? Color.teal.opacity(0.11) : Color.orange.opacity(0.12)
    let borderColor: Color = isOnline ? Color.teal.opacity(0.25) : Color.orange.opacity(0.3)
    let strokeStyle = isOnline ? StrokeStyle(lineWidth: 1) : StrokeStyle(lineWidth: 1, dash: [4, 3])

    HStack(spacing: 6) {
      Button {
        store.toggleLink(link)
      } label: {
        HStack(spacing: 5) {
          Image(systemName: isOnline ? "link" : "scissors")
            .font(.caption2.weight(.bold))
          Text(link.rawValue)
            .font(.caption.weight(.medium))
        }
        .foregroundStyle(textColor)
      }
      .buttonStyle(.plain)
      .help(isOnline ? "Click to partition link" : "Click to restore link")

      Button {
        store.syncLink(link)
      } label: {
        Image(systemName: "arrow.left.arrow.right.circle.fill")
          .font(.caption)
          .foregroundStyle(syncColor)
      }
      .buttonStyle(.plain)
      .disabled(!isOnline)
      .help("Bidirectional CRDT merge across \(link.rawValue)")
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 5)
    .background(Capsule().fill(fillColor))
    .overlay(Capsule().strokeBorder(borderColor, style: strokeStyle))
  }

  private var eventTapeFooter: some View {
    HStack(spacing: 12) {
      Text("EVENT TAPE")
        .font(.caption2.weight(.bold))
        .foregroundStyle(.secondary)
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 8) {
          ForEach(store.events.prefix(10)) { event in
            HStack(spacing: 5) {
              Text(event.badge)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(Capsule().fill(event.tint.opacity(0.2)))
                .foregroundStyle(event.tint)
              Text(event.message)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(Color.primary.opacity(0.05)))
          }
        }
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 8)
  }
}

struct VerifiedTheoremsSheet: View {
  @Environment(\.dismiss) private var dismiss

  private let theorems: [(String, String)] = [
    ("Timestamp Total Order & Join", "Irreflexive, asymmetric, transitive, trichotomous; Timestamp.join is idempotent, commutative, associative."),
    ("LWWBool & LWWRegister<V>", "Idempotent, associative, and equivocation-free commutative; compatibility preserved across merges."),
    ("GCounter & PNCounter", "Unconditionally idempotent, commutative, associative, non-negative, and monotonic per replica."),
    ("ORSet<Element> Add-Wins", "ORSetAddWinsConcurrent: concurrent add with fresh tag survives concurrent remove in either merge order."),
    ("Anti-Entropy Absorption", "SyncedLibraryMergeAbsorbs: re-delivering an already-merged replica state is a complete no-op."),
    ("3-Replica SEC Theorem", "ThreeReplicaStrongEventualConsistency: all 6 merge permutations & associative groupings of (A, B, C) are bit-for-bit equal."),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Label("Machine-Checked Dafny Proofs", systemImage: "checkmark.seal.fill")
          .font(.title3.weight(.bold))
          .foregroundStyle(.indigo)
        Spacer()
        Text("107 verified · 0 errors · 0 audit findings")
          .font(.caption.monospaced())
          .foregroundStyle(.green)
      }
      Text("Every edit, tag operation, counter increment, and merge in this app calls the exact Swift 6 functions verified in Proofs/CRDTCore/SemilatticeProofs.dfy.")
        .font(.callout)
        .foregroundStyle(.secondary)

      Divider()

      ForEach(theorems, id: \.0) { title, detail in
        VStack(alignment: .leading, spacing: 3) {
          Text(title).font(.subheadline.weight(.semibold))
          Text(detail).font(.caption).foregroundStyle(.secondary)
        }
      }

      HStack {
        Spacer()
        Button("Done") { dismiss() }
          .buttonStyle(.borderedProminent)
          .keyboardShortcut(.defaultAction)
      }
    }
    .padding(22)
    .frame(width: 520)
  }
}
