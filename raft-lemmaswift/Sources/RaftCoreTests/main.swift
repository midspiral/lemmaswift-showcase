import Foundation
import RaftCore

// Simulate a 5-node Raft cluster under split-vote & adversarial packet duplication/drops.
var cluster = ClusterState.initial(size: 5)

// Nodes 0 and 1 both trigger elections concurrently in Term 1!
cluster = cluster.triggerElection(nodeIndex: 0)
cluster = cluster.triggerElection(nodeIndex: 1)

// Deliver all packets, duplicating the first one to test idempotence
cluster = cluster.duplicatePacket(at: 0)
while !cluster.network.isEmpty {
  cluster = cluster.deliverPacket(at: 0)
}

// Check Election Safety: at most one leader in Term 1!
let term1Leaders = cluster.nodes.filter { $0.role == .leader && $0.currentTerm == 1 }
precondition(term1Leaders.count <= 1, "Election safety violated!")
precondition(term1Leaders.count == 1, "Node 0 should win Term 1 when delivered first")
let leaderId = term1Leaders[0].id

// Leader proposes two commands and replicates across the cluster
cluster = cluster.proposeCommand(leaderIndex: leaderId, command: "SET x = 42")
cluster = cluster.proposeCommand(leaderIndex: leaderId, command: "SET y = café")
while !cluster.network.isEmpty {
  cluster = cluster.deliverPacket(at: 0)
}

// Every node has replicated both entries in exact order!
for node in cluster.nodes {
  precondition(node.log.count == 2, "Node \(node.id) log count mismatch: \(node.log.count)")
  precondition(node.log == cluster.nodes[leaderId].log, "Node \(node.id) log diverged")
}

// Codable round-trip
let data = try JSONEncoder().encode(cluster)
let decoded = try JSONDecoder().decode(ClusterState.self, from: data)
precondition(decoded == cluster)

print("RaftCoreTests passed! 5-node split-vote election (winner=node \(leaderId)), duplicate RPC handling, 2-entry replication, Election Safety, and Codable OK.")
