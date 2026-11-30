// Machine-checked CompCert-Style Compiler Correctness Proofs for CompilerCore:
// - ConstantFoldSound: AST constant-folding & algebraic simplification preserve eval
// - CompileCorrectAt: Compositional small-step VM simulation for arbitrary prefix/suffix
//   bytecode, relative jumps (ifZero), and lexically scoped `let` bindings
// - CompilerCorrectness: runVM(compile(e), env, fuel) == Some(eval(e, env))
// - OptimizingCompilerCorrectness: runVM(compileOptimized(e), env, fuel) == Some(eval(e, env))
// Zero axioms, zero `dafny audit` findings.

// ============================================================================
// 1. Constant-Folding Front-End Soundness
// ============================================================================

lemma ConstantFoldSound(e: Expr, env: map<SwiftText, int>)
  ensures Expr_eval(Expr_constantFold(e), env) == Expr_eval(e, env)
  decreases e
{
  match e {
    case literal(_) => {}
    case variable(_) => {}
    case add(l, r) => {
      ConstantFoldSound(l, env);
      ConstantFoldSound(r, env);
    }
    case sub(l, r) => {
      ConstantFoldSound(l, env);
      ConstantFoldSound(r, env);
    }
    case mul(l, r) => {
      ConstantFoldSound(l, env);
      ConstantFoldSound(r, env);
    }
    case neg(inner) => {
      ConstantFoldSound(inner, env);
      var fi := Expr_constantFold(inner);
      match fi {
        case literal(_) => {}
        case neg(ii) => {}
        case variable(_) => {}
        case add(_, _) => {}
        case sub(_, _) => {}
        case mul(_, _) => {}
        case eq(_, _) => {}
        case lt(_, _) => {}
        case ifZero(_, _, _) => {}
        case letBind(_, _, _) => {}
      }
    }
    case eq(l, r) => {
      ConstantFoldSound(l, env);
      ConstantFoldSound(r, env);
    }
    case lt(l, r) => {
      ConstantFoldSound(l, env);
      ConstantFoldSound(r, env);
    }
    case ifZero(c, t, f) => {
      ConstantFoldSound(c, env);
      ConstantFoldSound(t, env);
      ConstantFoldSound(f, env);
    }
    case letBind(name, v, b) => {
      ConstantFoldSound(v, env);
      var val := Expr_eval(v, env);
      ConstantFoldSound(b, env[name := val]);
    }
  }
}

// ============================================================================
// 2. Exact Dynamic VM Execution Step Count
// ============================================================================

ghost function ExecSteps(e: Expr, env: map<SwiftText, int>): nat
  decreases e
{
  match e {
    case literal(_) => 1
    case variable(_) => 1
    case add(l, r) => ExecSteps(l, env) + ExecSteps(r, env) + 1
    case sub(l, r) => ExecSteps(l, env) + ExecSteps(r, env) + 1
    case mul(l, r) => ExecSteps(l, env) + ExecSteps(r, env) + 1
    case neg(inner) => ExecSteps(inner, env) + 1
    case eq(l, r) => ExecSteps(l, env) + ExecSteps(r, env) + 1
    case lt(l, r) => ExecSteps(l, env) + ExecSteps(r, env) + 1
    case ifZero(c, t, f) =>
      if Expr_eval(c, env) == 0
      then ExecSteps(c, env) + 1 + ExecSteps(t, env) + 1
      else ExecSteps(c, env) + 1 + ExecSteps(f, env)
    case letBind(name, v, b) =>
      1 + ExecSteps(v, env) + 1 + ExecSteps(b, env[name := Expr_eval(v, env)]) + 1
  }
}

// ============================================================================
// 3. Compositional Small-Step Bytecode Simulation Theorem
// ============================================================================

lemma ExecSingleStep(program: seq<OpCode>, state: VMState, next: VMState, fuel: int)
  requires fuel >= 1
  requires 0 <= state.pc < |program|
  requires stepVM(program, state) == Some(next)
  ensures execVM(program, state, fuel) == execVM(program, next, fuel - 1)
{}

