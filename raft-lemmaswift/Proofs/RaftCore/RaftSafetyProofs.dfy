// Machine-checked Distributed Safety Proofs for RaftCore:
// - QuorumIntersection (Pigeonhole Principle for strict majority quorums)
// - Inductive ClusterInvariant preserved across ALL adversarial transitions
//   (triggerElection, proposeCommand, deliverPacket, duplicatePacket, dropPacket)
// - ElectionSafety: at most ONE leader per term across any cluster size n >= 1
// - TermMonotonicity: node currentTerm never decreases
// - LeaderAppendOnly: a leader never truncates or overwrites its log in its term
// Zero axioms, zero `dafny audit` findings.

// ============================================================================
// 1. Strict Majority Quorum Intersection (Pigeonhole Principle)
// ============================================================================

ghost function AllNodeIds(n: int): set<int>
  requires n >= 0
  decreases n
{
  if n == 0 then {} else AllNodeIds(n - 1) + {n - 1}
}

lemma AllNodeIdsMem(n: int, x: int)
  requires n >= 0
  ensures x in AllNodeIds(n) <==> 0 <= x < n
  decreases n
{
  if n > 0 {
    AllNodeIdsMem(n - 1, x);
  }
}

lemma AllNodeIdsAll(n: int)
  requires n >= 0
  ensures forall x :: x in AllNodeIds(n) <==> 0 <= x < n
{
  forall x ensures x in AllNodeIds(n) <==> 0 <= x < n {
    AllNodeIdsMem(n, x);
  }
}

lemma CardAllNodeIds(n: int)
  requires n >= 0
  ensures |AllNodeIds(n)| == n
  decreases n
{
  if n > 0 {
    CardAllNodeIds(n - 1);
    AllNodeIdsMem(n - 1, n - 1);
  }
}

lemma SetCardSubset(a: set<int>, b: set<int>)
  requires a <= b
  ensures |a| <= |b|
  decreases |b|
{
  if a == b {
  } else {
    var x :| x in b && x !in a;
    SetCardSubset(a, b - {x});
  }
}

lemma QuorumIntersection(q1: set<int>, q2: set<int>, n: int)
  requires n > 0
  requires q1 <= AllNodeIds(n) && q2 <= AllNodeIds(n)
  requires |q1| >= JSTruncDiv(n, 2) + 1
  requires |q2| >= JSTruncDiv(n, 2) + 1
  ensures exists v :: v in q1 && v in q2
{
  assert JSTruncDiv(n, 2) == n / 2;
  CardAllNodeIds(n);
  assert q1 + q2 <= AllNodeIds(n);
  SetCardSubset(q1 + q2, AllNodeIds(n));
  assert |q1 + q2| <= n;
  assert |q1 + q2| + |q1 * q2| == |q1| + |q2|;
  assert |q1 * q2| >= 1;
  var v :| v in q1 * q2;
  assert v in q1 && v in q2;
}

// ============================================================================
// 2. Inductive Global Cluster Invariant
// ============================================================================

ghost predicate NodeWellFormed(node: NodeState, index: int, n: int)
{
  n > 0
  && 0 <= index < n
  && node.id == index
  && node.clusterSize == n
  && node.currentTerm >= 0
  && 0 <= node.commitIndex <= |node.log|
  && (forall v :: v in node.votesGranted ==> 0 <= v < n)
  && (node.votedFor.Some? ==> 0 <= node.votedFor.value < n)
  && (node.role != follower() ==> node.votedFor == Some(index) && index in node.votesGranted)
  && (node.role == leader() ==> |node.votesGranted| >= NodeState_quorumSize(node))
}

ghost predicate PacketWellFormed(p: Packet, n: int)
{
  0 <= p.from < n
  && 0 <= p.swift_to < n
  && (match p.rpc {
       case requestVote(t, cand, _, _) => t >= 0 && cand == p.from
       case requestVoteReply(t, voter, _) => t >= 0 && voter == p.from
       case appendEntries(t, _, _, _, _, _) => t >= 0
       case appendEntriesReply(t, _, _, _) => t >= 0
     })
}

