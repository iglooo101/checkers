# Validation: Computer Opponent

Results of the quickstart scenarios ([../quickstart.md](../quickstart.md)) and the measurements the
plan relies on. Development Mac: Intel Core i9-9980HK, 2.4 GHz, Xcode 26.3, Swift 6.2.4.

## Baseline (before any slice code)

- 2026-10-22, branch `005-computer-opponent` at `b7e5ed3` (code identical to `main`):
  `scripts/test.sh` passes on the iPhone 17 simulator: **163 tests** (73 app unit tests in 21
  suites, 63 engine tests in 11 suites, 27 UI tests), 9 min 27 s.
- Engine speed through the public API, from the start (research, environment facts): Release
  175,000–182,000 steps applied per second (6 turns 0.26 s, 7 turns 1.28 s, 9 turns 30.9 s);
  Debug 10,600–11,000 per second (6 turns 4.4 s, 7 turns 20.7 s).
- Time Profiler, Release, 8-turn count: 55% of samples in array growth; `malloc`, `free` and
  object allocation 33% of self time; `GameState.legalSteps` 48% and `endTurn` 39% inclusive.
- Allocation-free prototype: published counts for 1–10 turns reproduced; Release about 25 million
  turns per second, unoptimized about 400,000.

## Implementation measurements

- T011, search speed from the start, Release (`swift test -c release`), margin 0: depth 6 10,701
  nodes in 0.003 s; depth 8 103,801 nodes in 0.027 s; depth 10 683,574 nodes in 0.150 s, that is
  3.3–4.6 million nodes per second. Engine tests in Debug (`swift test`): all 76 pass in 21.5 s,
  the 1,000-position cross-check of the turn generator 4.7 s of that.
- US1 (T001–T015), 2026-10-22: `scripts/test.sh` passes on the iPhone 17 simulator: **192 tests**
  (87 app unit tests in 23 suites, 76 engine tests in 13 suites, 29 UI tests), 9 min 48 s plus
  the audit rerun. Found while running it: with Computer chosen, Start is the setup row the
  audit's enlarged text cuts at the screen's edge, so E7's edge-cut exception now covers Start
  as well (plan, audit allow-list); and a UI test cannot see the half-second thinking sentence
  after a tap (research R12), so it is covered by unit tests and previews.
