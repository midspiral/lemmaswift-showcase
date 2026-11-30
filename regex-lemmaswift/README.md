# `regex-lemmaswift` — Formally Verified Brzozowski Derivative Regex Engine

A formally verified regular-expression matcher using Brzozowski's algebraic derivatives (1964) with smart simplifying constructors (`mkConcat`, `mkAlt`, `mkStar`) written in Swift 6, verified in Dafny 4.11 with **0 axioms** and **0 `dafny audit` findings**.

## Proven Theorems ([`BrzozowskiProofs.dfy`](Proofs/RegexCore/BrzozowskiProofs.dfy))

1. **`NullableCorrect`** — `nullable(r) <==> InLanguage(r, [])`.
2. **`MkConcatPreservesLanguage` / `MkAltPreservesLanguage` / `MkStarPreservesLanguage`** — Algebraic simplifications (including Kleene star idempotence `(a*)* == a*`) preserve exact language membership.
3. **`DerivativeCorrect` (Brzozowski's Theorem)** — `InLanguage(derivative(r, c), s) <==> InLanguage(r, [c] + s)`.
4. **`MatchesExactLanguage`** — `matches(r, input) <==> InLanguage(r, input)` for every regular expression `r` and input sequence `input`.

## Run

```bash
./verify.sh
./scripts/run-app.sh
```
