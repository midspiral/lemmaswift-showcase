// Machine-checked data-structure refinement, AVL balance preservation,
// and lossless undo/redo proofs for RopeCore.
// Verified against LemmaSwift-generated Rope.dfy and UndoEditor.dfy
// with zero axioms and zero `dafny audit` findings.

ghost function MaxInt(a: int, b: int): int
{
  if a >= b then a else b
}

// ============================================================================
// 1. Structural Length, Height & Flatten Invariants
// ============================================================================

lemma RopeHeightAndLengthFacts<E>(r: Rope<E>)
  requires Rope_isWellFormed(r)
  ensures Rope_length(r) == |Rope_flatten(r)|
  ensures Rope_length(r) >= 0
  ensures Rope_height(r) >= 0
  ensures Rope_height(r) == 0 <==> r.empty?
  ensures Rope_length(r) == 0 <==> r.empty?
  ensures Rope_isEmpty(r) <==> r.empty?
  ensures Rope_isEmpty(r) <==> |Rope_flatten(r)| == 0
  ensures r.branch? ==> Rope_height(r) >= 2
  decreases r
{
  match r {
    case empty() => {}
    case leaf(xs) => {}
    case branch(l, rt, lw, tot, h) => {
      RopeHeightAndLengthFacts(l);
      RopeHeightAndLengthFacts(rt);
    }
  }
}

// ============================================================================
// 2. Constructors, AVL Rotations & Balance
// ============================================================================

lemma RopeFromArrayRefines<E>(xs: seq<E>)
  ensures var r := Rope_fromArray(xs);
    Rope_isWellFormed(r)
    && Rope_isBalanced(r)
    && Rope_flatten(r) == xs
    && Rope_length(r) == |xs|
{}

lemma RopeMakeBranchRefines<E>(l: Rope<E>, r: Rope<E>)
  requires Rope_isWellFormed(l) && Rope_isWellFormed(r)
  ensures var res := Rope_makeBranch(l, r);
    Rope_isWellFormed(res)
    && Rope_flatten(res) == Rope_flatten(l) + Rope_flatten(r)
    && Rope_length(res) == Rope_length(l) + Rope_length(r)
    && (l.empty? ==> res == r)
    && (r.empty? ==> res == l)
    && (!l.empty? && !r.empty? ==>
      res == branch(l, r, Rope_length(l), Rope_length(l) + Rope_length(r), 1 + MaxInt(Rope_height(l), Rope_height(r)))
      && Rope_height(res) == 1 + MaxInt(Rope_height(l), Rope_height(r)))
{
  RopeHeightAndLengthFacts(l);
  RopeHeightAndLengthFacts(r);
}

lemma RopeMakeBranchBalanced<E>(l: Rope<E>, r: Rope<E>)
  requires Rope_isWellFormed(l) && Rope_isBalanced(l)
  requires Rope_isWellFormed(r) && Rope_isBalanced(r)
  requires l.empty? || r.empty? || (-1 <= Rope_height(l) - Rope_height(r) <= 1)
  ensures var res := Rope_makeBranch(l, r);
    Rope_isWellFormed(res)
    && Rope_isBalanced(res)
    && Rope_flatten(res) == Rope_flatten(l) + Rope_flatten(r)
    && (l.empty? ==> Rope_height(res) == Rope_height(r))
    && (r.empty? ==> Rope_height(res) == Rope_height(l))
    && (!l.empty? && !r.empty? ==> Rope_height(res) == 1 + MaxInt(Rope_height(l), Rope_height(r)))
{
  RopeMakeBranchRefines(l, r);
}

