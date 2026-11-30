# raft-lemmaswift — Formally Verified Raft-Lite Consensus & Adversarial Network Lab

A standalone Swift 6 case study proving **Raft Election Safety**, **Quorum Intersection**, **Term Monotonicity**, and **Leader Append-Only** under an arbitrary adversarial network (packet drops, duplicates, and reordering) using [LemmaSwift](../LemmaSwift) (`textProfile = "opaque"`, `integerModel = "mathematical"`) and Dafny 4.11 with **zero axioms** and **zero `dafny audit` findings**.

## Verified Swift Modules (`Sources/RaftCore/`)

- [`RaftTypes.swift`](Sources/RaftCore/RaftTypes.swift): `Role`, `LogEntry`, `RPC`, `Packet`, `NodeState`, `quorumSize`, `isLogUpToDate`.
- [`RaftNode.swift`](Sources/RaftCore/RaftNode.swift): Pure functional `startElection`, `handleRequestVote`, `handleRequestVoteReply`, `clientAppend`, `handleAppendEntries`, `handleAppendEntriesReply`, and `step`.
- [`Cluster.swift`](Sources/RaftCore/Cluster.swift): Multi-node `ClusterState` with `triggerElection`, `proposeCommand`, `deliverPacket`, `duplicatePacket`, and `dropPacket`.

## Machine-Checked Proofs (`Proofs/RaftCore/RaftSafetyProofs.dfy`)

All **81 proof obligations** verify with 0 errors, 0 warnings, and 0 `dafny audit` findings:

1. **Quorum Intersection (`QuorumIntersection`)**: Any two strict-majority subsets of `{0..n-1}` share a common voter.
2. **Inductive Global Invariant (`ClusterInvariant`)**: Preserved across `initial`, `triggerElection`, `proposeCommand`, `deliverPacket`, `duplicatePacket`, and `dropPacket`.
3. **Election Safety (`ElectionSafety`)**: At most one leader can be elected in any term across any cluster size `n >= 1`.
4. **Term Monotonicity & Leader Append-Only**: Node terms never decrease, and a leader never truncates its log within its term.

## Run Verification, Tests & Live SwiftUI Raft Consensus Lab

```bash
./verify.sh                # lemmaswift check + dafny audit + freshness + Swift build + RaftCoreTests
./scripts/run-app.sh       # build, sign, and launch .build/RaftLab.app
```
