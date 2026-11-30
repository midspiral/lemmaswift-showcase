# Sayings — Verified SwiftUI Mobile App Case Study

A greenfield SwiftUI app (`iOS 17+` / `macOS 14+`) for recording important sayings to remember and scheduling them at **randomized times that adhere to defined overall intervals** — verified with LemmaSwift's `value-semantics-core` branch and Dafny 4.11.0 (zero `assume`, zero axioms).

## How the scheduler works

To feel spontaneous without drifting, clumping, repeating, or disturbing quiet hours, `SayingsCore` combines two formally verified mechanisms:

1. **Stratified jittered windows (`Scheduler.swift`)**:
   - Time is partitioned into fixed windows of width `policy.intervalMinutes` anchored at `anchorMinute`.
   - Each window draws a pseudo-random delivery minute (via a pure Park-Miller PRNG) within `+/- jitterPercent` around the window center, so over 200 reminders the average interval stays anchored at `intervalMinutes` (e.g. `240.4 min` for a `240 min` target across 116 distinct randomized gaps) rather than random-walking away.
   - Consecutive reminders are clamped by `minGapMinutes` (preventing clumping across window boundaries) and projected out of `QuietWindow` (supporting both overnight `22:00-08:00` and daytime quiet windows).
2. **Shuffle-bag deck rotation (`drawNextSaying`)**:
   - Eligible (non-archived, tag-matching) sayings are drawn without replacement from a shuffle deck before refilling, guaranteeing exact fairness per cycle (`40/40/40/40/40` across 5 sayings over 200 draws) and avoiding back-to-back repeats whenever `>= 2` eligible sayings exist.

## Proven theorems (`Proofs/SayingsCore/ScheduleProofs.dfy` & `AppReducer.dfy`)

- **State invariant preservation** (`AppState_initial_ensures`, `AppState_scheduleOne_ensures`, `AppState_planUpcomingBatch`, `AppState_reduce_ensures`).
- **`ScheduledReminderNeverInQuietHours`**: no scheduled reminder ever fires during quiet hours.
- **`ScheduledReminderRespectsMinGap`**: consecutive reminders are always separated by `>= minGapMinutes`.
- **`ScheduledReminderRespectsIntervalAnchor`**: window `k` never fires before `anchorMinute + k * intervalMinutes`.
- **`DrawAvoidsImmediateRepeat`**: whenever `>= 2` distinct eligible sayings exist in the active deck, `drawNextSaying` never repeats `lastShownId`.
- **`DrawShrinksDeckAndExcludesChosen`**: each draw strictly removes the chosen saying from the current shuffle cycle.
- **`DeleteRemovesSayingEverywhere`**: deleting a saying purges it from `sayings`, `order`, `deck`, `upcoming`, and `lastShownId`.

## Pain points report

See [PAIN_POINTS.md](PAIN_POINTS.md) for a candid, empirical breakdown of every frontend, codegen, proof, and mobile-boundary pain point encountered while building this app.

## Running the App, Verification, and Tests

```sh
# 1. Verify all Dafny proofs, run dafny audit (0 findings), build SwiftUI app, and run runtime tests:
./verify.sh

# 2. Build and launch the native macOS Sayings.app bundle (with UserNotifications support):
./scripts/run-app.sh
```

The SwiftUI app (`Sources/SayingsApp/`) is cross-platform (`iOS 17+` / `macOS 14+`) with three tabs:
- **Now**: editorial serif quote card for the next scheduled saying, 1-tap Deliver Now spotlight & Snooze, live verified cadence stats, and a **Stratified Rhythm** visual timeline showing randomized dots inside each interval window.
- **Sayings**: searchable library with tag filter chips, full Unicode/smart-quote/emoji support (`textProfile = "opaque"`), archive/delete controls, and a live-preview composer/editor sheet (`⌘N`).
- **Schedule**: cadence presets + interval/jitter/min-gap sliders, overnight quiet-hours steppers, topic filter chips, `UNUserNotificationCenter` local notification sync, and upcoming queue management.