lemma RopeBalanceLeftHeavy<E>(l: Rope<E>, r: Rope<E>)
  requires Rope_isWellFormed(l) && Rope_isBalanced(l)
  requires Rope_isWellFormed(r) && Rope_isBalanced(r)
  requires Rope_height(l) == Rope_height(r) + 2
  ensures var res := Rope_balance(l, r);
    Rope_isWellFormed(res)
    && Rope_isBalanced(res)
    && Rope_flatten(res) == Rope_flatten(l) + Rope_flatten(r)
    && Rope_height(l) <= Rope_height(res) <= Rope_height(l) + 1
{
  RopeHeightAndLengthFacts(l);
  RopeHeightAndLengthFacts(r);
  assert l.branch?;
  var ll, lr := l.left, l.right;
  RopeHeightAndLengthFacts(ll);
  RopeHeightAndLengthFacts(lr);
  if r.empty? {
    // height(r) == 0, height(l) == 2 => height(ll) == 1 && height(lr) == 1 (neither can be empty).
    assert Rope_height(ll) == 1 && Rope_height(lr) == 1;
    assert Rope_makeBranch(l, r) == l;
    // rotateRight(l): ll has height 1 so ll is a leaf, rotateRight returns l unchanged.
    assert !ll.branch?;
    assert Rope_balance(l, r) == l;
    return;
  }
  if Rope_height(lr) > Rope_height(ll) {
    assert Rope_height(ll) >= 1 && Rope_height(lr) >= 2 && lr.branch?;
    var lrl, lrr := lr.left, lr.right;
    RopeHeightAndLengthFacts(lrl);
    RopeHeightAndLengthFacts(lrr);
    RopeMakeBranchBalanced(ll, lrl);
    var newL := Rope_makeBranch(ll, lrl);
    RopeMakeBranchBalanced(lrr, r);
    var newR := Rope_makeBranch(lrr, r);
    RopeMakeBranchRefines(newL, lrr);
    var rotL := Rope_rotateLeft(l);
    assert rotL == Rope_makeBranch(newL, lrr);
    RopeMakeBranchRefines(rotL, r);
    var joined := Rope_makeBranch(rotL, r);
    assert joined.branch? && joined.left == rotL && joined.right == r;
    assert rotL.branch? && rotL.left == newL && rotL.right == lrr;
    RopeMakeBranchBalanced(newL, newR);
    assert Rope_rotateRight(joined) == Rope_makeBranch(newL, newR);
    assert Rope_balance(l, r) == Rope_makeBranch(newL, newR);
  } else {
    RopeMakeBranchBalanced(lr, r);
    var newR := Rope_makeBranch(lr, r);
    RopeMakeBranchBalanced(ll, newR);
    RopeMakeBranchRefines(l, r);
    var joined := Rope_makeBranch(l, r);
    assert joined.branch? && joined.left == l && joined.right == r;
    assert Rope_rotateRight(joined) == Rope_makeBranch(ll, newR);
    assert Rope_balance(l, r) == Rope_makeBranch(ll, newR);
  }
}