- T012, privacy manifest: `EngineComputerOpponent` is the app's first use of `ContinuousClock`
  (for the 0.8 s limit and the logged thinking time). Apple's required-reason list names, for
  system boot time, `systemUptime` and `mach_absolute_time()`, not Swift's clocks, so
  `PrivacyInfo.xcprivacy` is unchanged; the Xcode privacy report of the first release archive
  confirms it (#177).
- US2 tests first (T016–T018), 2026-10-22: `US2ComputerLevelTests` failed 5 of 7 tests while every
  level searched to depth 4 and played its first best turn (limits, the four-turn position, the
  node cap, opening variety, ties at Hard's margin); the strength suite did not compile until
  `SeededGenerator` moved into the engine, then failed both matches at 50 of 100 points and the
  six-turn position; `test-ci-gate.sh` failed 5 cases until `gate.sh` took the
  `engine-strength` result. Two deviations from the task text: the matches' score (SC-003) and
  their legality (SC-002) are checked on the same 100 games in one parameterized test, and
  "only turns with the best score" is checked on a position with an exact tie by construction
  (a king's two four-man chains ending on the same board), since scores from the start depend on
  the evaluation weights.
- US2 (T016–T020), 2026-10-22: engine tests in Debug (`swift test`): 86 pass in 22.7 s, and
  the strength suite's 3 tests are skipped there ("Run with swift test -c release").
  `scripts/test.sh` with warnings as errors passes on the iPhone 17 simulator: **199 tests**
  (87 app unit tests, 83 engine tests, 29 UI tests), 9 min 31 s. Script tests, the strict format
  check, SwiftLint over the engine and its tests, and the string catalog check pass.
- T021, final levels: the starting values of research R4 (Easy depth 2, margin 40; Medium depth
  4, margin 8; Hard depth 16, 1,500,000 nodes, margin 0) and the starting evaluation weights
  (R3). Hard's turns in 12 match games played one at a time (scratch harness, the same openings
  and seeds as the test): 522 turns, mean 262 ms, slowest 419 ms (1,500,160 nodes, depth 10),
  492 stopped by the node limit after completing depth 9 to 12, 3.6–7.4 million nodes per
  second. Goal: at most 0.5 s.
- Turn generator in Release (9-turn count from the start, 5,035,307 turns generated): 201–223 ms,
  22.5–25.0 million turns per second, above the plan's 10 million.
- US3 tests first (T022), 2026-10-22: `US3ComputerControlTests` did not compile until
  `isCovered` and `setCovered(_:)` existed; with only the covering in place, the two resign tests
  failed (the computer's phase stayed `thinking` or `playing` after resigning), and they pass
  once `resign()` cancels the turn. The covered case in the middle of a chain is tested on the
  session (`setCovered`), the router's path wiring through Rules and Settings.
- US3 main actor (SC-006): run alone, every main-actor hop during a Hard search (Debug, 0.8 s
  limit) took 0.1–0.3 ms. A timed test proved unreliable beside the other suites, which share the
  main actor: one hop took 196 ms on the Mac, and on CI (run 39848881318, 3-core runner, every
  app suite about 13 s) the first hop waited out the whole search, so `build-and-test` failed.
  The test now checks order instead of time: from the main actor it queues the search, then a
  probe task, and the probe must run before the search ends, which holds only if the search left
  the main actor. With `@concurrent` removed from `EngineComputerOpponent` it fails (the search
  ends first); with it, it passes inside the full parallel unit run. The task's "within 100 ms"
  stays a measurement (the hop times above), since a time limit measures the test load.
- US3 (T022–T023): `GameSession` went past SwiftLint's limits (class body 287 of 250 lines, file
  403 of 400; it was at about 248 before US3), so the covering moved into `ScreenCover` and the
  display queries into `GameSession+Display.swift` (data-model.md). `scripts/test.sh` with
  warnings as errors passes: **206 tests** (94 app unit tests, 83 engine tests, 29 UI tests),
  9 min 9 s, with no warnings; the strict format check, lint and the string catalog check pass.
- US4 tests first (T024–T025), 2026-10-22: `US4ComputerUndoTests` failed 5 of 6 tests before
  T026 (undo took back only the computer's reply, Undo was available after the computer's opening
  move, and undo left the computer's turn running); undo in the player's own chain already
  worked. `testUS4_undoTakesBackBothMoves` failed: after Undo, Dark was to move and nobody moved.
  E3's `undoIsEnabled` UI helper moved into `AppScreens` (`isUndoEnabled()`) for both undo UI
  tests.
- US4 (T024–T026): `scripts/test.sh` with warnings as errors passes: **213 tests** (100 app unit
  tests, 83 engine tests, 30 UI tests), 9 min 26 s, with no warnings; the strict format check and
  lint pass.
- US5 tests first (T027), 2026-10-22: `US5ComputerAnnouncementTests` failed 2 of 6 tests before
  T028: a computer chain said "Dark captures e5. Jump again.", and VoiceOver focus followed the
  computer's steps (to d4, then b2). The other four (simple move, crowning and result, one
  announcement per step, undo) already held through E7's announcements.
- US5 (T027–T028): `scripts/test.sh` with warnings as errors passes: **219 tests** (106 app unit
  tests, 83 engine tests, 30 UI tests), 9 min 22 s, with no warnings; the strict format check,
  lint and the string catalog check pass (no new strings).

## 1. All blocking tests (SC-001, SC-006 to SC-010)

- T029, 2026-10-22: the audit gains a computer game on the player's turn (after the computer's
  reply) and a computer game with the result panel (after resigning); setup with Computer chosen
  (Start available) was already audited, and the disabled-Start exception went in US1. On the
  iPhone 17 all 12 audits pass; the new game states report no issues, and setup with Computer
  chosen reports only the allow-listed edge cut on Start.
- T030, 2026-10-22: nothing to fix from T029. On the iPhone SE (3rd generation) at
  `accessibility-extra-extra-extra-large` in Dark Mode, with Reduce Motion on, all 12 audits
  pass with no issues, allowed or not. With Reduce Motion on, a screen recording of the
  computer opening as Light showed the system spinner still turning (its region changed in every
  frame, 50 ms apart), against FR-028 and Constitution V.2; the game screen now shows a still
  hourglass instead while Reduce Motion is on (`GameView`, contracts/computer-turn.md), and a
  second recording showed it still and legible at that size in Dark Mode. The simulator was
  reset (text size large, light, Reduce Motion off). SwiftUI's `accessibilityReduceMotion` cannot
  be set in a preview, so the recording is the check.
- T031, 2026-10-22: `scripts/format.sh` changed nothing; the strict format check, the script
  tests (6 of 6), the string catalog check and `scripts/test.sh` with warnings as errors pass:
  **221 tests** (106 app unit tests, 83 engine tests, 32 UI tests), 10 min 33 s, no warnings.
  The strength matches pass again with the same results (Medium 90.0, Hard 99.0 of 100; Hard's
  slowest turn alone 357 ms; generator 24.3 million turns per second), 2 min 53 s. Afterwards
  `GameSession`'s class body was at 249 of SwiftLint's 250 lines, so the computer's turn moved
  into an extension in the same file (154 lines left in the class); lint, the strict format
  check and the 106 app unit tests pass after the move, with no warnings.
- T033, SC-010: every FRD ID of the slice is named by a test (`grep` of quickstart §1):
  FR-AI-01 to FR-AI-06, FR-MOVE-04, FR-UNDO-03, FR-UNDO-04 and FR-A11Y-03.

## 2. Strength matches and counts (SC-002, SC-003)

- 2026-10-22, development Mac, `swift test -c release --filter CheckersEngineStrengthTests`: 3
  tests pass in 192 s (3 min 28 s with the build).
  - Medium against Easy: **90.0 of 100** (83 wins, 14 draws, 3 losses).
  - Hard against Medium: **99.0 of 100** (98 wins, 2 draws), 188 s with the 100 games in
    parallel; Hard's slowest turn replayed alone 376 ms (depth 12, 1,500,160 nodes).
  - Every step of all 200 games applied through `GameState.apply`, and every game ended (SC-002).
  - Turn generator counts for 1–9 turns match the published counts.
  - In the six-turn position Hard plays e5–f4 for every seed and Medium never does.
- CI, 2026-10-22, run 39841996479 on `59ab67b` (the first with the `engine-strength` job): `CI
  gate` passed. `engine-strength` took 4 min 31 s (build 28 s, the 3 tests 226 s), within the
  15-minute budget, and gave the same results as the Mac: Medium 90.0 and Hard 99.0 of 100 with
  the same wins and draws, Hard's slowest turn replayed alone 283 ms (depth 10), the turn
  generator 25.3 million turns per second. `build-and-test` took 19 min.

## 3. Play the computer (SC-001, US1, US3, US4)

T033, 2026-10-22. Each step of the scenario is covered by the blocking tests, which pass:

- Thinking header, board ignoring taps, reply after the pause: `US1ComputerGameTests`
  (`boardLockedWhileThinking`, `firstStepWaitsForBoth`), `testUS1_computerReplies`.
- A double jump shown half a second apart: `US1ComputerGameTests.chainJumpByJump`.
- Undo of a pair, and undo while it thinks: `US4ComputerUndoTests`,
  `testUS4_undoTakesBackBothMoves`.
- Rules while it thinks, then back: `US3ComputerControlTests.moveWaitsWhileCovered`.
- New game as Dark, Undo unavailable until the player moves: `testUS1_computerOpensAsLight`,
  `US4ComputerUndoTests.undoAvailability`.
- Resign while it thinks: `US3ComputerControlTests.resignWhileThinking`.
- Home while it thinks, then back: **moved to E8 release checklist RC-06**. A throwaway UI test (not committed)
  could not press Home during the thinking, since XCUITest's wait after a tap outlasts it: the
  reply had already appeared. It confirmed only that a computer game is intact after 6.6 s in the
  background (exactly one reply, the player's turn).

## 4. Playtest (SC-004, US2)

**Moved to E8 release checklist RC-04 and RC-05**: three games against Easy as a beginner, three against Hard at your best
(quickstart §4).

## 5. Timing on an iPhone (SC-005)

- **Measured on an iPhone** (E8 T021, 2026-12-01, build 5's code on HKH16, iOS 27.2.1): the
  computer's first step came within 0.5–1.0 s in 100% of turns at every level, slowest 535 ms;
  SC-005 passes (`specs/008-release-1-0/checklists/validation.md` §5).

**Moved to E8 release checklist RC-23** (`scripts/device.sh session`; needs a recent iPhone with a Release build). Closest proxy, the development
Mac in Release: Hard's slowest turn 419 ms (every Hard turn of 12 match games timed alone, mean
262 ms), so with the 0.5 s minimum pause the first step appears at 0.5 s; the 0.8 s limit only
applies in Debug builds.

## 6. VoiceOver (US5)

**Moved to E8 release checklist RC-07**: a few moves against the computer with VoiceOver on (quickstart §6). The
announcements and focus are covered by `US5ComputerAnnouncementTests`.

## 7. CI

T035, 2026-10-22: run 39861850824 on `a83be7c`, the slice's last code commit: `CI gate` passed.
`build-and-test` took 22 min 18 s; `engine-strength` 5 min 23 s, with the same results as on
the Mac (Medium 90.0 and Hard 99.0 of 100, the same wins and draws; Hard's slowest turn alone
303 ms, depth 11; the generator 24.9 million turns per second). Earlier runs: 39841996479 (US2),
39848881318 (US3, failed on the timed main-actor test), 39851771770 (US3's fix and US4),
39857462543 (US5). `main` is fast-forwarded to the close-out commit that records this run.
