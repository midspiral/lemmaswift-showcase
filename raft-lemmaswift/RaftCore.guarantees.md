# Guarantees: RaftCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **13** verified contracts: 13 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `ClusterState.initial` | Creates an initial ClusterState of size > 0 nodes (via buildInitialNodes) with an empty in-flight network. | ✅ confirmed |
| `ClusterState.duplicatePacket` | Leaves nodes unchanged and appends a duplicate of network[packetIndex] to network for valid packetIndex. | ✅ confirmed |
| `ClusterState.dropPacket` | Leaves nodes unchanged and removes the packet at valid packetIndex from network, preserving all other packets in order. | ✅ confirmed |
| `NodeState.startElection` | Increments currentTerm by 1, votes for self (votedFor == id, votesGranted == [id]), becomes .leader if 1 >= quorumSize or .candidate otherwise, preserves id/clusterSize/log/commitIndex, and broadcasts a RequestVote RPC to peers via broadcastPackets. | ✅ confirmed |
| `NodeState.handleRequestVoteReply` | Handles a RequestVoteReply without emitting packets and preserving id/clusterSize/log/commitIndex: steps down to .follower with cleared votes on term > currentTerm; ignores stale terms, non-candidate state, ungranted replies, or out-of-range voterId; otherwise adds voterId to votesGranted and promotes to .leader iff votesGranted.count >= quorumSize. | ✅ confirmed |
| `NodeState.clientAppend` | Leaves non-leaders unchanged with no emitted packets; for a .leader, appends LogEntry(term: currentTerm, command: command) to log while preserving id/clusterSize/currentTerm/votedFor/role/votesGranted/commitIndex and broadcasts AppendEntries via broadcastPackets. | ✅ confirmed |
| `NodeState.handleAppendEntriesReply` | Emits no packets: steps down to .follower at term with cleared votedFor and votesGranted (preserving id/clusterSize/log/commitIndex) when term > currentTerm, and returns self unchanged when term <= currentTerm. | ✅ confirmed |
| `NodeState.initial` | Creates an initial follower NodeState with the given id and clusterSize > 0, currentTerm 0, nil votedFor, empty votesGranted and log, and commitIndex 0. | ✅ confirmed |
| `NodeState.quorumSize` | Returns the strict-majority quorum size (clusterSize / 2) + 1 for clusterSize > 0, guaranteed positive and strictly greater than clusterSize / 2. | ✅ confirmed |
| `NodeState.lastLogIndex` | Returns the 1-based index of the last log entry (log.count, or 0 when log is empty). | ✅ confirmed |
| `NodeState.lastLogTerm` | Returns the term of the last log entry, or 0 when log is empty. | ✅ confirmed |
| `NodeState.logTerm` | Returns the term of the 1-based log entry at index (0 <= index <= log.count), or 0 when index == 0. | ✅ confirmed |
| `NodeState.isLogUpToDate` | Returns true if and only if the candidate's log is at least as up-to-date as this node's log (strictly higher lastLogTerm, or equal lastLogTerm with candidateLastIndex >= lastLogIndex). | ✅ confirmed |

## Confirmed Guarantees

**Creates an initial ClusterState of size > 0 nodes (via buildInitialNodes) with an empty in-flight network.** — `ClusterState.initial`
```swift
public static func initial(size: Int) -> ClusterState
  requires size > 0
  ensures \result.nodes == buildInitialNodes(clusterSize: size, nextId: 0) && \result.network.isEmpty
```
- Back-translation: For any positive size, the returned cluster state has nodes equal to buildInitialNodes(clusterSize: size, nextId: 0) and an empty network. The contract does not itself say how many nodes there are or what state each is in; that depends on buildInitialNodes, whose behaviour is not given here.

**Leaves nodes unchanged and appends a duplicate of network[packetIndex] to network for valid packetIndex.** — `ClusterState.duplicatePacket`
```swift
public func duplicatePacket(at packetIndex: Int) -> ClusterState
  requires 0 <= packetIndex && packetIndex < network.count
  ensures \result.nodes == nodes && \result.network == network + [network[packetIndex]]
```
- Back-translation: Given a valid packet index, the resulting state has the same nodes, and its network is the old network with a copy of the packet at that index appended to the end.

**Leaves nodes unchanged and removes the packet at valid packetIndex from network, preserving all other packets in order.** — `ClusterState.dropPacket`
```swift
public func dropPacket(at packetIndex: Int) -> ClusterState
  requires 0 <= packetIndex && packetIndex < network.count
  ensures \result.nodes == nodes && \result.network == Array(network[0..<packetIndex]) + Array(network[(packetIndex + 1)..<network.count])
```
- Back-translation: Given a valid packet index, the resulting state has the same nodes, and its network is the old network with only the packet at that position removed. The other packets keep their order.

