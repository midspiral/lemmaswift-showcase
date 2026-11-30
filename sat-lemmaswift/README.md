# `sat-lemmaswift` — Formally Verified DPLL SAT Solver (Soundness & Completeness)

A formally verified Davis–Putnam–Logemann–Loveland (DPLL) SAT solver with unit propagation and backtracking search written in pure Swift 6, verified in Dafny 4.11 with **0 axioms** and **0 `dafny audit` findings**.

## Proven Theorems ([`DPLLProofs.dfy`](Proofs/SATCore/DPLLProofs.dfy))

1. **`ClassifyConflictImpliesUnsatisfiable`** — If `classifyClause(clause, a) == conflict`, no extension of `a` can satisfy `clause`.
2. **`ClassifyUnitForcesAssignment`** — If `classifyClause(clause, a) == unit(lit)`, every extension `m` of `a` that satisfies `clause` must assign `m[lit.variable] == lit.positive`.
3. **`DPLLSoundness`** — If `dpllSearch(cnf, a, fuel) == Some(sat(model))`, then `model` extends `a` and `evalCNF(cnf, model)` holds.
4. **`DPLLCompleteness`** — If `dpllSearch(cnf, a, fuel) == Some(unsat)`, then **no** model extending `a` can satisfy `cnf`.
5. **`SolveSATSoundAndComplete`** — Unconditional top-level soundness and completeness over all `map<int, bool>`:
   - `solveSAT(cnf, fuel) == Some(sat(model)) ==> evalCNF(cnf, model)`
   - `solveSAT(cnf, fuel) == Some(unsat) ==> forall model :: !evalCNF(cnf, model)`

## Run

```bash
./verify.sh
./scripts/run-app.sh
```