lemma RopeBalanceRightHeavy<E>(l: Rope<E>, r: Rope<E>)
  requires Rope_isWellFormed(l) && Rope_isBalanced(l)
  requires Rope_isWellFormed(r) && Rope_isBalanced(r)
  requires Rope_height(r) == Rope_height(l) + 2
  ensures var res := Rope_balance(l, r);
    Rope_isWellFormed(res)
    && Rope_isBalanced(res)
    && Rope_flatten(res) == Rope_flatten(l) + Rope_flatten(r)
    && Rope_height(r) <= Rope_height(res) <= Rope_height(r) + 1
{
  RopeHeightAndLengthFacts(l);
  RopeHeightAndLengthFacts(r);
  assert r.branch?;
  var rl, rr := r.left, r.right;
  RopeHeightAndLengthFacts(rl);
  RopeHeightAndLengthFacts(rr);
  if l.empty? {
    assert Rope_height(rl) == 1 && Rope_height(rr) == 1;
    assert Rope_makeBranch(l, r) == r;
    assert !rr.branch?;
    assert Rope_balance(l, r) == r;
    return;
  }
  if Rope_height(rl) > Rope_height(rr) {
    assert Rope_height(rr) >= 1 && Rope_height(rl) >= 2 && rl.branch?;
    var rll, rlr := rl.left, rl.right;
    RopeHeightAndLengthFacts(rll);
    RopeHeightAndLengthFacts(rlr);
    RopeMakeBranchBalanced(l, rll);
    var newL := Rope_makeBranch(l, rll);
    RopeMakeBranchBalanced(rlr, rr);
    var newR := Rope_makeBranch(rlr, rr);
    RopeMakeBranchRefines(rll, newR);
    var rotR := Rope_rotateRight(r);
    assert rotR == Rope_makeBranch(rll, newR);
    RopeMakeBranchRefines(l, rotR);
    var joined := Rope_makeBranch(l, rotR);
    assert joined.branch? && joined.left == l && joined.right == rotR;
    assert rotR.branch? && rotR.left == rll && rotR.right == newR;
    RopeMakeBranchBalanced(newL, newR);
    assert Rope_rotateLeft(joined) == Rope_makeBranch(newL, newR);
    assert Rope_balance(l, r) == Rope_makeBranch(newL, newR);
  } else {
    RopeMakeBranchBalanced(l, rl);
    var newL := Rope_makeBranch(l, rl);
    RopeMakeBranchBalanced(newL, rr);
    RopeMakeBranchRefines(l, r);
    var joined := Rope_makeBranch(l, r);
    assert joined.branch? && joined.left == l && joined.right == r;
    assert Rope_rotateLeft(joined) == Rope_makeBranch(newL, rr);
    assert Rope_balance(l, r) == Rope_makeBranch(newL, rr);
  }
}

lemma RopeBalanceRefinesAndBalances<E>(l: Rope<E>, r: Rope<E>)
  requires Rope_isWellFormed(l) && Rope_isBalanced(l)
  requires Rope_isWellFormed(r) && Rope_isBalanced(r)
  requires -2 <= Rope_height(l) - Rope_height(r) <= 2
  ensures var res := Rope_balance(l, r);
    Rope_isWellFormed(res)
    && Rope_isBalanced(res)
    && Rope_flatten(res) == Rope_flatten(l) + Rope_flatten(r)
    && MaxInt(Rope_height(l), Rope_height(r)) <= Rope_height(res) <= MaxInt(Rope_height(l), Rope_height(r)) + 1
    && (!l.empty? && !r.empty? && -1 <= Rope_height(l) - Rope_height(r) <= 1 ==>
        Rope_height(res) == 1 + MaxInt(Rope_height(l), Rope_height(r)))
{
  var diff := Rope_height(l) - Rope_height(r);
  if diff == 2 {
    RopeBalanceLeftHeavy(l, r);
  } else if diff == -2 {
    RopeBalanceRightHeavy(l, r);
  } else {
    RopeHeightAndLengthFacts(l);
    RopeHeightAndLengthFacts(r);
    RopeMakeBranchBalanced(l, r);
    assert Rope_balance(l, r) == Rope_makeBranch(l, r);
  }
}

// ============================================================================
// 3. Adams/Tarjan AVL Join (Rope_concat)
// ============================================================================

lemma RopeConcatEmptyUnfold<E>(a: Rope<E>, b: Rope<E>)
  requires Rope_isWellFormed(a) && Rope_isWellFormed(b)
  ensures a.empty? ==> Rope_concat(a, b) == b
  ensures !a.empty? && b.empty? ==> Rope_concat(a, b) == a
{
  RopeHeightAndLengthFacts(a);
  RopeHeightAndLengthFacts(b);
}

lemma RopeConcatLeftUnfold<E>(a: Rope<E>, b: Rope<E>)
  requires Rope_isWellFormed(a) && Rope_isWellFormed(b)
  requires !a.empty? && !b.empty? && Rope_height(a) > Rope_height(b) + 1
  ensures a.branch?
  ensures Rope_concat(a, b) == Rope_balance(a.left, Rope_concat(a.right, b))
{
  RopeHeightAndLengthFacts(a);
  RopeHeightAndLengthFacts(b);
}