lemma {:isolate_assertions} CompileCorrectAt(
  e: Expr,
  prefix: seq<OpCode>,
  suffix: seq<OpCode>,
  stack: seq<int>,
  env: map<SwiftText, int>,
  envStack: seq<map<SwiftText, int>>,
  fuel: int
)
  requires fuel >= ExecSteps(e, env)
  ensures var program := prefix + compile(e) + suffix;
    execVM(program, MakeVMState(|prefix|, stack, env, envStack), fuel)
    == execVM(
         program,
         MakeVMState(|prefix| + |compile(e)|, stack + [Expr_eval(e, env)], env, envStack),
         fuel - ExecSteps(e, env)
       )
  decreases e
{
  var program := prefix + compile(e) + suffix;
  match e {
    case literal(n) => {
      assert program[|prefix|] == push(n);
      var s0 := MakeVMState(|prefix|, stack, env, envStack);
      var s1 := MakeVMState(|prefix| + 1, stack + [n], env, envStack);
      ExecSingleStep(program, s0, s1, fuel);
      return;
    }
    case variable(name) => {
      assert program[|prefix|] == load(name);
      var v := if name in env then env[name] else 0;
      var s0 := MakeVMState(|prefix|, stack, env, envStack);
      var s1 := MakeVMState(|prefix| + 1, stack + [v], env, envStack);
      ExecSingleStep(program, s0, s1, fuel);
      return;
    }
    case add(l, r) => {
      var cl, cr := compile(l), compile(r);
      assert program == prefix + cl + (cr + [add0()] + suffix);
      CompileCorrectAt(l, prefix, cr + [add0()] + suffix, stack, env, envStack, fuel);
      var vl := Expr_eval(l, env);
      var f1 := fuel - ExecSteps(l, env);
      assert program == (prefix + cl) + cr + ([add0()] + suffix);
      CompileCorrectAt(r, prefix + cl, [add0()] + suffix, stack + [vl], env, envStack, f1);
      var vr := Expr_eval(r, env);
      var f2 := f1 - ExecSteps(r, env);
      var s2 := MakeVMState(|prefix| + |cl| + |cr|, stack + [vl] + [vr], env, envStack);
      assert program[s2.pc] == add0();
      assert s2.stack[0..|s2.stack| - 2] == stack;
      var s3 := MakeVMState(|prefix| + |compile(e)|, stack + [vl + vr], env, envStack);
      ExecSingleStep(program, s2, s3, f2);
      return;
    }
    case sub(l, r) => {
      var cl, cr := compile(l), compile(r);
      assert program == prefix + cl + (cr + [sub1()] + suffix);
      CompileCorrectAt(l, prefix, cr + [sub1()] + suffix, stack, env, envStack, fuel);
      var vl := Expr_eval(l, env);
      var f1 := fuel - ExecSteps(l, env);
      assert program == (prefix + cl) + cr + ([sub1()] + suffix);
      CompileCorrectAt(r, prefix + cl, [sub1()] + suffix, stack + [vl], env, envStack, f1);
      var vr := Expr_eval(r, env);
      var f2 := f1 - ExecSteps(r, env);
      var s2 := MakeVMState(|prefix| + |cl| + |cr|, stack + [vl] + [vr], env, envStack);
      assert program[s2.pc] == sub1();
      assert s2.stack[0..|s2.stack| - 2] == stack;
      var s3 := MakeVMState(|prefix| + |compile(e)|, stack + [vl - vr], env, envStack);
      ExecSingleStep(program, s2, s3, f2);
      return;
    }
    case mul(l, r) => {
      var cl, cr := compile(l), compile(r);
      assert program == prefix + cl + (cr + [mul2()] + suffix);
      CompileCorrectAt(l, prefix, cr + [mul2()] + suffix, stack, env, envStack, fuel);
      var vl := Expr_eval(l, env);
      var f1 := fuel - ExecSteps(l, env);
      assert program == (prefix + cl) + cr + ([mul2()] + suffix);
      CompileCorrectAt(r, prefix + cl, [mul2()] + suffix, stack + [vl], env, envStack, f1);
      var vr := Expr_eval(r, env);
      var f2 := f1 - ExecSteps(r, env);
      var s2 := MakeVMState(|prefix| + |cl| + |cr|, stack + [vl] + [vr], env, envStack);
      assert program[s2.pc] == mul2();
      assert s2.stack[0..|s2.stack| - 2] == stack;
      var s3 := MakeVMState(|prefix| + |compile(e)|, stack + [vl * vr], env, envStack);
      ExecSingleStep(program, s2, s3, f2);
      return;
    }
    case neg(inner) => {
      var ci := compile(inner);
      assert program == prefix + ci + ([neg3()] + suffix);
      CompileCorrectAt(inner, prefix, [neg3()] + suffix, stack, env, envStack, fuel);
      var vi := Expr_eval(inner, env);
      var f1 := fuel - ExecSteps(inner, env);
      var s1 := MakeVMState(|prefix| + |ci|, stack + [vi], env, envStack);
      assert program[s1.pc] == neg3();
      assert s1.stack[0..|s1.stack| - 1] == stack;
      var s2 := MakeVMState(|prefix| + |compile(e)|, stack + [-vi], env, envStack);
      ExecSingleStep(program, s1, s2, f1);
      return;
    }
    case eq(l, r) => {
      var cl, cr := compile(l), compile(r);
      assert program == prefix + cl + (cr + [eq4()] + suffix);
      CompileCorrectAt(l, prefix, cr + [eq4()] + suffix, stack, env, envStack, fuel);
      var vl := Expr_eval(l, env);
      var f1 := fuel - ExecSteps(l, env);
      assert program == (prefix + cl) + cr + ([eq4()] + suffix);
      CompileCorrectAt(r, prefix + cl, [eq4()] + suffix, stack + [vl], env, envStack, f1);
      var vr := Expr_eval(r, env);
      var f2 := f1 - ExecSteps(r, env);
      var s2 := MakeVMState(|prefix| + |cl| + |cr|, stack + [vl] + [vr], env, envStack);
      assert program[s2.pc] == eq4();
      assert s2.stack[0..|s2.stack| - 2] == stack;
      var res := if vl == vr then 1 else 0;
      var s3 := MakeVMState(|prefix| + |compile(e)|, stack + [res], env, envStack);
      ExecSingleStep(program, s2, s3, f2);
      return;
    }
    case lt(l, r) => {
      var cl, cr := compile(l), compile(r);
      assert program == prefix + cl + (cr + [lt5()] + suffix);
      CompileCorrectAt(l, prefix, cr + [lt5()] + suffix, stack, env, envStack, fuel);
      var vl := Expr_eval(l, env);
      var f1 := fuel - ExecSteps(l, env);
      assert program == (prefix + cl) + cr + ([lt5()] + suffix);
      CompileCorrectAt(r, prefix + cl, [lt5()] + suffix, stack + [vl], env, envStack, f1);
      var vr := Expr_eval(r, env);
      var f2 := f1 - ExecSteps(r, env);
      var s2 := MakeVMState(|prefix| + |cl| + |cr|, stack + [vl] + [vr], env, envStack);
      assert program[s2.pc] == lt5();
      assert s2.stack[0..|s2.stack| - 2] == stack;
      var res := if vl < vr then 1 else 0;
      var s3 := MakeVMState(|prefix| + |compile(e)|, stack + [res], env, envStack);
      ExecSingleStep(program, s2, s3, f2);
      return;
    }
    case ifZero(c, t, f) => {
      var cc, ct, cf := compile(c), compile(t), compile(f);
      var jnz := jumpIfNonZero(|ct| + 1);
      var jmp := jump(|cf|);
      assert program == prefix + cc + ([jnz] + ct + [jmp] + cf + suffix);
      CompileCorrectAt(c, prefix, [jnz] + ct + [jmp] + cf + suffix, stack, env, envStack, fuel);
      var vc := Expr_eval(c, env);
      var f1 := fuel - ExecSteps(c, env);
      var s1 := MakeVMState(|prefix| + |cc|, stack + [vc], env, envStack);
      assert program[s1.pc] == jnz;
      assert s1.stack[0..|s1.stack| - 1] == stack;
      if vc == 0 {
        var pThen := prefix + cc + [jnz];
        var s2 := MakeVMState(|pThen|, stack, env, envStack);
        ExecSingleStep(program, s1, s2, f1);
        assert program == pThen + ct + ([jmp] + cf + suffix);
        CompileCorrectAt(t, pThen, [jmp] + cf + suffix, stack, env, envStack, f1 - 1);
        var vt := Expr_eval(t, env);
        var f2 := f1 - 1 - ExecSteps(t, env);
        var s3 := MakeVMState(|pThen| + |ct|, stack + [vt], env, envStack);
        assert program[s3.pc] == jmp;
        var s4 := MakeVMState(|prefix| + |compile(e)|, stack + [vt], env, envStack);
        ExecSingleStep(program, s3, s4, f2);
        assert |prefix| + |compile(e)| == s4.pc;
        assert f2 - 1 == fuel - ExecSteps(e, env);
        return;
      } else {
        var pElse := prefix + cc + [jnz] + ct + [jmp];
        var s2 := MakeVMState(|pElse|, stack, env, envStack);
        ExecSingleStep(program, s1, s2, f1);
        assert program == pElse + cf + suffix;
        CompileCorrectAt(f, pElse, suffix, stack, env, envStack, f1 - 1);
        assert |pElse| + |cf| == |prefix| + |compile(e)|;
        assert f1 - 1 - ExecSteps(f, env) == fuel - ExecSteps(e, env);
        return;
      }
    }
    case letBind(name, v, b) => {
      var cv, cb := compile(v), compile(b);
      var s0 := MakeVMState(|prefix|, stack, env, envStack);
      assert program[|prefix|] == pushEnv();
      var s1 := MakeVMState(|prefix| + 1, stack, env, envStack + [env]);
      ExecSingleStep(program, s0, s1, fuel);

      var pVal := prefix + [pushEnv()];
      assert program == pVal + cv + ([bind(name)] + cb + [popEnv()] + suffix);
      CompileCorrectAt(v, pVal, [bind(name)] + cb + [popEnv()] + suffix, stack, env, envStack + [env], fuel - 1);
      var vv := Expr_eval(v, env);
      var f1 := fuel - 1 - ExecSteps(v, env);
      var s2 := MakeVMState(|pVal| + |cv|, stack + [vv], env, envStack + [env]);
      assert program[s2.pc] == bind(name);
      assert s2.stack[0..|s2.stack| - 1] == stack;

      var innerEnv := env[name := vv];
      var pBody := pVal + cv + [bind(name)];
      var s3 := MakeVMState(|pBody|, stack, innerEnv, envStack + [env]);
      ExecSingleStep(program, s2, s3, f1);

      assert program == pBody + cb + ([popEnv()] + suffix);
      CompileCorrectAt(b, pBody, [popEnv()] + suffix, stack, innerEnv, envStack + [env], f1 - 1);
      var vb := Expr_eval(b, innerEnv);
      var f2 := f1 - 1 - ExecSteps(b, innerEnv);
      var s4 := MakeVMState(|pBody| + |cb|, stack + [vb], innerEnv, envStack + [env]);
      assert program[s4.pc] == popEnv();
      assert s4.envStack[0..|s4.envStack| - 1] == envStack;
      var s5 := MakeVMState(|prefix| + |compile(e)|, stack + [vb], env, envStack);
      ExecSingleStep(program, s4, s5, f2);
      assert f2 - 1 == fuel - ExecSteps(e, env);
      return;
    }
  }
}

// ============================================================================
// 4. Crown-Jewel CompCert Theorems: End-to-End Compiler Correctness
// ============================================================================

lemma CompilerCorrectness(e: Expr, env: map<SwiftText, int>, fuel: int)
  requires fuel >= ExecSteps(e, env)
  ensures runVM(compile(e), env, fuel) == Some(Expr_eval(e, env))
{
  assert [] + compile(e) + [] == compile(e);
  CompileCorrectAt(e, [], [], [], env, [], fuel);
}

lemma OptimizingCompilerCorrectness(e: Expr, env: map<SwiftText, int>, fuel: int)
  requires fuel >= ExecSteps(Expr_constantFold(e), env)
  ensures runVM(compileOptimized(e), env, fuel) == Some(Expr_eval(e, env))
{
  ConstantFoldSound(e, env);
  CompilerCorrectness(Expr_constantFold(e), env, fuel);
}
