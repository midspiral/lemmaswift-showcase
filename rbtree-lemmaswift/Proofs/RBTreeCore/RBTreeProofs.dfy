// Authored formal proofs for RBTreeCore (zero axioms, 0 dafny audit findings).
// Proves strict BST ordering, full Red-Black invariants (no red-red, uniform black-height,
// black root), and exact refinement against Dafny map<int, Value> for lookup, Okasaki insert,
// and Kahrs delete.

ghost function ToMap<V>(t: RBTree<V>): map<int, V> {
  match t {
    case empty() => map[]
    case node(_, l, k, v, r) => ToMap(l) + map[k := v] + ToMap(r)
  }
}

ghost predicate AllLess<V>(m: map<int, V>, bound: int) {
  forall k :: k in m ==> k < bound
}

ghost predicate AllGreater<V>(m: map<int, V>, bound: int) {
  forall k :: k in m ==> k > bound
}

ghost predicate IsBST<V>(t: RBTree<V>) {
  match t {
    case empty() => true
    case node(_, l, k, _, r) =>
      IsBST(l) && IsBST(r) && AllLess(ToMap(l), k) && AllGreater(ToMap(r), k)
  }
}

ghost function BlackHeight<V>(t: RBTree<V>): nat {
  match t {
    case empty() => 0
    case node(c, l, _, _, _) => BlackHeight(l) + (if c == black() then 1 else 0)
  }
}

ghost predicate IsRB<V>(t: RBTree<V>, bh: nat) {
  match t {
    case empty() => bh == 0
    case node(c, l, _, _, r) =>
      (c == red() ==> !isRed(l) && !isRed(r) && IsRB(l, bh) && IsRB(r, bh))
      && (c == black() ==> bh > 0 && IsRB(l, bh - 1) && IsRB(r, bh - 1))
  }
}

// Allows a single red-red violation at the root (children are valid RB trees of equal black height).
ghost predicate AlmostRB<V>(t: RBTree<V>, bh: nat) {
  match t {
    case empty() => bh == 0
    case node(c, l, _, _, r) =>
      (c == red() ==> IsRB(l, bh) && IsRB(r, bh))
      && (c == black() ==> bh > 0 && IsRB(l, bh - 1) && IsRB(r, bh - 1))
  }
}

ghost predicate ValidRB<V>(t: RBTree<V>) {
  IsBST(t) && !isRed(t) && IsRB(t, BlackHeight(t))
}

lemma UnfoldBST<V>(t: RBTree<V>)
  requires t.node? && IsBST(t)
  ensures IsBST(t.value1) && IsBST(t.value4)
  ensures AllLess(ToMap(t.value1), t.value2) && AllGreater(ToMap(t.value4), t.value2)
  ensures t.value2 in ToMap(t)
  ensures forall x :: x in ToMap(t.value1) ==> x < t.value2 && x in ToMap(t)
  ensures forall x :: x in ToMap(t.value4) ==> x > t.value2 && x in ToMap(t)
{}

lemma IsRBBlackHeight<V>(t: RBTree<V>, bh: nat)
  requires IsRB(t, bh)
  ensures BlackHeight(t) == bh
{
  match t {
    case empty() => {}
    case node(c, l, _, _, _) => {
      if c == red() {
        IsRBBlackHeight(l, bh);
      } else {
        IsRBBlackHeight(l, bh - 1);
      }
    }
  }
}

lemma LookupRefinesMap<V>(t: RBTree<V>, key: int)
  requires IsBST(t)
  ensures lookup(t, key) == (if key in ToMap(t) then Some(ToMap(t)[key]) else None)
{
  match t {
    case empty() => {}
    case node(_, l, k, v, r) => {
      if key < k {
        LookupRefinesMap(l, key);
        assert key !in ToMap(r);
      } else if key > k {
        LookupRefinesMap(r, key);
        assert key !in ToMap(l);
      } else {
        assert key !in ToMap(l) && key !in ToMap(r);
      }
    }
  }
}