ghost predicate GrantedReplyPacket(p: Packet, term: int, voter: int, target: int)
{
  p.rpc.requestVoteReply?
  && p.rpc.granted
  && p.rpc.term == term
  && p.rpc.voterId == voter
  && p.swift_to == target
}

ghost predicate VoteRecordedAt(c: ClusterState, term: int, voter: int, target: int)
  requires |c.nodes| > 0
{
  0 <= voter < |c.nodes|
  && 0 <= target < |c.nodes|
  && (
    (c.nodes[target].role != follower()
     && c.nodes[target].currentTerm == term
     && voter in c.nodes[target].votesGranted)
    || (exists p :: p in c.network && GrantedReplyPacket(p, term, voter, target))
  )
}

ghost predicate ClusterInvariant(c: ClusterState)
{
  var n := |c.nodes|;
  n > 0
  && (forall i :: 0 <= i < n ==> NodeWellFormed(c.nodes[i], i, n))
  && (forall k :: 0 <= k < |c.network| ==> PacketWellFormed(c.network[k], n))
  && (forall term, voter, target ::
        VoteRecordedAt(c, term, voter, target) ==>
          c.nodes[voter].currentTerm >= term
          && (c.nodes[voter].currentTerm == term ==> c.nodes[voter].votedFor == Some(target)))
  && (forall term, voter, t1, t2 ::
        VoteRecordedAt(c, term, voter, t1) && VoteRecordedAt(c, term, voter, t2) ==> t1 == t2)
}

// ============================================================================
// 3. Helper Lemmas for Initial Nodes & Broadcast Packets
// ============================================================================

lemma BuildInitialNodesSpec(clusterSize: int, nextId: int)
  requires clusterSize > 0 && 0 <= nextId <= clusterSize
  ensures var ns := buildInitialNodes(clusterSize, nextId);
    |ns| == clusterSize - nextId
    && (forall k :: 0 <= k < |ns| ==> ns[k] == NodeState_initial(nextId + k, clusterSize))
  decreases clusterSize - nextId
{
  if nextId < clusterSize {
    BuildInitialNodesSpec(clusterSize, nextId + 1);
  }
}

lemma BroadcastPacketsSpec(sender: int, clusterSize: int, peer: int, rpc: RPC)
  requires clusterSize > 0 && 0 <= sender < clusterSize && 0 <= peer <= clusterSize
  ensures forall p :: p in broadcastPackets(sender, clusterSize, peer, rpc) ==>
    p.from == sender && peer <= p.swift_to < clusterSize && p.rpc == rpc
  decreases clusterSize - peer
{
  if peer < clusterSize {
    BroadcastPacketsSpec(sender, clusterSize, peer + 1, rpc);
  }
}

// ============================================================================
// 4. Inductive Preservation Across All Cluster Transitions
// ============================================================================

lemma InitialClusterSatisfiesInvariant(size: int)
  requires size > 0
  ensures ClusterInvariant(ClusterState_initial(size))
{
  BuildInitialNodesSpec(size, 0);
}

