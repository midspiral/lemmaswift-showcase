// Adversarial Network & Multi-Node Cluster State Machine.
// Models arbitrary packet delivery, duplication, and loss across an N-node cluster.

//@ verify
//@ pure
//@ requires clusterSize > 0 && 0 <= nextId && nextId <= clusterSize
//@ decreases clusterSize - nextId
public func buildInitialNodes(clusterSize: Int, nextId: Int) -> [NodeState] {
  if nextId >= clusterSize {
    return []
  }
  return [NodeState.initial(id: nextId, clusterSize: clusterSize)]
    + buildInitialNodes(clusterSize: clusterSize, nextId: nextId + 1)
}

public struct ClusterState: Codable, Equatable, Hashable, Sendable {
  public let nodes: [NodeState]
  public let network: [Packet]

  public init(nodes: [NodeState], network: [Packet]) {
    self.nodes = nodes
    self.network = network
  }

  //@ contract Creates an initial ClusterState of size > 0 nodes (via buildInitialNodes) with an empty in-flight network.
  //@ verify
  //@ pure
  //@ requires size > 0
  //@ ensures \result.nodes == buildInitialNodes(clusterSize: size, nextId: 0) && \result.network.isEmpty
  public static func initial(size: Int) -> ClusterState {
    ClusterState(nodes: buildInitialNodes(clusterSize: size, nextId: 0), network: [])
  }

  //@ verify
  //@ pure
  //@ requires nodes.count > 0 && 0 <= nodeIndex && nodeIndex < nodes.count
  //@ requires nodes[nodeIndex].clusterSize == nodes.count && nodes[nodeIndex].id == nodeIndex && nodes[nodeIndex].currentTerm >= 0
  public func triggerElection(nodeIndex: Int) -> ClusterState {
    let (nextNode, emitted) = nodes[nodeIndex].startElection()
    var nextNodes = nodes
    nextNodes[nodeIndex] = nextNode
    return ClusterState(nodes: nextNodes, network: network + emitted)
  }

  //@ verify
  //@ pure
  //@ requires nodes.count > 0 && 0 <= leaderIndex && leaderIndex < nodes.count
  //@ requires nodes[leaderIndex].clusterSize == nodes.count && nodes[leaderIndex].id == leaderIndex && nodes[leaderIndex].currentTerm >= 0
  public func proposeCommand(leaderIndex: Int, command: String) -> ClusterState {
    let (nextNode, emitted) = nodes[leaderIndex].clientAppend(command: command)
    var nextNodes = nodes
    nextNodes[leaderIndex] = nextNode
    return ClusterState(nodes: nextNodes, network: network + emitted)
  }

  //@ verify
  //@ pure
  //@ requires nodes.count > 0 && 0 <= packetIndex && packetIndex < network.count
  //@ requires 0 <= network[packetIndex].to && network[packetIndex].to < nodes.count
  //@ requires nodes[network[packetIndex].to].clusterSize == nodes.count
  //@ requires nodes[network[packetIndex].to].id == network[packetIndex].to
  //@ requires nodes[network[packetIndex].to].currentTerm >= 0
  //@ requires 0 <= nodes[network[packetIndex].to].commitIndex && nodes[network[packetIndex].to].commitIndex <= nodes[network[packetIndex].to].log.count
  public func deliverPacket(at packetIndex: Int) -> ClusterState {
    let pkt = network[packetIndex]
    let (nextNode, emitted) = nodes[pkt.to].step(packet: pkt)
    var nextNodes = nodes
    nextNodes[pkt.to] = nextNode
    let before = Array(network[0..<packetIndex])
    let after = Array(network[(packetIndex + 1)..<network.count])
    return ClusterState(nodes: nextNodes, network: before + after + emitted)
  }

  // Adversarial network action: duplicate any in-flight packet.
  //@ contract Leaves nodes unchanged and appends a duplicate of network[packetIndex] to network for valid packetIndex.
  //@ verify
  //@ pure
  //@ requires 0 <= packetIndex && packetIndex < network.count
  //@ ensures \result.nodes == nodes && \result.network == network + [network[packetIndex]]
  public func duplicatePacket(at packetIndex: Int) -> ClusterState {
    ClusterState(nodes: nodes, network: network + [network[packetIndex]])
  }

  // Adversarial network action: drop any in-flight packet.
  //@ contract Leaves nodes unchanged and removes the packet at valid packetIndex from network, preserving all other packets in order.
  //@ verify
  //@ pure
  //@ requires 0 <= packetIndex && packetIndex < network.count
  //@ ensures \result.nodes == nodes && \result.network == Array(network[0..<packetIndex]) + Array(network[(packetIndex + 1)..<network.count])
  public func dropPacket(at packetIndex: Int) -> ClusterState {
    let before = Array(network[0..<packetIndex])
    let after = Array(network[(packetIndex + 1)..<network.count])
    return ClusterState(nodes: nodes, network: before + after)
  }
}