lemma MakeBlackSpec<V>(t: RBTree<V>, bh: nat)
  requires IsBST(t) && AlmostRB(t, bh)
  ensures ValidRB(makeBlack(t))
  ensures ToMap(makeBlack(t)) == ToMap(t)
{
  match t {
    case empty() => {}
    case node(c, l, k, v, r) => {
      if c == red() {
        assert IsRB(makeBlack(t), bh + 1);
        IsRBBlackHeight(makeBlack(t), bh + 1);
      } else {
        assert IsRB(makeBlack(t), bh);
        IsRBBlackHeight(makeBlack(t), bh);
      }
    }
  }
}

lemma {:isolate_assertions} BalanceRightSpec<V>(
  l: RBTree<V>, k: int, v: V, r: RBTree<V>, bh: nat
)
  requires IsBST(l) && IsBST(r) && AllLess(ToMap(l), k) && AllGreater(ToMap(r), k)
  requires IsRB(l, bh) && AlmostRB(r, bh)
  ensures IsBST(balanceRight(l, k, v, r))
  ensures ToMap(balanceRight(l, k, v, r)) == ToMap(l) + map[k := v] + ToMap(r)
  ensures IsRB(balanceRight(l, k, v, r), bh + 1)
{
  match r {
    case empty() => { return; }
    case node(rc, rl, rx, rv, rr) => {
      UnfoldBST(r);
      if rc == red() {
        match rl {
          case node(rlc, b, yx, yv, c) => {
            UnfoldBST(rl);
            if rlc == red() {
              var leftN := node(black(), l, k, v, b);
              var rightN := node(black(), c, rx, rv, rr);
              var res := node(red(), leftN, yx, yv, rightN);
              assert balanceRight(l, k, v, r) == res;
              assert IsBST(leftN) && IsBST(rightN);
              assert AllLess(ToMap(leftN), yx) && AllGreater(ToMap(rightN), yx);
              assert IsBST(res);
              assert IsRB(leftN, bh + 1) && IsRB(rightN, bh + 1);
              assert IsRB(res, bh + 1);
              assert ToMap(res) == ToMap(l) + map[k := v] + ToMap(r);
              return;
            }
          }
          case empty() => {}
        }
        match rr {
          case node(rrc, c, zx, zv, d) => {
            UnfoldBST(rr);
            if rrc == red() {
              var leftN := node(black(), l, k, v, rl);
              var rightN := node(black(), c, zx, zv, d);
              var res := node(red(), leftN, rx, rv, rightN);
              assert balanceRight(l, k, v, r) == res;
              assert IsBST(leftN) && IsBST(rightN);
              assert AllLess(ToMap(leftN), rx) && AllGreater(ToMap(rightN), rx);
              assert IsBST(res);
              assert IsRB(leftN, bh + 1) && IsRB(rightN, bh + 1);
              assert IsRB(res, bh + 1);
              assert ToMap(res) == ToMap(l) + map[k := v] + ToMap(r);
              return;
            }
          }
          case empty() => {}
        }
        var res := node(black(), l, k, v, r);
        assert balanceRight(l, k, v, r) == res;
        assert IsRB(r, bh);
        assert IsRB(res, bh + 1);
        return;
      }
      var res := node(black(), l, k, v, r);
      assert balanceRight(l, k, v, r) == res;
      assert IsRB(res, bh + 1);
      return;
    }
  }
}

