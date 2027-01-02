// Pure Functional Raft-Lite Node State Machine.
// Every transition is a total value-semantics function returning `(NodeState, [Packet])`.

//@ verify
//@ pure
//@ requires clusterSize >= 0 && 0 <= peer && peer <= clusterSize
//@ decreases clusterSize - peer
public func broadcastPackets(
  from sender: Int,
  clusterSize: Int,
  peer: Int,
  rpc: RPC
) -> [Packet] {
  if peer >= clusterSize {
    return []
  }
  let rest = broadcastPackets(from: sender, clusterSize: clusterSize, peer: peer + 1, rpc: rpc)
  if peer == sender {
    return rest
  }
  return [Packet(from: sender, to: peer, rpc: rpc)] + rest
}

extension NodeState {
  // Start a new election: increment term, become candidate, vote for self, broadcast RequestVote.
  //@ contract Increments currentTerm by 1, votes for self (votedFor == id, votesGranted == [id]), becomes .leader if 1 >= quorumSize or .candidate otherwise, preserves id/clusterSize/log/commitIndex, and broadcasts a RequestVote RPC to peers via broadcastPackets.
  //@ verify
  //@ pure
  //@ requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  //@ ensures \result.0.id == id && \result.0.clusterSize == clusterSize && \result.0.currentTerm == currentTerm + 1 && \result.0.votedFor == id && \result.0.votesGranted == [id] && \result.0.role == (1 >= quorumSize ? .leader : .candidate) && \result.0.log == log && \result.0.commitIndex == commitIndex
  //@ ensures \result.1 == broadcastPackets(from: id, clusterSize: clusterSize, peer: 0, rpc: .requestVote(term: currentTerm + 1, candidateId: id, lastLogIndex: lastLogIndex, lastLogTerm: lastLogTerm))
  public func startElection() -> (NodeState, [Packet]) {
    let nextTerm = currentTerm + 1
    let selfVotes: Set<Int> = [id]
    let nextRole: Role = selfVotes.count >= quorumSize ? .leader : .candidate
    let nextState = NodeState(
      id: id,
      clusterSize: clusterSize,
      currentTerm: nextTerm,
      votedFor: id,
      role: nextRole,
      votesGranted: selfVotes,
      log: log,
      commitIndex: commitIndex
    )
    let rpc = RPC.requestVote(
      term: nextTerm,
      candidateId: id,
      lastLogIndex: lastLogIndex,
      lastLogTerm: lastLogTerm
    )
    let packets = broadcastPackets(from: id, clusterSize: clusterSize, peer: 0, rpc: rpc)
    return (nextState, packets)
  }