**Increments currentTerm by 1, votes for self (votedFor == id, votesGranted == [id]), becomes .leader if 1 >= quorumSize or .candidate otherwise, preserves id/clusterSize/log/commitIndex, and broadcasts a RequestVote RPC to peers via broadcastPackets.** — `NodeState.startElection`
```swift
public func startElection() -> (NodeState, [Packet])
  requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  ensures \result.0.id == id && \result.0.clusterSize == clusterSize && \result.0.currentTerm == currentTerm + 1 && \result.0.votedFor == id && \result.0.votesGranted == [id] && \result.0.role == (1 >= quorumSize ? .leader : .candidate) && \result.0.log == log && \result.0.commitIndex == commitIndex
  ensures \result.1 == broadcastPackets(from: id, clusterSize: clusterSize, peer: 0, rpc: .requestVote(term: currentTerm + 1, candidateId: id, lastLogIndex: lastLogIndex, lastLogTerm: lastLogTerm))
```
- Back-translation: When a node with a valid ID and non-negative term starts an election, the new node state has its term increased by 1, has voted for itself, and has exactly its own ID in votesGranted. It becomes leader if 1 >= quorumSize and candidate otherwise. Its ID, cluster size, log and commit index are unchanged. The returned packets are exactly those from broadcastPackets, starting at peer 0, carrying a requestVote with the new term, the node's ID and its last log index and term. The contract does not depend on the node's previous role, so it applies even to a current leader. It does not itself say which peers receive packets; that depends on broadcastPackets.

**Handles a RequestVoteReply without emitting packets and preserving id/clusterSize/log/commitIndex: steps down to .follower with cleared votes on term > currentTerm; ignores stale terms, non-candidate state, ungranted replies, or out-of-range voterId; otherwise adds voterId to votesGranted and promotes to .leader iff votesGranted.count >= quorumSize.** — `NodeState.handleRequestVoteReply`
```swift
public func handleRequestVoteReply(
    term: Int,
    voterId: Int,
    granted: Bool
  ) -> (NodeState, [Packet])
  requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  ensures \result.1.isEmpty && \result.0.id == id && \result.0.clusterSize == clusterSize && \result.0.log == log && \result.0.commitIndex == commitIndex && \result.0.currentTerm >= currentTerm
  ensures term > currentTerm ==> (\result.0.currentTerm == term && \result.0.role == .follower && \result.0.votedFor == nil && \result.0.votesGranted.isEmpty)
  ensures (term < currentTerm || (term == currentTerm && (role != .candidate || !granted || voterId < 0 || voterId >= clusterSize))) ==> \result.0 == self
  ensures (term == currentTerm && role == .candidate && granted && 0 <= voterId && voterId < clusterSize) ==> (\result.0.currentTerm == currentTerm && \result.0.votedFor == votedFor && \result.0.votesGranted == votesGranted.union([voterId]) && \result.0.role == (votesGranted.union([voterId]).count >= quorumSize ? .leader : .candidate))
```
- Back-translation: Handling a vote reply never sends packets, never changes the node's ID, cluster size, log or commit index, and never decreases its term. If the reply's term is higher than the node's, the node adopts that term, becomes a follower, clears votedFor and empties votesGranted, whatever the value of granted or voterId. If the reply's term is lower, or equal but the node is not a candidate, the vote is not granted, or voterId is outside [0, clusterSize), the state is completely unchanged. If the term is equal, the node is a candidate, the vote is granted and voterId is in range, then term and votedFor are unchanged, voterId is unioned into votesGranted, and the role becomes leader if the resulting count is at least quorumSize, otherwise it stays candidate. These three cases cover all inputs. Nothing requires voterId to differ from the node's own ID.

**Leaves non-leaders unchanged with no emitted packets; for a .leader, appends LogEntry(term: currentTerm, command: command) to log while preserving id/clusterSize/currentTerm/votedFor/role/votesGranted/commitIndex and broadcasts AppendEntries via broadcastPackets.** — `NodeState.clientAppend`
```swift
public func clientAppend(command: String) -> (NodeState, [Packet])
  requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  ensures role != .leader ==> (\result.0 == self && \result.1.isEmpty)
  ensures role == .leader ==> (\result.0.id == id && \result.0.clusterSize == clusterSize && \result.0.currentTerm == currentTerm && \result.0.votedFor == votedFor && \result.0.role == .leader && \result.0.votesGranted == votesGranted && \result.0.commitIndex == commitIndex && \result.0.log == log + [LogEntry(term: currentTerm, command: command)] && \result.1 == broadcastPackets(from: id, clusterSize: clusterSize, peer: 0, rpc: .appendEntries(term: currentTerm, leaderId: id, prevLogIndex: lastLogIndex, prevLogTerm: lastLogTerm, entry: LogEntry(term: currentTerm, command: command), leaderCommit: commitIndex)))
```
- Back-translation: If the node is not the leader, a client append changes nothing and sends nothing. If it is the leader, it appends one entry (current term, command) to its log and keeps its ID, cluster size, term, votedFor, votesGranted, commit index and leader role. It returns the broadcastPackets result, starting at peer 0, for an appendEntries carrying the current term, its ID, the previous log's last index and term (from before the append), the new entry and its commit index. Which peers receive packets depends on broadcastPackets. The commit index does not advance here, even if the cluster has one node.