lemma {:isolate_assertions} BalanceSpec<V>(
  c: RBColor, l: RBTree<V>, k: int, v: V, r: RBTree<V>, bh: nat
)
  requires IsBST(l) && IsBST(r) && AllLess(ToMap(l), k) && AllGreater(ToMap(r), k)
  requires (c == red() ==> IsRB(l, bh) && IsRB(r, bh))
  requires (c == black() ==> (AlmostRB(l, bh) && IsRB(r, bh)) || (IsRB(l, bh) && AlmostRB(r, bh)))
  ensures IsBST(balance(c, l, k, v, r))
  ensures ToMap(balance(c, l, k, v, r)) == ToMap(l) + map[k := v] + ToMap(r)
  ensures c == red() ==> AlmostRB(balance(c, l, k, v, r), bh)
  ensures c == black() ==> IsRB(balance(c, l, k, v, r), bh + 1)
{
  if c == red() {
    return;
  }
  match l {
    case empty() => {
      BalanceRightSpec(l, k, v, r, bh);
      return;
    }
    case node(lc, ll, lx, lv, lr) => {
      UnfoldBST(l);
      if lc == red() {
        match ll {
          case node(llc, a, ax, av, b) => {
            UnfoldBST(ll);
            if llc == red() {
              var leftN := node(black(), a, ax, av, b);
              var rightN := node(black(), lr, k, v, r);
              var res := node(red(), leftN, lx, lv, rightN);
              assert balance(c, l, k, v, r) == res;
              assert IsBST(leftN) && IsBST(rightN);
              assert AllLess(ToMap(leftN), lx) && AllGreater(ToMap(rightN), lx);
              assert IsBST(res);
              assert IsRB(leftN, bh + 1) && IsRB(rightN, bh + 1);
              assert IsRB(res, bh + 1);
              assert ToMap(res) == ToMap(l) + map[k := v] + ToMap(r);
              return;
            }
          }
          case empty() => {}
        }
        match lr {
          case node(lrc, b, yx, yv, cc) => {
            UnfoldBST(lr);
            if lrc == red() {
              var leftN := node(black(), ll, lx, lv, b);
              var rightN := node(black(), cc, k, v, r);
              var res := node(red(), leftN, yx, yv, rightN);
              assert balance(c, l, k, v, r) == res;
              assert IsBST(leftN) && IsBST(rightN);
              assert AllLess(ToMap(leftN), yx) && AllGreater(ToMap(rightN), yx);
              assert IsBST(res);
              assert IsRB(leftN, bh + 1) && IsRB(rightN, bh + 1);
              assert IsRB(res, bh + 1);
              assert ToMap(res) == ToMap(l) + map[k := v] + ToMap(r);
              return;
            }
          }
          case empty() => {}
        }
        assert IsRB(l, bh);
        BalanceRightSpec(l, k, v, r, bh);
        return;
      }
      assert IsRB(l, bh);
      BalanceRightSpec(l, k, v, r, bh);
      return;
    }
  }
}