lemma TriggerElectionPreservesInvariant(c: ClusterState, nodeIndex: int)
  requires ClusterInvariant(c)
  requires 0 <= nodeIndex < |c.nodes|
  ensures var next := ClusterState_triggerElection(c, nodeIndex);
    ClusterInvariant(next)
    && |next.nodes| == |c.nodes|
    && (forall i :: 0 <= i < |c.nodes| ==> c.nodes[i].currentTerm <= next.nodes[i].currentTerm)
    && (forall i :: (0 <= i < |c.nodes|
          && c.nodes[i].role == leader()
          && next.nodes[i].role == leader()
          && next.nodes[i].currentTerm == c.nodes[i].currentTerm) ==>
          |c.nodes[i].log| <= |next.nodes[i].log|
          && c.nodes[i].log == next.nodes[i].log[..|c.nodes[i].log|])
{
  var n := |c.nodes|;
  var oldNode := c.nodes[nodeIndex];
  var rpc := requestVote(oldNode.currentTerm + 1, nodeIndex, NodeState_lastLogIndex(oldNode), NodeState_lastLogTerm(oldNode));
  BroadcastPacketsSpec(nodeIndex, n, 0, rpc);
  var next := ClusterState_triggerElection(c, nodeIndex);

  forall term, voter, target | VoteRecordedAt(next, term, voter, target)
    ensures next.nodes[voter].currentTerm >= term
    ensures next.nodes[voter].currentTerm == term ==> next.nodes[voter].votedFor == Some(target)
  {
    if voter == nodeIndex && target == nodeIndex && term == oldNode.currentTerm + 1 {
    } else {
      assert VoteRecordedAt(c, term, voter, target);
    }
  }

  forall term, voter, t1, t2 | VoteRecordedAt(next, term, voter, t1) && VoteRecordedAt(next, term, voter, t2)
    ensures t1 == t2
  {
    if voter == nodeIndex && term == oldNode.currentTerm + 1 {
      assert !VoteRecordedAt(c, term, voter, t1);
      assert !VoteRecordedAt(c, term, voter, t2);
      assert t1 == nodeIndex && t2 == nodeIndex;
    } else {
      assert VoteRecordedAt(c, term, voter, t1);
      assert VoteRecordedAt(c, term, voter, t2);
    }
  }
}

lemma ProposeCommandPreservesInvariant(c: ClusterState, leaderIndex: int, command: SwiftText)
  requires ClusterInvariant(c)
  requires 0 <= leaderIndex < |c.nodes|
  ensures var next := ClusterState_proposeCommand(c, leaderIndex, command);
    ClusterInvariant(next)
    && |next.nodes| == |c.nodes|
    && (forall i :: 0 <= i < |c.nodes| ==> c.nodes[i].currentTerm <= next.nodes[i].currentTerm)
    && (forall i :: (0 <= i < |c.nodes|
          && c.nodes[i].role == leader()
          && next.nodes[i].role == leader()
          && next.nodes[i].currentTerm == c.nodes[i].currentTerm) ==>
          |c.nodes[i].log| <= |next.nodes[i].log|
          && c.nodes[i].log == next.nodes[i].log[..|c.nodes[i].log|])
{
  var n := |c.nodes|;
  var node := c.nodes[leaderIndex];
  var next := ClusterState_proposeCommand(c, leaderIndex, command);
  if node.role == leader() {
    var newEntry := MakeLogEntry(node.currentTerm, command);
    var rpc := appendEntries(node.currentTerm, node.id, NodeState_lastLogIndex(node), NodeState_lastLogTerm(node), Some(newEntry), node.commitIndex);
    BroadcastPacketsSpec(leaderIndex, n, 0, rpc);
  }
  forall term, voter, target | VoteRecordedAt(next, term, voter, target)
    ensures next.nodes[voter].currentTerm >= term
    ensures next.nodes[voter].currentTerm == term ==> next.nodes[voter].votedFor == Some(target)
  {
    assert VoteRecordedAt(c, term, voter, target);
  }
  forall term, voter, t1, t2 | VoteRecordedAt(next, term, voter, t1) && VoteRecordedAt(next, term, voter, t2)
    ensures t1 == t2
  {
    assert VoteRecordedAt(c, term, voter, t1);
    assert VoteRecordedAt(c, term, voter, t2);
  }
}