  // Handle RequestVote RPC: enforce at-most-one-vote-per-term and log up-to-date check.
  //@ verify
  //@ pure
  //@ requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  public func handleRequestVote(
    from sender: Int,
    term: Int,
    candidateId: Int,
    candidateLastIndex: Int,
    candidateLastTerm: Int
  ) -> (NodeState, [Packet]) {
    if term < currentTerm {
      let reply = Packet(
        from: id,
        to: sender,
        rpc: .requestVoteReply(term: currentTerm, voterId: id, granted: false)
      )
      return (self, [reply])
    }

    let baseTerm: Int
    let baseVotedFor: Int?
    let baseRole: Role
    let baseVotes: Set<Int>
    if term > currentTerm {
      baseTerm = term
      baseVotedFor = nil
      baseRole = .follower
      baseVotes = []
    } else {
      baseTerm = currentTerm
      baseVotedFor = votedFor
      baseRole = role
      baseVotes = votesGranted
    }

    let canVoteForCandidate: Bool
    if let existing = baseVotedFor {
      canVoteForCandidate = (existing == candidateId)
    } else {
      canVoteForCandidate = true
    }

    let validCandidate = 0 <= candidateId && candidateId < clusterSize
    let grant = validCandidate
      && canVoteForCandidate
      && isLogUpToDate(candidateLastIndex: candidateLastIndex, candidateLastTerm: candidateLastTerm)

    let nextVotedFor: Int? = grant ? candidateId : baseVotedFor
    let nextState = NodeState(
      id: id,
      clusterSize: clusterSize,
      currentTerm: baseTerm,
      votedFor: nextVotedFor,
      role: baseRole,
      votesGranted: baseVotes,
      log: log,
      commitIndex: commitIndex
    )
    let reply = Packet(
      from: id,
      to: sender,
      rpc: .requestVoteReply(term: baseTerm, voterId: id, granted: grant)
    )
    return (nextState, [reply])
  }

  // Handle RequestVoteReply RPC: tally votes for current term and promote on strict majority.
  //@ contract Handles a RequestVoteReply without emitting packets and preserving id/clusterSize/log/commitIndex: steps down to .follower with cleared votes on term > currentTerm; ignores stale terms, non-candidate state, ungranted replies, or out-of-range voterId; otherwise adds voterId to votesGranted and promotes to .leader iff votesGranted.count >= quorumSize.
  //@ verify
  //@ pure
  //@ requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  //@ ensures \result.1.isEmpty && \result.0.id == id && \result.0.clusterSize == clusterSize && \result.0.log == log && \result.0.commitIndex == commitIndex && \result.0.currentTerm >= currentTerm
  //@ ensures term > currentTerm ==> (\result.0.currentTerm == term && \result.0.role == .follower && \result.0.votedFor == nil && \result.0.votesGranted.isEmpty)
  //@ ensures (term < currentTerm || (term == currentTerm && (role != .candidate || !granted || voterId < 0 || voterId >= clusterSize))) ==> \result.0 == self
  //@ ensures (term == currentTerm && role == .candidate && granted && 0 <= voterId && voterId < clusterSize) ==> (\result.0.currentTerm == currentTerm && \result.0.votedFor == votedFor && \result.0.votesGranted == votesGranted.union([voterId]) && \result.0.role == (votesGranted.union([voterId]).count >= quorumSize ? .leader : .candidate))
  public func handleRequestVoteReply(
    term: Int,
    voterId: Int,
    granted: Bool
  ) -> (NodeState, [Packet]) {
    if term > currentTerm {
      let steppedDown = NodeState(
        id: id,
        clusterSize: clusterSize,
        currentTerm: term,
        votedFor: nil,
        role: .follower,
        votesGranted: [],
        log: log,
        commitIndex: commitIndex
      )
      return (steppedDown, [])
    }
    if term < currentTerm || role != .candidate || !granted {
      return (self, [])
    }
    if voterId < 0 || voterId >= clusterSize {
      return (self, [])
    }
    let nextVotes = votesGranted.union([voterId])
    let nextRole: Role = nextVotes.count >= quorumSize ? .leader : .candidate
    let nextState = NodeState(
      id: id,
      clusterSize: clusterSize,
      currentTerm: currentTerm,
      votedFor: votedFor,
      role: nextRole,
      votesGranted: nextVotes,
      log: log,
      commitIndex: commitIndex
    )
    return (nextState, [])
  }

  // Leader proposes a new command, appending to its log and broadcasting AppendEntries.
  //@ contract Leaves non-leaders unchanged with no emitted packets; for a .leader, appends LogEntry(term: currentTerm, command: command) to log while preserving id/clusterSize/currentTerm/votedFor/role/votesGranted/commitIndex and broadcasts AppendEntries via broadcastPackets.
  //@ verify
  //@ pure
  //@ requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  //@ ensures role != .leader ==> (\result.0 == self && \result.1.isEmpty)
  //@ ensures role == .leader ==> (\result.0.id == id && \result.0.clusterSize == clusterSize && \result.0.currentTerm == currentTerm && \result.0.votedFor == votedFor && \result.0.role == .leader && \result.0.votesGranted == votesGranted && \result.0.commitIndex == commitIndex && \result.0.log == log + [LogEntry(term: currentTerm, command: command)] && \result.1 == broadcastPackets(from: id, clusterSize: clusterSize, peer: 0, rpc: .appendEntries(term: currentTerm, leaderId: id, prevLogIndex: lastLogIndex, prevLogTerm: lastLogTerm, entry: LogEntry(term: currentTerm, command: command), leaderCommit: commitIndex)))
  public func clientAppend(command: String) -> (NodeState, [Packet]) {
    if role != .leader {
      return (self, [])
    }
    let prevIndex = lastLogIndex
    let prevTerm = lastLogTerm
    let newEntry = LogEntry(term: currentTerm, command: command)
    let nextLog = log + [newEntry]
    let nextState = NodeState(
      id: id,
      clusterSize: clusterSize,
      currentTerm: currentTerm,
      votedFor: votedFor,
      role: .leader,
      votesGranted: votesGranted,
      log: nextLog,
      commitIndex: commitIndex
    )
    let rpc = RPC.appendEntries(
      term: currentTerm,
      leaderId: id,
      prevLogIndex: prevIndex,
      prevLogTerm: prevTerm,
      entry: newEntry,
      leaderCommit: commitIndex
    )
    let packets = broadcastPackets(from: id, clusterSize: clusterSize, peer: 0, rpc: rpc)
    return (nextState, packets)
  }

  // Handle AppendEntries RPC: verify prevLogIndex/prevLogTerm before appending.
  //@ verify
  //@ pure
  //@ requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  //@ requires 0 <= commitIndex && commitIndex <= log.count
  public func handleAppendEntries(
    from sender: Int,
    term: Int,
    leaderId: Int,
    prevLogIndex: Int,
    prevLogTerm: Int,
    entry: LogEntry?,
    leaderCommit: Int
  ) -> (NodeState, [Packet]) {
    if term < currentTerm {
      let reply = Packet(
        from: id,
        to: sender,
        rpc: .appendEntriesReply(term: currentTerm, followerId: id, matchIndex: 0, success: false)
      )
      return (self, [reply])
    }

    let nextTerm = term > currentTerm ? term : currentTerm
    let nextVotedFor: Int? = term > currentTerm ? nil : votedFor
    let nextVotes: Set<Int> = term > currentTerm ? [] : votesGranted

    let prevMatches = prevLogIndex >= 0
      && prevLogIndex <= log.count
      && logTerm(at: prevLogIndex) == prevLogTerm

    if !prevMatches {
      let stepped = NodeState(
        id: id,
        clusterSize: clusterSize,
        currentTerm: nextTerm,
        votedFor: nextVotedFor,
        role: .follower,
        votesGranted: nextVotes,
        log: log,
        commitIndex: commitIndex
      )
      let reply = Packet(
        from: id,
        to: sender,
        rpc: .appendEntriesReply(term: nextTerm, followerId: id, matchIndex: 0, success: false)
      )
      return (stepped, [reply])
    }

    let nextLog: [LogEntry]
    if let newEntry = entry {
      let prefix = Array(log[0..<prevLogIndex])
      nextLog = prefix + [newEntry]
    } else {
      nextLog = log
    }

    let boundedCommit = leaderCommit <= nextLog.count ? leaderCommit : nextLog.count
    let nextCommit: Int
    if boundedCommit > commitIndex {
      nextCommit = boundedCommit
    } else {
      nextCommit = commitIndex <= nextLog.count ? commitIndex : nextLog.count
    }

    let updated = NodeState(
      id: id,
      clusterSize: clusterSize,
      currentTerm: nextTerm,
      votedFor: nextVotedFor,
      role: .follower,
      votesGranted: nextVotes,
      log: nextLog,
      commitIndex: nextCommit
    )
    let reply = Packet(
      from: id,
      to: sender,
      rpc: .appendEntriesReply(term: nextTerm, followerId: id, matchIndex: nextLog.count, success: true)
    )
    return (updated, [reply])
  }

  // Handle AppendEntriesReply RPC: step down on higher term.
  //@ contract Emits no packets: steps down to .follower at term with cleared votedFor and votesGranted (preserving id/clusterSize/log/commitIndex) when term > currentTerm, and returns self unchanged when term <= currentTerm.
  //@ verify
  //@ pure
  //@ requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  //@ ensures \result.1.isEmpty
  //@ ensures term > currentTerm ==> (\result.0.id == id && \result.0.clusterSize == clusterSize && \result.0.currentTerm == term && \result.0.votedFor == nil && \result.0.role == .follower && \result.0.votesGranted.isEmpty && \result.0.log == log && \result.0.commitIndex == commitIndex)
  //@ ensures term <= currentTerm ==> \result.0 == self
  public func handleAppendEntriesReply(term: Int) -> (NodeState, [Packet]) {
    if term > currentTerm {
      let stepped = NodeState(
        id: id,
        clusterSize: clusterSize,
        currentTerm: term,
        votedFor: nil,
        role: .follower,
        votesGranted: [],
        log: log,
        commitIndex: commitIndex
      )
      return (stepped, [])
    }
    return (self, [])
  }

  // Unified RPC dispatcher.
  //@ verify
  //@ pure
  //@ requires clusterSize > 0 && 0 <= id && id < clusterSize && currentTerm >= 0
  //@ requires 0 <= commitIndex && commitIndex <= log.count
  public func step(packet: Packet) -> (NodeState, [Packet]) {
    switch packet.rpc {
    case .requestVote(let term, let candidateId, let lastLogIndex, let lastLogTerm):
      return handleRequestVote(
        from: packet.from,
        term: term,
        candidateId: candidateId,
        candidateLastIndex: lastLogIndex,
        candidateLastTerm: lastLogTerm
      )
    case .requestVoteReply(let term, let voterId, let granted):
      return handleRequestVoteReply(term: term, voterId: voterId, granted: granted)
    case .appendEntries(let term, let leaderId, let prevLogIndex, let prevLogTerm, let entry, let leaderCommit):
      return handleAppendEntries(
        from: packet.from,
        term: term,
        leaderId: leaderId,
        prevLogIndex: prevLogIndex,
        prevLogTerm: prevLogTerm,
        entry: entry,
        leaderCommit: leaderCommit
      )
    case .appendEntriesReply(let term, _, _, _):
      return handleAppendEntriesReply(term: term)
    }
  }
}