lemma RopeConcatRightUnfold<E>(a: Rope<E>, b: Rope<E>)
  requires Rope_isWellFormed(a) && Rope_isWellFormed(b)
  requires !a.empty? && !b.empty? && Rope_height(b) > Rope_height(a) + 1
  ensures b.branch?
  ensures Rope_concat(a, b) == Rope_balance(Rope_concat(a, b.left), b.right)
{
  RopeHeightAndLengthFacts(a);
  RopeHeightAndLengthFacts(b);
}

lemma RopeConcatBalancedUnfold<E>(a: Rope<E>, b: Rope<E>)
  requires Rope_isWellFormed(a) && Rope_isWellFormed(b)
  requires !a.empty? && !b.empty? && -1 <= Rope_height(a) - Rope_height(b) <= 1
  ensures Rope_concat(a, b) == Rope_makeBranch(a, b)
{
  RopeHeightAndLengthFacts(a);
  RopeHeightAndLengthFacts(b);
}

lemma RopeConcatHeightStep<E>(a: Rope<E>, b: Rope<E>)
  requires Rope_isWellFormed(a) && Rope_isBalanced(a) && a.branch?
  requires Rope_isWellFormed(b) && Rope_isBalanced(b) && !b.empty?
  requires Rope_height(a) > Rope_height(b) + 1
  ensures Rope_isWellFormed(a.left) && Rope_isBalanced(a.left)
  ensures Rope_isWellFormed(a.right) && Rope_isBalanced(a.right)
  ensures Rope_flatten(a) == Rope_flatten(a.left) + Rope_flatten(a.right)
  ensures Rope_height(a) == 1 + MaxInt(Rope_height(a.left), Rope_height(a.right))
  ensures -1 <= Rope_height(a.left) - Rope_height(a.right) <= 1
  ensures Rope_height(a.right) >= Rope_height(b)
{
  RopeHeightAndLengthFacts(a);
  RopeHeightAndLengthFacts(a.left);
  RopeHeightAndLengthFacts(a.right);
  RopeHeightAndLengthFacts(b);
}

lemma RopeConcatHeightStepRight<E>(a: Rope<E>, b: Rope<E>)
  requires Rope_isWellFormed(a) && Rope_isBalanced(a) && !a.empty?
  requires Rope_isWellFormed(b) && Rope_isBalanced(b) && b.branch?
  requires Rope_height(b) > Rope_height(a) + 1
  ensures Rope_isWellFormed(b.left) && Rope_isBalanced(b.left)
  ensures Rope_isWellFormed(b.right) && Rope_isBalanced(b.right)
  ensures Rope_flatten(b) == Rope_flatten(b.left) + Rope_flatten(b.right)
  ensures Rope_height(b) == 1 + MaxInt(Rope_height(b.left), Rope_height(b.right))
  ensures -1 <= Rope_height(b.left) - Rope_height(b.right) <= 1
  ensures Rope_height(b.left) >= Rope_height(a)
{
  RopeHeightAndLengthFacts(a);
  RopeHeightAndLengthFacts(b);
  RopeHeightAndLengthFacts(b.left);
  RopeHeightAndLengthFacts(b.right);
}

