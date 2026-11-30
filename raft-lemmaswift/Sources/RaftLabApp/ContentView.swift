import RaftCore
import SwiftUI

struct ContentView: View {
  @State private var store = RaftLabStore()
  @State private var showingProofs = false

  var body: some View {
    VStack(spacing: 0) {
      topHeader
      Divider()
      HSplitView {
        nodesPane
          .frame(minWidth: 640)
        networkPane
          .frame(minWidth: 360, idealWidth: 410, maxWidth: 480)
      }
      Divider()
      footerBar
    }
    .frame(minWidth: 1080, minHeight: 720)
    .sheet(isPresented: $showingProofs) {
      RaftProofsSheet()
    }
  }

  private var topHeader: some View {
    HStack(spacing: 14) {
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 8) {
          Text("Raft Consensus Lab")
            .font(.title3.weight(.bold))
          Button {
            showingProofs = true
          } label: {
            Label("81 Proofs · 0 Axioms", systemImage: "checkmark.seal.fill")
              .font(.caption.weight(.semibold))
              .padding(.horizontal, 8)
              .padding(.vertical, 3)
              .background(Capsule().fill(Color.indigo.opacity(0.16)))
              .foregroundStyle(.indigo)
          }
          .buttonStyle(.plain)
        }
        Text("Formally Verified Election Safety & Adversarial Network Simulator (RaftCore · LemmaSwift)")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Spacer()

      let safeColor: Color = store.electionSafetyHolds ? .green : .red
      HStack(spacing: 6) {
        Circle().fill(safeColor).frame(width: 8, height: 8)
        Text(store.electionSafetyHolds ? "ELECTION SAFETY ✓ (≤ 1 Leader/Term)" : "VIOLATION")
          .font(.caption.weight(.bold).monospaced())
          .foregroundStyle(safeColor)
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 5)
      .background(Capsule().fill(safeColor.opacity(0.14)))

      Button("Split-Vote Race") { store.loadSplitVoteDemo() }
        .buttonStyle(.bordered)
      Button("Deliver All") { store.deliverAll() }
        .buttonStyle(.borderedProminent)
        .tint(.indigo)
        .disabled(store.cluster.network.isEmpty)
      Button("Reset") { store.resetCluster() }
        .buttonStyle(.bordered)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }

  private var nodesPane: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 14) {
        if let leader = store.activeLeader {
          HStack(spacing: 10) {
            Image(systemName: "crown.fill").foregroundStyle(.green)
            Text("Leader Node \(leader.id) (Term \(leader.currentTerm))")
              .font(.subheadline.weight(.semibold))
            TextField("Command to replicate", text: $store.commandDraft)
              .textFieldStyle(.roundedBorder)
            Button("Propose") {
              store.propose(on: leader.id)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
          }
          .padding(12)
          .background(RoundedRectangle(cornerRadius: 12).fill(Color.green.opacity(0.1)))
          .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.green.opacity(0.35)))
        }

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 270), spacing: 12)], spacing: 12) {
          ForEach(store.cluster.nodes, id: \.id) { node in
            nodeCard(node)
          }
        }
      }
      .padding(14)
    }
  }

  private func nodeCard(_ node: NodeState) -> some View {
    let roleColor: Color = switch node.role {
    case .leader: .green
    case .candidate: .orange
    case .follower: .secondary
    }
    let roleIcon: String = switch node.role {
    case .leader: "crown.fill"
    case .candidate: "megaphone.fill"
    case .follower: "server.rack"
    }

    return VStack(alignment: .leading, spacing: 8) {
      HStack {
        Label("Node \(node.id)", systemImage: roleIcon)
          .font(.headline)
          .foregroundStyle(node.role == .follower ? Color.primary : roleColor)
        Spacer()
        Text(node.role.rawValue.uppercased())
          .font(.caption2.weight(.bold).monospaced())
          .padding(.horizontal, 7)
          .padding(.vertical, 2)
          .background(Capsule().fill(roleColor.opacity(0.18)))
          .foregroundStyle(roleColor)
      }

      HStack(spacing: 12) {
        Text("Term \(node.currentTerm)")
          .font(.caption.weight(.semibold).monospaced())
        Text("VotedFor: \(node.votedFor.map { "N\($0)" } ?? "—")")
          .font(.caption.monospaced())
          .foregroundStyle(.secondary)
        Spacer()
        Text("Votes: \(node.votesGranted.count)/\(node.quorumSize)")
          .font(.caption.monospaced())
          .foregroundStyle(node.votesGranted.count >= node.quorumSize ? Color.green : Color.secondary)
      }

      Divider()

      VStack(alignment: .leading, spacing: 4) {
        Text("LOG (\(node.log.count) entries)")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)
        if node.log.isEmpty {
          Text("empty").font(.caption2.monospaced()).foregroundStyle(.tertiary)
        } else {
          ForEach(Array(node.log.enumerated()), id: \.offset) { idx, entry in
            Text("#\(idx + 1) [t=\(entry.term)] \(entry.command)")
              .font(.caption2.monospaced())
              .padding(.horizontal, 6)
              .padding(.vertical, 2)
              .background(RoundedRectangle(cornerRadius: 5).fill(Color.indigo.opacity(0.1)))
          }
        }
      }

      HStack {
        Button {
          store.triggerElection(on: node.id)
        } label: {
          Label("Start Election", systemImage: "bolt.fill")
            .font(.caption)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        Spacer()
      }
      .padding(.top, 2)
    }
    .padding(12)
    .background(RoundedRectangle(cornerRadius: 14).fill(Color(nsColor: .controlBackgroundColor).opacity(0.6)))
    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(roleColor.opacity(node.role == .follower ? 0.15 : 0.55), lineWidth: node.role == .leader ? 1.8 : 1))
  }

  private var networkPane: some View {
    VStack(spacing: 0) {
      HStack {
        Text("ADVERSARIAL NETWORK (\(store.cluster.network.count))")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.secondary)
        Spacer()
        Button("Deliver Random") { store.deliverRandomPacket() }
          .buttonStyle(.bordered)
          .controlSize(.mini)
          .disabled(store.cluster.network.isEmpty)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 8)
      .background(Color(nsColor: .windowBackgroundColor).opacity(0.5))

      Divider()

      if store.cluster.network.isEmpty {
        ContentUnavailableView(
          "Network Idle",
          systemImage: "network",
          description: Text("Trigger an election or propose a command to emit RPCs.")
        )
      } else {
        ScrollView {
          LazyVStack(spacing: 8) {
            ForEach(Array(store.cluster.network.enumerated()), id: \.offset) { idx, pkt in
              HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                  Text("N\(pkt.from) → N\(pkt.to)")
                    .font(.caption2.weight(.bold).monospaced())
                    .foregroundStyle(pkt.badgeColor)
                  Text(pkt.shortLabel)
                    .font(.caption.monospaced())
                    .lineLimit(2)
                }
                Spacer()
                Button("Deliver") { store.deliver(at: idx) }
                  .buttonStyle(.borderedProminent)
                  .tint(.teal)
                  .controlSize(.mini)
                Button("Dup") { store.duplicate(at: idx) }
                  .buttonStyle(.bordered)
                  .controlSize(.mini)
                Button("Drop") { store.drop(at: idx) }
                  .buttonStyle(.bordered)
                  .tint(.red)
                  .controlSize(.mini)
              }
              .padding(8)
              .background(RoundedRectangle(cornerRadius: 9).fill(Color(nsColor: .textBackgroundColor).opacity(0.75)))
              .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(pkt.badgeColor.opacity(0.25)))
            }
          }
          .padding(10)
        }
      }
    }
  }

  private var footerBar: some View {
    HStack {
      Image(systemName: "waveform.path.ecg").foregroundStyle(.secondary)
      Text(store.lastEvent).font(.caption.monospaced()).foregroundStyle(.secondary)
      Spacer()
      Text("Steps: \(store.stepCount)").font(.caption.monospaced()).foregroundStyle(.secondary)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 8)
  }
}

struct RaftProofsSheet: View {
  @Environment(\.dismiss) private var dismiss

  private let items: [(String, String)] = [
    ("Quorum Intersection", "QuorumIntersection: any two strict-majority subsets of {0..n-1} share at least one common voter (Pigeonhole Principle)."),
    ("Inductive Cluster Invariant", "Preserved by Initial, TriggerElection, ProposeCommand, DeliverPacket, DuplicatePacket, and DropPacket."),
    ("Election Safety", "ElectionSafety: for every reachable state of any size n >= 1, at most ONE node can be leader in any term."),
    ("Term Monotonicity", "Every node's currentTerm never decreases across any cluster transition."),
    ("Leader Append-Only", "A leader never truncates or overwrites its own log while remaining leader in its term."),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Label("Machine-Checked Raft Safety Proofs", systemImage: "checkmark.seal.fill")
          .font(.title3.weight(.bold))
          .foregroundStyle(.indigo)
        Spacer()
        Text("81 verified · 0 errors · 0 audit findings")
          .font(.caption.monospaced())
          .foregroundStyle(.green)
      }
      Divider()
      ForEach(items, id: \.0) { title, detail in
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
    .frame(width: 540)
  }
}