**Emits no packets: steps down to .follower at term with cleared votedFor and votesGranted (preserving id/clusterSize/log/commitIndex) when term > currentTerm, and returns self unchanged when term <= currentTerm.** — `NodeState.handleAppendEntriesReply`
```swift
public func handleAppendEntriesReply(term: Int) -> (NodeState, [Packet])
  requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  ensures \result.1.isEmpty
  ensures term > currentTerm ==> (\result.0.id == id && \result.0.clusterSize == clusterSize && \result.0.currentTerm == term && \result.0.votedFor == nil && \result.0.role == .follower && \result.0.votesGranted.isEmpty && \result.0.log == log && \result.0.commitIndex == commitIndex)
  ensures term <= currentTerm ==> \result.0 == self
```
- Back-translation: Handling an append-entries reply never sends packets. If the reply's term is higher than the node's, the node adopts it, becomes a follower, clears votedFor and votesGranted, and keeps its ID, cluster size, log and commit index. Otherwise the state is completely unchanged, even for a leader. So this function never advances the commit index or records replication progress; its only input is the term.

**Creates an initial follower NodeState with the given id and clusterSize > 0, currentTerm 0, nil votedFor, empty votesGranted and log, and commitIndex 0.** — `NodeState.initial`
```swift
public static func initial(id: Int, clusterSize: Int) -> NodeState
  requires clusterSize > 0 && 0 <= id && id < clusterSize
  ensures \result.id == id && \result.clusterSize == clusterSize && \result.currentTerm == 0 && \result.votedFor == nil && \result.role == .follower && \result.votesGranted.isEmpty && \result.log.isEmpty && \result.commitIndex == 0
```
- Back-translation: For a positive cluster size and an in-range ID, the initial node has that ID and cluster size, term 0, no vote, follower role, no granted votes, an empty log and commit index 0.

**Returns the strict-majority quorum size (clusterSize / 2) + 1 for clusterSize > 0, guaranteed positive and strictly greater than clusterSize / 2.** — `NodeState.quorumSize`
```swift
public var quorumSize: Int
  requires clusterSize > 0
  ensures \result == (clusterSize / 2) + 1 && \result > 0 && \result * 2 > clusterSize
```
- Back-translation: For a positive cluster size, quorumSize equals clusterSize divided by 2 (integer division) plus 1. It is positive, and twice it exceeds the cluster size, so it is a strict majority. The last two facts follow arithmetically from the formula and the precondition. The contract does not itself state that two quorums intersect.

**Returns the 1-based index of the last log entry (log.count, or 0 when log is empty).** — `NodeState.lastLogIndex`
```swift
public var lastLogIndex: Int
  ensures \result == log.count
```
- Back-translation: lastLogIndex equals the number of entries in the log, so it is 0 for an empty log. This is a definitional equation.

**Returns the term of the last log entry, or 0 when log is empty.** — `NodeState.lastLogTerm`
```swift
public var lastLogTerm: Int
  ensures \result == (log.isEmpty ? 0 : log[log.count - 1].term)
```
- Back-translation: lastLogTerm is 0 if the log is empty, and otherwise the term of the last log entry. This is a definitional equation.

**Returns the term of the 1-based log entry at index (0 <= index <= log.count), or 0 when index == 0.** — `NodeState.logTerm`
```swift
public func logTerm(at index: Int) -> Int
  requires 0 <= index && index <= log.count
  ensures \result == (index == 0 ? 0 : log[index - 1].term)
```
- Back-translation: For an index from 0 to the log length, logTerm returns 0 at index 0, and otherwise the term of the entry at 1-based position index (log[index - 1]). This is a definitional equation.

**Returns true if and only if the candidate's log is at least as up-to-date as this node's log (strictly higher lastLogTerm, or equal lastLogTerm with candidateLastIndex >= lastLogIndex).** — `NodeState.isLogUpToDate`
```swift
public func isLogUpToDate(candidateLastIndex: Int, candidateLastTerm: Int) -> Bool
  ensures \result == (candidateLastTerm > lastLogTerm || (candidateLastTerm == lastLogTerm && candidateLastIndex >= lastLogIndex))
```
- Back-translation: The function returns true exactly when the candidate's last term is greater than this node's last log term, or the terms are equal and the candidate's last index is at least this node's last log index. It has no restrictions on the arguments, so negative or inconsistent values are accepted. The contract gives the full comparison rule but proves no further property of it.