lemma {:isolate_assertions} RopeConcatRefinesAndBalances<E>(a: Rope<E>, b: Rope<E>)
  requires Rope_isWellFormed(a) && Rope_isBalanced(a)
  requires Rope_isWellFormed(b) && Rope_isBalanced(b)
  ensures var res := Rope_concat(a, b);
    Rope_isWellFormed(res)
    && Rope_isBalanced(res)
    && Rope_flatten(res) == Rope_flatten(a) + Rope_flatten(b)
    && MaxInt(Rope_height(a), Rope_height(b)) <= Rope_height(res) <= MaxInt(Rope_height(a), Rope_height(b)) + 1
  decreases a, b
{
  RopeHeightAndLengthFacts(a);
  RopeHeightAndLengthFacts(b);
  if a.empty? {
    RopeConcatEmptyUnfold(a, b);
  } else if b.empty? {
    RopeConcatEmptyUnfold(a, b);
  } else if Rope_height(a) > Rope_height(b) + 1 {
    RopeConcatLeftUnfold(a, b);
    RopeConcatHeightStep(a, b);
    RopeConcatRefinesAndBalances(a.right, b);
    var rc := Rope_concat(a.right, b);
    RopeHeightAndLengthFacts(a.left);
    RopeHeightAndLengthFacts(rc);
    assert !a.left.empty? && !rc.empty?;
    RopeBalanceRefinesAndBalances(a.left, rc);
    calc == {
      Rope_flatten(Rope_concat(a, b));
      Rope_flatten(Rope_balance(a.left, rc));
      Rope_flatten(a.left) + Rope_flatten(rc);
      Rope_flatten(a.left) + (Rope_flatten(a.right) + Rope_flatten(b));
      (Rope_flatten(a.left) + Rope_flatten(a.right)) + Rope_flatten(b);
      Rope_flatten(a) + Rope_flatten(b);
    }
  } else if Rope_height(b) > Rope_height(a) + 1 {
    RopeConcatRightUnfold(a, b);
    RopeConcatHeightStepRight(a, b);
    RopeConcatRefinesAndBalances(a, b.left);
    var lc := Rope_concat(a, b.left);
    RopeHeightAndLengthFacts(lc);
    RopeHeightAndLengthFacts(b.right);
    assert !lc.empty? && !b.right.empty?;
    RopeBalanceRefinesAndBalances(lc, b.right);
    calc == {
      Rope_flatten(Rope_concat(a, b));
      Rope_flatten(Rope_balance(lc, b.right));
      Rope_flatten(lc) + Rope_flatten(b.right);
      (Rope_flatten(a) + Rope_flatten(b.left)) + Rope_flatten(b.right);
      Rope_flatten(a) + (Rope_flatten(b.left) + Rope_flatten(b.right));
      Rope_flatten(a) + Rope_flatten(b);
    }
  } else {
    RopeConcatBalancedUnfold(a, b);
    RopeMakeBranchBalanced(a, b);
  }
}

// ============================================================================
// 4. O(log n) Indexed Element Access Refinement
// ============================================================================

lemma RopeElementAtRefines<E>(r: Rope<E>, index: int)
  requires Rope_isWellFormed(r)
  ensures Rope_length(r) == |Rope_flatten(r)|
  ensures 0 <= index < Rope_length(r) ==> Rope_element(r, index) == Some(Rope_flatten(r)[index])
  ensures (index < 0 || index >= Rope_length(r)) ==> Rope_element(r, index) == None
  decreases r
{
  RopeHeightAndLengthFacts(r);
  if index < 0 || index >= Rope_length(r) {
    return;
  }
  match r {
    case empty() => {}
    case leaf(xs) => {}
    case branch(l, rt, lw, _, _) => {
      RopeHeightAndLengthFacts(l);
      RopeHeightAndLengthFacts(rt);
      if index < lw {
        RopeElementAtRefines(l, index);
      } else {
        RopeElementAtRefines(rt, index - lw);
      }
    }
  }
}

// ============================================================================
// 5. O(log n) Split, Insert & Delete Refinement + AVL Balance
// ============================================================================

