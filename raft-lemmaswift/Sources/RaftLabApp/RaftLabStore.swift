import Foundation
import RaftCore
import SwiftUI

@MainActor
@Observable
final class RaftLabStore {
  var cluster: ClusterState = ClusterState.initial(size: 5)
  var commandDraft: String = "SET balance = 100"
  var stepCount: Int = 0
  var lastEvent: String = "5-node cluster initialized at Term 0"

  init() {
    loadSplitVoteDemo()
  }

  var electionSafetyHolds: Bool {
    var leadersByTerm: [Int: Int] = [:]
    for node in cluster.nodes where node.role == .leader {
      if let existing = leadersByTerm[node.currentTerm], existing != node.id {
        return false
      }
      leadersByTerm[node.currentTerm] = node.id
    }
    return true
  }

  var activeLeader: NodeState? {
    cluster.nodes.filter { $0.role == .leader }.max { $0.currentTerm < $1.currentTerm }
  }

  func triggerElection(on nodeId: Int) {
    cluster = cluster.triggerElection(nodeIndex: nodeId)
    stepCount += 1
    let term = cluster.nodes[nodeId].currentTerm
    lastEvent = "Node \(nodeId) started election for Term \(term) (broadcast RequestVote)"
  }

  func propose(on leaderId: Int) {
    let trimmed = commandDraft.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    cluster = cluster.proposeCommand(leaderIndex: leaderId, command: trimmed)
    stepCount += 1
    lastEvent = "Leader Node \(leaderId) appended \"\(trimmed)\" & broadcast AppendEntries"
    commandDraft = "SET step = \(stepCount + 1)"
  }

  func deliver(at index: Int) {
    guard index >= 0 && index < cluster.network.count else { return }
    let pkt = cluster.network[index]
    cluster = cluster.deliverPacket(at: index)
    stepCount += 1
    lastEvent = "Delivered \(pkt.shortLabel) (\(pkt.from) → \(pkt.to))"
  }

  func duplicate(at index: Int) {
    guard index >= 0 && index < cluster.network.count else { return }
    let pkt = cluster.network[index]
    cluster = cluster.duplicatePacket(at: index)
    stepCount += 1
    lastEvent = "Adversary DUPLICATED \(pkt.shortLabel) (\(pkt.from) → \(pkt.to))"
  }

  func drop(at index: Int) {
    guard index >= 0 && index < cluster.network.count else { return }
    let pkt = cluster.network[index]
    cluster = cluster.dropPacket(at: index)
    stepCount += 1
    lastEvent = "Adversary DROPPED \(pkt.shortLabel) (\(pkt.from) → \(pkt.to))"
  }

  func deliverRandomPacket() {
    guard !cluster.network.isEmpty else { return }
    let idx = Int.random(in: 0..<cluster.network.count)
    deliver(at: idx)
  }

  func deliverAll() {
    var safety = 0
    while !cluster.network.isEmpty && safety < 200 {
      cluster = cluster.deliverPacket(at: 0)
      stepCount += 1
      safety += 1
    }
    lastEvent = "Drained network queue (\(safety) packets delivered)"
  }

  func loadSplitVoteDemo() {
    var c = ClusterState.initial(size: 5)
    c = c.triggerElection(nodeIndex: 0)
    c = c.triggerElection(nodeIndex: 2)
    cluster = c
    stepCount = 2
    lastEvent = "Split-vote race staged: Node 0 and Node 2 both competing in Term 1!"
  }

  func resetCluster() {
    cluster = ClusterState.initial(size: 5)
    stepCount = 0
    lastEvent = "Reset 5-node cluster to Term 0"
  }
}

extension Packet {
  var shortLabel: String {
    switch rpc {
    case .requestVote(let term, _, _, _):
      return "RequestVote(t=\(term))"
    case .requestVoteReply(let term, _, let granted):
      return "VoteReply(t=\(term), \(granted ? "YES" : "NO"))"
    case .appendEntries(let term, _, let prev, _, let entry, _):
      if let e = entry {
        return "Append(t=\(term), prev=\(prev), \"\(e.command)\")"
      }
      return "Heartbeat(t=\(term))"
    case .appendEntriesReply(let term, _, let match, let ok):
      return "AppendReply(t=\(term), match=\(match), \(ok ? "OK" : "ERR"))"
    }
  }

  var badgeColor: Color {
    switch rpc {
    case .requestVote: return .orange
    case .requestVoteReply(_, _, let granted): return granted ? .green : .red
    case .appendEntries: return .indigo
    case .appendEntriesReply(_, _, _, let ok): return ok ? .teal : .red
    }
  }
}