lemma InsertRawSpec<V>(t: RBTree<V>, key: int, value: V, bh: nat)
  requires IsBST(t) && IsRB(t, bh)
  ensures IsBST(insertRaw(t, key, value))
  ensures ToMap(insertRaw(t, key, value)) == ToMap(t)[key := value]
  ensures isRed(t) ==> AlmostRB(insertRaw(t, key, value), bh)
  ensures !isRed(t) ==> IsRB(insertRaw(t, key, value), bh)
{
  match t {
    case empty() => {}
    case node(c, l, k, v, r) => {
      var childBh: nat := if c == red() then bh else bh - 1;
      if key < k {
        InsertRawSpec(l, key, value, childBh);
        var l' := insertRaw(l, key, value);
        assert AllLess(ToMap(l'), k);
        BalanceSpec(c, l', k, v, r, childBh);
        assert ToMap(l') + map[k := v] + ToMap(r) == ToMap(t)[key := value];
      } else if key > k {
        InsertRawSpec(r, key, value, childBh);
        var r' := insertRaw(r, key, value);
        assert AllGreater(ToMap(r'), k);
        BalanceSpec(c, l, k, v, r', childBh);
        assert ToMap(l) + map[k := v] + ToMap(r') == ToMap(t)[key := value];
      } else {
        assert ToMap(node(c, l, k, value, r)) == ToMap(t)[key := value];
      }
    }
  }
}

lemma InsertPreservesRBAndRefinesMap<V>(t: RBTree<V>, key: int, value: V)
  requires ValidRB(t)
  ensures ValidRB(insert(t, key, value))
  ensures ToMap(insert(t, key, value)) == ToMap(t)[key := value]
{
  var bh := BlackHeight(t);
  InsertRawSpec(t, key, value, bh);
  MakeBlackSpec(insertRaw(t, key, value), bh);
}

lemma {:isolate_assertions} BalLeftSpec<V>(
  l: RBTree<V>, k: int, v: V, r: RBTree<V>, bh: nat
)
  requires bh >= 1
  requires IsBST(l) && IsBST(r) && AllLess(ToMap(l), k) && AllGreater(ToMap(r), k)
  requires AlmostRB(l, bh - 1) && IsRB(r, bh)
  ensures IsBST(balLeft(l, k, v, r))
  ensures ToMap(balLeft(l, k, v, r)) == ToMap(l) + map[k := v] + ToMap(r)
  ensures !isRed(r) ==> IsRB(balLeft(l, k, v, r), bh)
  ensures isRed(r) ==> AlmostRB(balLeft(l, k, v, r), bh)
{
  match l {
    case node(lc, a, ax, av, b) => {
      if lc == red() {
        var lBlk := node(black(), a, ax, av, b);
        var res := node(red(), lBlk, k, v, r);
        assert balLeft(l, k, v, r) == res;
        assert IsRB(lBlk, bh) && IsBST(lBlk) && ToMap(lBlk) == ToMap(l);
        assert ToMap(res) == ToMap(l) + map[k := v] + ToMap(r);
        assert IsBST(res);
        if !isRed(r) { assert IsRB(res, bh); } else { assert AlmostRB(res, bh); }
        return;
      }
    }
    case empty() => {}
  }
  assert IsRB(l, bh - 1);
  match r {
    case empty() => { return; }
    case node(rc, rl, rx, rv, rr) => {
      UnfoldBST(r);
      if rc == black() {
        var rRed := node(red(), rl, rx, rv, rr);
        assert AlmostRB(rRed, bh - 1) && IsBST(rRed) && ToMap(rRed) == ToMap(r);
        BalanceSpec(black(), l, k, v, rRed, bh - 1);
        return;
      }
      assert !isRed(rl) && !isRed(rr) && IsRB(rl, bh) && IsRB(rr, bh);
      match rl {
        case empty() => { return; }
        case node(rlc, b, yx, yv, c) => {
          UnfoldBST(rl);
          assert rlc == black();
          assert IsRB(b, bh - 1) && IsRB(c, bh - 1);
          assert rr.node? && rr.value0 == black();
          var rrRed := makeRed(rr);
          assert AlmostRB(rrRed, bh - 1) && IsBST(rrRed) && ToMap(rrRed) == ToMap(rr);
          assert AllLess(ToMap(c), rx) && AllGreater(ToMap(rrRed), rx);
          BalanceSpec(black(), c, rx, rv, rrRed, bh - 1);
          var rightBal := balance(black(), c, rx, rv, rrRed);
          var leftNode := node(black(), l, k, v, b);
          var res := node(red(), leftNode, yx, yv, rightBal);
          assert balLeft(l, k, v, r) == res;
          assert IsRB(leftNode, bh) && IsRB(rightBal, bh);
          assert IsBST(leftNode) && IsBST(rightBal);
          assert AllLess(ToMap(leftNode), yx) && AllGreater(ToMap(rightBal), yx);
          assert ToMap(res) == ToMap(l) + map[k := v] + ToMap(r);
          assert IsBST(res);
          assert AlmostRB(res, bh);
          return;
        }
      }
    }
  }
}

lemma {:isolate_assertions} BalRightSpec<V>(
  l: RBTree<V>, k: int, v: V, r: RBTree<V>, bh: nat
)
  requires bh >= 1
  requires IsBST(l) && IsBST(r) && AllLess(ToMap(l), k) && AllGreater(ToMap(r), k)
  requires IsRB(l, bh) && AlmostRB(r, bh - 1)
  ensures IsBST(balRight(l, k, v, r))
  ensures ToMap(balRight(l, k, v, r)) == ToMap(l) + map[k := v] + ToMap(r)
  ensures !isRed(l) ==> IsRB(balRight(l, k, v, r), bh)
  ensures isRed(l) ==> AlmostRB(balRight(l, k, v, r), bh)
{
  match r {
    case node(rc, a, ax, av, b) => {
      if rc == red() {
        var rBlk := node(black(), a, ax, av, b);
        var res := node(red(), l, k, v, rBlk);
        assert balRight(l, k, v, r) == res;
        assert IsRB(rBlk, bh) && IsBST(rBlk) && ToMap(rBlk) == ToMap(r);
        assert ToMap(res) == ToMap(l) + map[k := v] + ToMap(r);
        assert IsBST(res);
        if !isRed(l) { assert IsRB(res, bh); } else { assert AlmostRB(res, bh); }
        return;
      }
    }
    case empty() => {}
  }
  assert IsRB(r, bh - 1);
  match l {
    case empty() => { return; }
    case node(lc, ll, lx, lv, lr) => {
      UnfoldBST(l);
      if lc == black() {
        var lRed := node(red(), ll, lx, lv, lr);
        assert AlmostRB(lRed, bh - 1) && IsBST(lRed) && ToMap(lRed) == ToMap(l);
        BalanceSpec(black(), lRed, k, v, r, bh - 1);
        return;
      }
      assert !isRed(ll) && !isRed(lr) && IsRB(ll, bh) && IsRB(lr, bh);
      match lr {
        case empty() => { return; }
        case node(lrc, b, yx, yv, c) => {
          UnfoldBST(lr);
          assert lrc == black();
          assert IsRB(b, bh - 1) && IsRB(c, bh - 1);
          assert ll.node? && ll.value0 == black();
          var llRed := makeRed(ll);
          assert AlmostRB(llRed, bh - 1) && IsBST(llRed) && ToMap(llRed) == ToMap(ll);
          assert AllLess(ToMap(llRed), lx) && AllGreater(ToMap(b), lx);
          BalanceSpec(black(), llRed, lx, lv, b, bh - 1);
          var leftBal := balance(black(), llRed, lx, lv, b);
          var rightNode := node(black(), c, k, v, r);
          var res := node(red(), leftBal, yx, yv, rightNode);
          assert balRight(l, k, v, r) == res;
          assert IsRB(leftBal, bh) && IsRB(rightNode, bh);
          assert IsBST(leftBal) && IsBST(rightNode);
          assert AllLess(ToMap(leftBal), yx) && AllGreater(ToMap(rightNode), yx);
          assert ToMap(res) == ToMap(l) + map[k := v] + ToMap(r);
          assert IsBST(res);
          assert AlmostRB(res, bh);
          return;
        }
      }
    }
  }
}

lemma {:isolate_assertions} FuseSpec<V>(l: RBTree<V>, r: RBTree<V>, bh: nat)
  requires IsBST(l) && IsBST(r)
  requires forall x, y :: x in ToMap(l) && y in ToMap(r) ==> x < y
  requires IsRB(l, bh) && IsRB(r, bh)
  ensures IsBST(fuse(l, r))
  ensures ToMap(fuse(l, r)) == ToMap(l) + ToMap(r)
  ensures (isRed(l) || isRed(r)) ==> AlmostRB(fuse(l, r), bh)
  ensures (!isRed(l) && !isRed(r)) ==> IsRB(fuse(l, r), bh)
  decreases l, r
{
  match l {
    case empty() => { return; }
    case node(lc, l1, lx, lv, l2) => {
      UnfoldBST(l);
      match r {
        case empty() => { return; }
        case node(rc, r1, rx, rv, r2) => {
          UnfoldBST(r);
          if lc == red() && rc == red() {
            FuseSpec(l2, r1, bh);
            var mid := fuse(l2, r1);
            assert !isRed(l2) && !isRed(r1) && IsRB(mid, bh);
            match mid {
              case node(mc, m1, mx, mv, m2) => {
                UnfoldBST(mid);
                if mc == red() {
                  var leftN := node(red(), l1, lx, lv, m1);
                  var rightN := node(red(), m2, rx, rv, r2);
                  var res := node(red(), leftN, mx, mv, rightN);
                  assert fuse(l, r) == res;
                  assert IsBST(leftN) && IsBST(rightN);
                  assert AllLess(ToMap(leftN), mx) && AllGreater(ToMap(rightN), mx);
                  assert IsBST(res);
                  assert IsRB(leftN, bh) && IsRB(rightN, bh);
                  assert AlmostRB(res, bh);
                  assert ToMap(res) == ToMap(l) + ToMap(r);
                  return;
                }
              }
              case empty() => {}
            }
            var rightN := node(red(), mid, rx, rv, r2);
            var res := node(red(), l1, lx, lv, rightN);
            assert fuse(l, r) == res;
            assert IsBST(rightN) && AllGreater(ToMap(rightN), lx);
            assert IsBST(res);
            assert IsRB(rightN, bh);
            assert AlmostRB(res, bh);
            assert ToMap(res) == ToMap(l) + ToMap(r);
            return;
          }
          if lc == black() && rc == black() {
            FuseSpec(l2, r1, bh - 1);
            var mid := fuse(l2, r1);
            match mid {
              case node(mc, m1, mx, mv, m2) => {
                UnfoldBST(mid);
                if mc == red() {
                  assert AlmostRB(mid, bh - 1);
                  assert IsRB(m1, bh - 1) && IsRB(m2, bh - 1);
                  var leftN := node(black(), l1, lx, lv, m1);
                  var rightN := node(black(), m2, rx, rv, r2);
                  var res := node(red(), leftN, mx, mv, rightN);
                  assert fuse(l, r) == res;
                  assert IsBST(leftN) && IsBST(rightN);
                  assert AllLess(ToMap(leftN), mx) && AllGreater(ToMap(rightN), mx);
                  assert IsBST(res);
                  assert IsRB(leftN, bh) && IsRB(rightN, bh);
                  assert IsRB(res, bh);
                  assert ToMap(res) == ToMap(l) + ToMap(r);
                  return;
                }
              }
              case empty() => {}
            }
            assert IsRB(mid, bh - 1);
            var rightBlk := node(black(), mid, rx, rv, r2);
            assert IsBST(rightBlk) && AllGreater(ToMap(rightBlk), lx);
            assert IsRB(rightBlk, bh) && !isRed(rightBlk);
            BalLeftSpec(l1, lx, lv, rightBlk, bh);
            assert ToMap(l1) + map[lx := lv] + ToMap(rightBlk) == ToMap(l) + ToMap(r);
            return;
          }
          if rc == red() {
            assert forall x, y :: x in ToMap(l) && y in ToMap(r1) ==> x < y;
            FuseSpec(l, r1, bh);
            var leftF := fuse(l, r1);
            var res := node(red(), leftF, rx, rv, r2);
            assert fuse(l, r) == res;
            assert !isRed(l) && !isRed(r1) && IsRB(leftF, bh);
            assert AllLess(ToMap(leftF), rx);
            assert IsBST(res);
            assert AlmostRB(res, bh);
            assert ToMap(res) == ToMap(l) + ToMap(r);
            return;
          }
          assert forall x, y :: x in ToMap(l2) && y in ToMap(r) ==> x < y;
          FuseSpec(l2, r, bh);
          var rightF := fuse(l2, r);
          var res := node(red(), l1, lx, lv, rightF);
          assert fuse(l, r) == res;
          assert !isRed(l2) && !isRed(r) && IsRB(rightF, bh);
          assert AllGreater(ToMap(rightF), lx);
          assert IsBST(res);
          assert AlmostRB(res, bh);
          assert ToMap(res) == ToMap(l) + ToMap(r);
          return;
        }
      }
    }
  }
}

lemma {:isolate_assertions} DelSpec<V>(t: RBTree<V>, key: int, bh: nat)
  requires IsBST(t) && IsRB(t, bh)
  ensures IsBST(del(t, key))
  ensures ToMap(del(t, key)) == ToMap(t) - {key}
  ensures isBlackNode(t) ==> bh >= 1 && AlmostRB(del(t, key), bh - 1)
  ensures !isBlackNode(t) ==> IsRB(del(t, key), bh)
{
  match t {
    case empty() => { return; }
    case node(c, l, k, v, r) => {
      var childBh: nat := if c == red() then bh else bh - 1;
      if key < k {
        DelSpec(l, key, childBh);
        var l' := del(l, key);
        assert AllLess(ToMap(l'), k);
        assert key !in ToMap(r);
        if isBlackNode(l) {
          BalLeftSpec(l', k, v, r, childBh);
          assert ToMap(l') + map[k := v] + ToMap(r) == ToMap(t) - {key};
          return;
        }
        var res := node(red(), l', k, v, r);
        assert del(t, key) == res;
        assert IsRB(l', childBh) && IsRB(r, childBh);
        assert ToMap(res) == ToMap(t) - {key};
        assert IsBST(res);
        if c == black() {
          assert AlmostRB(res, bh - 1);
        } else {
          assert l.empty? && l'.empty?;
          assert IsRB(res, bh);
        }
        return;
      } else if key > k {
        DelSpec(r, key, childBh);
        var r' := del(r, key);
        assert AllGreater(ToMap(r'), k);
        assert key !in ToMap(l);
        if isBlackNode(r) {
          BalRightSpec(l, k, v, r', childBh);
          assert ToMap(l) + map[k := v] + ToMap(r') == ToMap(t) - {key};
          return;
        }
        var res := node(red(), l, k, v, r');
        assert del(t, key) == res;
        assert IsRB(l, childBh) && IsRB(r', childBh);
        assert ToMap(res) == ToMap(t) - {key};
        assert IsBST(res);
        if c == black() {
          assert AlmostRB(res, bh - 1);
        } else {
          assert r.empty? && r'.empty?;
          assert IsRB(res, bh);
        }
        return;
      } else {
        assert key !in ToMap(l) && key !in ToMap(r);
        FuseSpec(l, r, childBh);
        assert ToMap(l) + ToMap(r) == ToMap(t) - {key};
        return;
      }
    }
  }
}

lemma DeletePreservesRBAndRefinesMap<V>(t: RBTree<V>, key: int)
  requires ValidRB(t)
  ensures ValidRB(delete(t, key))
  ensures ToMap(delete(t, key)) == ToMap(t) - {key}
{
  var bh := BlackHeight(t);
  DelSpec(t, key, bh);
  if isBlackNode(t) {
    MakeBlackSpec(del(t, key), bh - 1);
  } else {
    MakeBlackSpec(del(t, key), bh);
  }
}

lemma RBTreeAlgebraicLaws<V>(t: RBTree<V>, k: int, v: V, q: int)
  requires ValidRB(t)
  ensures lookup(insert(t, k, v), q) == (if q == k then Some(v) else lookup(t, q))
  ensures lookup(delete(t, k), q) == (if q == k then None else lookup(t, q))
{
  LookupRefinesMap(t, q);
  InsertPreservesRBAndRefinesMap(t, k, v);
  LookupRefinesMap(insert(t, k, v), q);
  DeletePreservesRBAndRefinesMap(t, k);
  LookupRefinesMap(delete(t, k), q);
}