lemma RopeSplitRefinesAndBalances<E>(r: Rope<E>, index: int)
  requires Rope_isWellFormed(r) && Rope_isBalanced(r)
  requires 0 <= index <= Rope_length(r)
  ensures Rope_length(r) == |Rope_flatten(r)|
  ensures var res := Rope_split(r, index);
    Rope_isWellFormed(res.0) && Rope_isBalanced(res.0)
    && Rope_isWellFormed(res.1) && Rope_isBalanced(res.1)
    && Rope_flatten(res.0) == Rope_flatten(r)[..index]
    && Rope_flatten(res.1) == Rope_flatten(r)[index..]
  decreases r
{
  RopeHeightAndLengthFacts(r);
  if index == 0 || index == Rope_length(r) {
    return;
  }
  match r {
    case empty() => {}
    case leaf(xs) => {
      RopeFromArrayRefines(xs[0..index]);
      RopeFromArrayRefines(xs[index..|xs|]);
    }
    case branch(l, rt, lw, _, _) => {
      RopeHeightAndLengthFacts(l);
      RopeHeightAndLengthFacts(rt);
      if index < lw {
        RopeSplitRefinesAndBalances(l, index);
        var (ll, lr) := Rope_split(l, index);
        RopeConcatRefinesAndBalances(lr, rt);
      } else if index == lw {
        assert Rope_flatten(r)[..index] == Rope_flatten(l);
        assert Rope_flatten(r)[index..] == Rope_flatten(rt);
      } else {
        RopeSplitRefinesAndBalances(rt, index - lw);
        var (rl, rr) := Rope_split(rt, index - lw);
        RopeConcatRefinesAndBalances(l, rl);
      }
    }
  }
}

lemma RopeInsertRefinesAndBalances<E>(r: Rope<E>, chunk: seq<E>, index: int)
  requires Rope_isWellFormed(r) && Rope_isBalanced(r)
  requires 0 <= index <= Rope_length(r)
  ensures Rope_length(r) == |Rope_flatten(r)|
  ensures var res := Rope_insert(r, chunk, index);
    Rope_isWellFormed(res)
    && Rope_isBalanced(res)
    && Rope_flatten(res) == Rope_flatten(r)[..index] + chunk + Rope_flatten(r)[index..]
    && Rope_length(res) == Rope_length(r) + |chunk|
{
  RopeHeightAndLengthFacts(r);
  if |chunk| == 0 {
    return;
  }
  RopeSplitRefinesAndBalances(r, index);
  var (prefix, suffix) := Rope_split(r, index);
  RopeFromArrayRefines(chunk);
  var mid := Rope_fromArray(chunk);
  RopeConcatRefinesAndBalances(prefix, mid);
  RopeConcatRefinesAndBalances(Rope_concat(prefix, mid), suffix);
  RopeHeightAndLengthFacts(Rope_insert(r, chunk, index));
}

lemma RopeDeleteRefinesAndBalances<E>(r: Rope<E>, start: int, count: int)
  requires Rope_isWellFormed(r) && Rope_isBalanced(r)
  requires 0 <= start && 0 <= count && start + count <= Rope_length(r)
  ensures Rope_length(r) == |Rope_flatten(r)|
  ensures var res := Rope_delete(r, start, count);
    Rope_isWellFormed(res)
    && Rope_isBalanced(res)
    && Rope_flatten(res) == Rope_flatten(r)[..start] + Rope_flatten(r)[(start + count)..]
    && Rope_length(res) == Rope_length(r) - count
{
  RopeHeightAndLengthFacts(r);
  if count == 0 {
    return;
  }
  RopeSplitRefinesAndBalances(r, start);
  var (prefix, _) := Rope_split(r, start);
  RopeSplitRefinesAndBalances(r, start + count);
  var (_, suffix) := Rope_split(r, start + count);
  RopeConcatRefinesAndBalances(prefix, suffix);
  RopeHeightAndLengthFacts(Rope_delete(r, start, count));
}

// ============================================================================
// 6. UndoEditor Validity Preservation & Lossless Undo/Redo Round-Trip
// ============================================================================

lemma UndoEditorEmptyIsValid<E>()
  ensures UndoEditor_isValid(UndoEditor_empty<E>())
{}