lemma DeliverPacketPreservesInvariant(c: ClusterState, packetIndex: int)
  requires ClusterInvariant(c)
  requires 0 <= packetIndex < |c.network|
  ensures var next := ClusterState_deliverPacket(c, packetIndex);
    ClusterInvariant(next)
    && |next.nodes| == |c.nodes|
    && (forall i :: 0 <= i < |c.nodes| ==> c.nodes[i].currentTerm <= next.nodes[i].currentTerm)
    && (forall i :: (0 <= i < |c.nodes|
          && c.nodes[i].role == leader()
          && next.nodes[i].role == leader()
          && next.nodes[i].currentTerm == c.nodes[i].currentTerm) ==>
          |c.nodes[i].log| <= |next.nodes[i].log|
          && c.nodes[i].log == next.nodes[i].log[..|c.nodes[i].log|])
{
  var n := |c.nodes|;
  var pkt := c.network[packetIndex];
  assert PacketWellFormed(pkt, n);
  var target := pkt.swift_to;
  var oldNode := c.nodes[target];
  var next := ClusterState_deliverPacket(c, packetIndex);

  match pkt.rpc {
    case requestVote(term, cand, lastIdx, lastTerm) => {
      assert cand == pkt.from;
      forall tm, v, tgt | VoteRecordedAt(next, tm, v, tgt)
        ensures next.nodes[v].currentTerm >= tm
        ensures next.nodes[v].currentTerm == tm ==> next.nodes[v].votedFor == Some(tgt)
      {
        if v == target && tgt == cand && tm == term && term >= oldNode.currentTerm && !VoteRecordedAt(c, tm, v, tgt) {
          assert next.nodes[target].currentTerm == term;
          assert next.nodes[target].votedFor == Some(cand);
        } else {
          assert VoteRecordedAt(c, tm, v, tgt);
        }
      }
      forall tm, v, t1, t2 | VoteRecordedAt(next, tm, v, t1) && VoteRecordedAt(next, tm, v, t2)
        ensures t1 == t2
      {
        if VoteRecordedAt(c, tm, v, t1) && VoteRecordedAt(c, tm, v, t2) {
        } else {
          assert v == target && tm == term;
          if !VoteRecordedAt(c, tm, v, t1) {
            assert t1 == cand;
            if VoteRecordedAt(c, tm, v, t2) {
              assert oldNode.currentTerm >= term;
              assert oldNode.currentTerm == term;
              assert oldNode.votedFor == Some(t2);
              assert t2 == cand;
            } else {
              assert t2 == cand;
            }
          } else {
            assert !VoteRecordedAt(c, tm, v, t2);
            assert t2 == cand;
            assert oldNode.currentTerm >= term;
            assert oldNode.currentTerm == term;
            assert oldNode.votedFor == Some(t1);
            assert t1 == cand;
          }
        }
      }
    }
    case requestVoteReply(term, voterId, granted) => {
      if granted && term == oldNode.currentTerm && oldNode.role == candidate() && 0 <= voterId < n {
        assert pkt in c.network;
        assert GrantedReplyPacket(pkt, term, voterId, target);
        assert VoteRecordedAt(c, term, voterId, target);
      }
      forall tm, v, tgt | VoteRecordedAt(next, tm, v, tgt)
        ensures next.nodes[v].currentTerm >= tm
        ensures next.nodes[v].currentTerm == tm ==> next.nodes[v].votedFor == Some(tgt)
      {
        assert VoteRecordedAt(c, tm, v, tgt);
      }
      forall tm, v, t1, t2 | VoteRecordedAt(next, tm, v, t1) && VoteRecordedAt(next, tm, v, t2)
        ensures t1 == t2
      {
        assert VoteRecordedAt(c, tm, v, t1);
        assert VoteRecordedAt(c, tm, v, t2);
      }
    }
    case appendEntries(term, leaderId, prevIdx, prevTerm, entry, leaderCommit) => {
      forall tm, v, tgt | VoteRecordedAt(next, tm, v, tgt)
        ensures next.nodes[v].currentTerm >= tm
        ensures next.nodes[v].currentTerm == tm ==> next.nodes[v].votedFor == Some(tgt)
      {
        assert VoteRecordedAt(c, tm, v, tgt);
      }
      forall tm, v, t1, t2 | VoteRecordedAt(next, tm, v, t1) && VoteRecordedAt(next, tm, v, t2)
        ensures t1 == t2
      {
        assert VoteRecordedAt(c, tm, v, t1);
        assert VoteRecordedAt(c, tm, v, t2);
      }
    }
    case appendEntriesReply(term, _, _, _) => {
      forall tm, v, tgt | VoteRecordedAt(next, tm, v, tgt)
        ensures next.nodes[v].currentTerm >= tm
        ensures next.nodes[v].currentTerm == tm ==> next.nodes[v].votedFor == Some(tgt)
      {
        assert VoteRecordedAt(c, tm, v, tgt);
      }
      forall tm, v, t1, t2 | VoteRecordedAt(next, tm, v, t1) && VoteRecordedAt(next, tm, v, t2)
        ensures t1 == t2
      {
        assert VoteRecordedAt(c, tm, v, t1);
        assert VoteRecordedAt(c, tm, v, t2);
      }
    }
  }
}

