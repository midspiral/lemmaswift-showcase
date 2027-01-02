# Guarantees: RBTreeCore

Generated: 2027-01-02

> Verification is **assumed** (run `lemmaswift check` and `dafny audit` to discharge the proofs). This report vets only that each `//@ contract` faithfully describes its formal `requires`/`ensures`, via claimcheck's blind round-trip.

## Coverage

- **6** verified contracts: 6 confirmed, 0 disputed
- **0** gaps (contract with no formal spec or missing `//@ verify`)

## Claimcheck Results

| Declaration | Contract | Status |
|-------------|----------|--------|
| `makeBlack` | Recolors a non-empty root node to .black while preserving its left subtree, key, value, and right subtree, or returns .empty for an empty tree. | ✅ confirmed |
| `makeRed` | Recolors a non-empty root node to .red while preserving its left subtree, key, value, and right subtree, or returns .empty for an empty tree. | ✅ confirmed |
| `isRed` | Returns true if and only if tree is a non-empty node colored .red. | ✅ confirmed |
| `isBlackNode` | Returns true if and only if tree is a non-empty node colored .black. | ✅ confirmed |
| `insert` | Root-color contract for insert: returns makeBlack(insertRaw(tree, key: key, value: value)), guaranteeing a non-red root. | ✅ confirmed |
| `delete` | Root-color contract for delete: returns makeBlack(del(tree, key: key)), guaranteeing a non-red root. | ✅ confirmed |

## Confirmed Guarantees

**Recolors a non-empty root node to .black while preserving its left subtree, key, value, and right subtree, or returns .empty for an empty tree.** — `makeBlack`
```swift
public func makeBlack<Value: Equatable>(_ tree: RBTree<Value>) -> RBTree<Value>
  ensures switch tree { case .empty: \result == .empty; case .node(_, let left, let k, let v, let right): \result == .node(.black, left, k, v, right) }
```
- Back-translation: This is a function contract, not a lemma. For any tree: if the input is empty, the result is empty. If the input is a node, the result is a node with the same left subtree, key, value and right subtree, and its color is black whatever the original color was. The subtrees are unchanged. The contract says nothing about red-black invariants such as black height or ordering.

**Recolors a non-empty root node to .red while preserving its left subtree, key, value, and right subtree, or returns .empty for an empty tree.** — `makeRed`
```swift
public func makeRed<Value: Equatable>(_ tree: RBTree<Value>) -> RBTree<Value>
  ensures switch tree { case .empty: \result == .empty; case .node(_, let left, let k, let v, let right): \result == .node(.red, left, k, v, right) }
```
- Back-translation: This is a function contract, not a lemma. For any tree: if the input is empty, the result is empty. If the input is a node, the result is a node with the same left subtree, key, value and right subtree, and its color is red whatever the original color was. The contract does not require or guarantee that the result avoids red-red violations or preserves any other red-black invariant.

**Returns true if and only if tree is a non-empty node colored .red.** — `isRed`
```swift
public func isRed<Value: Equatable>(_ tree: RBTree<Value>) -> Bool
  ensures switch tree { case .node(let c, _, _, _, _): \result == (c == .red); case .empty: !\result }
```
- Back-translation: For any tree, the result is true exactly when the tree is a node whose color is red. It is false for a node of any other color and false for the empty tree. This fully determines the Boolean result and is essentially a definition of the predicate. Only the root color is examined.

**Returns true if and only if tree is a non-empty node colored .black.** — `isBlackNode`
```swift
public func isBlackNode<Value: Equatable>(_ tree: RBTree<Value>) -> Bool
  ensures switch tree { case .node(let c, _, _, _, _): \result == (c == .black); case .empty: !\result }
```
- Back-translation: For any tree, the result is true exactly when the tree is a node whose color is black. It is false for a node of any other color and also false for the empty tree. So the empty tree is not a "black node" here, even though red-black tree convention often treats empty leaves as black. This means !isRed(t) does not imply isBlackNode(t): both are false for the empty tree. The contract essentially defines the predicate.

**Root-color contract for insert: returns makeBlack(insertRaw(tree, key: key, value: value)), guaranteeing a non-red root.** — `insert`
```swift
public func insert<Value: Equatable>(_ tree: RBTree<Value>, key: Int, value: Value) -> RBTree<Value>
  ensures \result == makeBlack(insertRaw(tree, key: key, value: value)) && !isRed(\result)
```
- Back-translation: For any tree, integer key and value, the result equals makeBlack applied to insertRaw(tree, key, value), and the result's root is not red (the result is either empty or a node that isRed rejects). The !isRed part adds nothing new: it already follows from the equality together with the contracts of makeBlack and isRed. The equality only relates insert to its helpers, likely mirroring the implementation. The contract itself does not say that the key is present afterwards, that the value is stored, that other entries are preserved, that the result is non-empty, that search-tree ordering holds, or that red-black invariants (no red-red, equal black height) hold. Any such property would depend on insertRaw, whose contract is not shown.

**Root-color contract for delete: returns makeBlack(del(tree, key: key)), guaranteeing a non-red root.** — `delete`
```swift
public func delete<Value: Equatable>(_ tree: RBTree<Value>, key: Int) -> RBTree<Value>
  ensures \result == makeBlack(del(tree, key: key)) && !isRed(\result)
```
- Back-translation: For any tree and integer key, the result equals makeBlack applied to del(tree, key), and the result's root is not red (the result may be empty). The !isRed part is redundant: it follows from the equality and the contracts of makeBlack and isRed. The equality only relates delete to its helper del, likely mirroring the implementation. The contract itself does not say that the key is absent afterwards, that other entries are preserved, what happens if the key was not present, or that search-tree ordering or red-black invariants (no red-red, equal black height) hold. Any such property would depend on del, whose contract is not shown.