lemma UndoEditorInsertPreservesValidAndRefines<E>(ed: UndoEditor<E>, chunk: seq<E>, index: int)
  requires UndoEditor_isValid(ed)
  requires 0 <= index <= Rope_length(ed.current)
  ensures Rope_length(ed.current) == |Rope_flatten(ed.current)|
  ensures var next := UndoEditor_insert(ed, chunk, index);
    UndoEditor_isValid(next)
    && Rope_flatten(next.current) == Rope_flatten(ed.current)[..index] + chunk + Rope_flatten(ed.current)[index..]
    && (|chunk| > 0 ==> next.redoStack == [] && |next.undoStack| == |ed.undoStack| + 1)
{
  RopeInsertRefinesAndBalances(ed.current, chunk, index);
}

lemma UndoEditorDeletePreservesValidAndRefines<E>(ed: UndoEditor<E>, start: int, count: int)
  requires UndoEditor_isValid(ed)
  requires 0 <= start && 0 <= count && start + count <= Rope_length(ed.current)
  ensures Rope_length(ed.current) == |Rope_flatten(ed.current)|
  ensures var next := UndoEditor_delete(ed, start, count);
    UndoEditor_isValid(next)
    && Rope_flatten(next.current) == Rope_flatten(ed.current)[..start] + Rope_flatten(ed.current)[(start + count)..]
    && (count > 0 ==> next.redoStack == [] && |next.undoStack| == |ed.undoStack| + 1)
{
  RopeDeleteRefinesAndBalances(ed.current, start, count);
}

lemma UndoEditorUndoPreservesValid<E>(ed: UndoEditor<E>)
  requires UndoEditor_isValid(ed)
  ensures UndoEditor_isValid(UndoEditor_undo(ed))
{
  if |ed.undoStack| > 0 {
    var prev := ed.undoStack[|ed.undoStack| - 1];
    RopeHeightAndLengthFacts(prev);
  }
}

lemma UndoEditorRedoPreservesValid<E>(ed: UndoEditor<E>)
  requires UndoEditor_isValid(ed)
  ensures UndoEditor_isValid(UndoEditor_redo(ed))
{
  if |ed.redoStack| > 0 {
    var restored := ed.redoStack[|ed.redoStack| - 1];
    RopeHeightAndLengthFacts(restored);
  }
}

lemma UndoEditorInsertUndoRedoRoundTrip<E>(ed: UndoEditor<E>, chunk: seq<E>, index: int)
  requires UndoEditor_isValid(ed)
  requires 0 <= index <= Rope_length(ed.current)
  requires |chunk| > 0
  ensures var edited := UndoEditor_insert(ed, chunk, index);
    UndoEditor_isValid(edited)
    && UndoEditor_isValid(UndoEditor_undo(edited))
    && UndoEditor_undo(edited).current == ed.current
    && UndoEditor_redo(UndoEditor_undo(edited)).current == edited.current
{
  UndoEditorInsertPreservesValidAndRefines(ed, chunk, index);
  var edited := UndoEditor_insert(ed, chunk, index);
  UndoEditorUndoPreservesValid(edited);
  var undone := UndoEditor_undo(edited);
  assert undone.current == ed.current;
  assert undone.redoStack == [edited.current];
  UndoEditorRedoPreservesValid(undone);
}

lemma UndoEditorDeleteUndoRedoRoundTrip<E>(ed: UndoEditor<E>, start: int, count: int)
  requires UndoEditor_isValid(ed)
  requires 0 <= start && 0 < count && start + count <= Rope_length(ed.current)
  ensures var edited := UndoEditor_delete(ed, start, count);
    UndoEditor_isValid(edited)
    && UndoEditor_isValid(UndoEditor_undo(edited))
    && UndoEditor_undo(edited).current == ed.current
    && UndoEditor_redo(UndoEditor_undo(edited)).current == edited.current
{
  UndoEditorDeletePreservesValidAndRefines(ed, start, count);
  var edited := UndoEditor_delete(ed, start, count);
  UndoEditorUndoPreservesValid(edited);
  var undone := UndoEditor_undo(edited);
  assert undone.current == ed.current;
  assert undone.redoStack == [edited.current];
  UndoEditorRedoPreservesValid(undone);
}