lemma DuplicatePacketPreservesInvariant(c: ClusterState, packetIndex: int)
  requires ClusterInvariant(c)
  requires 0 <= packetIndex < |c.network|
  ensures var next := ClusterState_duplicatePacket(c, packetIndex);
    ClusterInvariant(next)
    && next.nodes == c.nodes
{
  var next := ClusterState_duplicatePacket(c, packetIndex);
  forall term, voter, target | VoteRecordedAt(next, term, voter, target)
    ensures next.nodes[voter].currentTerm >= term
    ensures next.nodes[voter].currentTerm == term ==> next.nodes[voter].votedFor == Some(target)
  {
    assert VoteRecordedAt(c, term, voter, target);
  }
  forall term, voter, t1, t2 | VoteRecordedAt(next, term, voter, t1) && VoteRecordedAt(next, term, voter, t2)
    ensures t1 == t2
  {
    assert VoteRecordedAt(c, term, voter, t1);
    assert VoteRecordedAt(c, term, voter, t2);
  }
}

lemma DropPacketPreservesInvariant(c: ClusterState, packetIndex: int)
  requires ClusterInvariant(c)
  requires 0 <= packetIndex < |c.network|
  ensures var next := ClusterState_dropPacket(c, packetIndex);
    ClusterInvariant(next)
    && next.nodes == c.nodes
{
  var next := ClusterState_dropPacket(c, packetIndex);
  forall term, voter, target | VoteRecordedAt(next, term, voter, target)
    ensures next.nodes[voter].currentTerm >= term
    ensures next.nodes[voter].currentTerm == term ==> next.nodes[voter].votedFor == Some(target)
  {
    assert VoteRecordedAt(c, term, voter, target);
  }
  forall term, voter, t1, t2 | VoteRecordedAt(next, term, voter, t1) && VoteRecordedAt(next, term, voter, t2)
    ensures t1 == t2
  {
    assert VoteRecordedAt(c, term, voter, t1);
    assert VoteRecordedAt(c, term, voter, t2);
  }
}

// ============================================================================
// 5. Crown-Jewel Theorem: Raft Election Safety
// ============================================================================
// In ANY reachable cluster state of ANY size n >= 1, under arbitrary adversarial
// packet drops, duplications, and reorderings, at most ONE node can be elected
// leader in any given term.
lemma ElectionSafety(c: ClusterState, i: int, j: int)
  requires ClusterInvariant(c)
  requires 0 <= i < |c.nodes| && 0 <= j < |c.nodes|
  requires c.nodes[i].role == leader() && c.nodes[j].role == leader()
  requires c.nodes[i].currentTerm == c.nodes[j].currentTerm
  ensures i == j
{
  var n := |c.nodes|;
  var term := c.nodes[i].currentTerm;
  AllNodeIdsAll(n);
  assert c.nodes[i].votesGranted <= AllNodeIds(n);
  assert c.nodes[j].votesGranted <= AllNodeIds(n);
  QuorumIntersection(c.nodes[i].votesGranted, c.nodes[j].votesGranted, n);
  var v :| v in c.nodes[i].votesGranted && v in c.nodes[j].votesGranted;
  assert VoteRecordedAt(c, term, v, i);
  assert VoteRecordedAt(c, term, v, j);
}
