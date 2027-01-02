// Raft-Lite Value-Semantics Types: Roles, Log Entries, RPCs, Packets, and NodeState.

public enum Role: String, Codable, Equatable, Hashable, Sendable {
  case follower
  case candidate
  case leader
}

public struct LogEntry: Codable, Equatable, Hashable, Sendable {
  public let term: Int
  public let command: String

  public init(term: Int, command: String) {
    self.term = term
    self.command = command
  }
}

public enum RPC: Codable, Equatable, Hashable, Sendable {
  case requestVote(term: Int, candidateId: Int, lastLogIndex: Int, lastLogTerm: Int)
  case requestVoteReply(term: Int, voterId: Int, granted: Bool)
  case appendEntries(
    term: Int,
    leaderId: Int,
    prevLogIndex: Int,
    prevLogTerm: Int,
    entry: LogEntry?,
    leaderCommit: Int
  )
  case appendEntriesReply(term: Int, followerId: Int, matchIndex: Int, success: Bool)
}

public struct Packet: Codable, Equatable, Hashable, Sendable {
  public let from: Int
  public let to: Int
  public let rpc: RPC

  public init(from: Int, to: Int, rpc: RPC) {
    self.from = from
    self.to = to
    self.rpc = rpc
  }
}

public struct NodeState: Codable, Equatable, Hashable, Sendable {
  public let id: Int
  public let clusterSize: Int
  public let currentTerm: Int
  public let votedFor: Int?
  public let role: Role
  public let votesGranted: Set<Int>
  public let log: [LogEntry]
  public let commitIndex: Int

  public init(
    id: Int,
    clusterSize: Int,
    currentTerm: Int,
    votedFor: Int?,
    role: Role,
    votesGranted: Set<Int>,
    log: [LogEntry],
    commitIndex: Int
  ) {
    self.id = id
    self.clusterSize = clusterSize
    self.currentTerm = currentTerm
    self.votedFor = votedFor
    self.role = role
    self.votesGranted = votesGranted
    self.log = log
    self.commitIndex = commitIndex
  }

  //@ contract Creates an initial follower NodeState with the given id and clusterSize > 0, currentTerm 0, nil votedFor, empty votesGranted and log, and commitIndex 0.
  //@ verify
  //@ pure
  //@ requires clusterSize > 0 && 0 <= id && id < clusterSize
  //@ ensures \result.id == id && \result.clusterSize == clusterSize && \result.currentTerm == 0 && \result.votedFor == nil && \result.role == .follower && \result.votesGranted.isEmpty && \result.log.isEmpty && \result.commitIndex == 0
  public static func initial(id: Int, clusterSize: Int) -> NodeState {
    NodeState(
      id: id,
      clusterSize: clusterSize,
      currentTerm: 0,
      votedFor: nil,
      role: .follower,
      votesGranted: [],
      log: [],
      commitIndex: 0
    )
  }

  //@ contract Returns the strict-majority quorum size (clusterSize / 2) + 1 for clusterSize > 0, guaranteed positive and strictly greater than clusterSize / 2.
  //@ verify
  //@ pure
  //@ requires clusterSize > 0
  //@ ensures \result == (clusterSize / 2) + 1 && \result > 0 && \result * 2 > clusterSize
  public var quorumSize: Int {
    (clusterSize / 2) + 1
  }

  //@ contract Returns the 1-based index of the last log entry (log.count, or 0 when log is empty).
  //@ verify
  //@ pure
  //@ ensures \result == log.count
  public var lastLogIndex: Int {
    log.count
  }

  //@ contract Returns the term of the last log entry, or 0 when log is empty.
  //@ verify
  //@ pure
  //@ ensures \result == (log.isEmpty ? 0 : log[log.count - 1].term)
  public var lastLogTerm: Int {
    if log.isEmpty {
      return 0
    }
    return log[log.count - 1].term
  }

  //@ contract Returns the term of the 1-based log entry at index (0 <= index <= log.count), or 0 when index == 0.
  //@ verify
  //@ pure
  //@ requires 0 <= index && index <= log.count
  //@ ensures \result == (index == 0 ? 0 : log[index - 1].term)
  public func logTerm(at index: Int) -> Int {
    if index == 0 {
      return 0
    }
    return log[index - 1].term
  }

  //@ contract Returns true if and only if the candidate's log is at least as up-to-date as this node's log (strictly higher lastLogTerm, or equal lastLogTerm with candidateLastIndex >= lastLogIndex).
  //@ verify
  //@ pure
  //@ ensures \result == (candidateLastTerm > lastLogTerm || (candidateLastTerm == lastLogTerm && candidateLastIndex >= lastLogIndex))
  public func isLogUpToDate(candidateLastIndex: Int, candidateLastTerm: Int) -> Bool {
    if candidateLastTerm > lastLogTerm {
      return true
    }
    if candidateLastTerm == lastLogTerm {
      return candidateLastIndex >= lastLogIndex
    }
    return false
  }
}
