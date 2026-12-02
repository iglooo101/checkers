---

description: "Task list for E9 Online play"
---

# Tasks: Online Play

**Input**: Design documents from `/specs/009-online-play/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/online-match.md,
contracts/screens.md, quickstart.md

**Tests**: Tests are MANDATORY (Constitution III). Every user story has automated acceptance tests
that name its story ID. Test tasks come before the implementation they cover and MUST be observed
failing first. Unit and integration tests use Swift Testing; XCUITest only for UI flows and the
accessibility audit.

**Organization**: by user story (spec.md). Paths are from the repository root: the app is
`checkers/checkers/`, its tests `checkers/checkersTests/` and `checkers/checkersUITests/`.

**Markers**: **Owner** = needs the owner (App Store Connect, a decision, a hand check); **Device** =
needs the phone and the second device (research R7). After each task that names an FRD ID in a
test, run `python3 scripts/traceability.py`.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1 to US5)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: the new toolchain green, the project able to use Game Center, the guards in place.

- [ ] T001 Move CI to Xcode 27.2 and the iPhone 17 simulator on iOS 27.2 (#225): update `.github/workflows/ci.yml` (`DESTINATION`, the Xcode selection) and `scripts/lib.sh` if it names a runtime; update `HANDOFF.md` (the Apple silicon Mac, Xcode 27.2, `gh` and the git identity) and the constitution's toolchain rationale only if its text no longer fits (a PATCH amendment with a sync note). Push and record the CI run in `specs/009-online-play/checklists/validation.md` §1 (create the file with sections §1 Automated, §2 Spikes, §3 Hand checks).
- [ ] T002 Fix the missing second restore alert on iOS 27 (#224): `checkers/checkersUITests/US4RestoreFailureUITests.swift` `testUS4_bothDamaged` already fails on iOS 27.2; find why the record's alert never follows the save's in `checkers/checkers/Features/Home/HomeView.swift` (the `.task(id:)` that shows `restoreNotice` one at a time), fix it, and see the test pass on iOS 27.2 locally and in CI (depends on T001).
- [ ] T003 **Owner**: turn on Game Center for the app in App Store Connect (App Information, Game Center), and create or choose a second Apple account for the second device (research R7, R15). Record both in validation §2.
- [ ] T004 Add the Game Center capability: write the failing check first in `scripts/tests/test-release-check.sh` (an archive without `com.apple.developer.game-center` fails `release.sh check`), then add `checkers/checkers/checkers.entitlements` with `com.apple.developer.game-center` = true, set `CODE_SIGN_ENTITLEMENTS` for the app target in `checkers/checkers.xcodeproj/project.pbxproj`, and extend `scripts/release.sh check` to require the entitlement (research R15).
- [ ] T005 [P] Allow GameKit only where planned: first extend `scripts/tests/test-no-network.sh` with planted cases (an `import GameKit` in `checkers/checkers/Features/Probe/Probe.swift` must fail; one in `checkers/checkers/Features/Online/GameKitProbe.swift` must pass; `URLSession` in `Features/Online/` must still fail), see it fail, then change the check so `import GameKit` is allowed only in `checkers/checkers/Features/Online/GameKit*.swift` (research R14).
- [ ] T006 [P] Add `Log.online` (category `online`) to `checkers/checkers/Support/Logging.swift`, with `LoggingTests` in `checkers/checkersTests/LoggingTests.swift` extended first for the new category (research R16).

**Checkpoint**: CI green on Xcode 27.2 with all 333 tests; Game Center entitlement in place; guards updated.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: the device spikes that can change the spec, then the message format and the seams every
story uses.

**⚠️ CRITICAL**: no user story work begins until this phase is complete.

### Spikes (research S0 to S3; throwaway code on branch `009-spike`, never merged)

- [ ] T007 Build a minimal spike on branch `009-spike` from `009-online-play`: a debug-only screen that signs in to Game Center, shows `GKMatchmakerViewController` for two players, and on a match sends and shows "ping" texts and logs `GKMatch` state changes with times (research R1). It is not merged; its findings go to validation §2.
- [ ] T008 **Owner, Device** S0: run the spike on the Mac Studio as "My Mac (Designed for iPhone)" signed in with the second account and on HKH16; invite the phone, exchange messages both ways. Record works or not; on failure use a TestFlight tester's iPhone as the second device for the hand checks (research R7).
- [ ] T009 **Owner, Device** S1: background the phone for 10 s and for 40 s during a match, with and without a `beginBackgroundTask`; record when the match drops and whether messages sent meanwhile arrive (research R2).
- [ ] T010 **Owner, Device** S2: fresh install of the spike on HKH16 with App Privacy Report on; play over the same Wi-Fi, then with the phone on mobile data; record any permission prompt and the report's entries (research R4).
- [ ] T011 **Owner, Device** S3: invite through a Messages suggestion and through a Game Center friend, with `matchmakingMode = .inviteOnly` and with the default; record what works (research R6).
- [ ] T012 **Owner** Decide on spike results that break a spec promise: if S1 cannot keep a match for 30 s in the background, or S2 shows a permission prompt, the owner chooses (research R2 and R4 fallbacks) and any change goes into `FRD.md` and `specs/009-online-play/spec.md` first. Without such a result, record "none" in validation §2.

### Messages and seams

- [ ] T013 [P] Write `checkers/checkersTests/OnlineMessageTests.swift` first: every kind round-trips (`hello` with `nonce`, `turn` with `steps` of 1 to 12 square-name pairs, `resign`, `away`, `back`, `ping`, `rematch`, `done`) with top-level `"v": 1`; a message with `"v"` ≠ 1 decodes to a version error that says whether the sender is newer; an unknown `kind`, a missing field or bytes that are not JSON decode to `badMessage`; an encoded `turn` of 12 steps stays under 1 KB (data-model "OnlineMessage"). See them fail.
- [ ] T014 Implement `checkers/checkers/Features/Online/OnlineMessage.swift` (`OnlineMessage`, `protocolVersion = 1`, coding) and `checkers/checkers/Features/Online/OnlineError.swift` (`gameCenterUnavailable`, `inviteCancelled`, `inviteFailed`, `sendFailed`) until T013 passes.
- [ ] T015 [P] Write `checkers/checkersTests/MatchConnectionTests.swift` first: `PairedFakeConnection.pair()` delivers in order both ways; `drop()` sends `friendDisconnected` to the other end; `garble()` delivers undecodable bytes; `inject(_:)` delivers given bytes; `hold()`/`release()` delay delivery; `close()` ends both streams. See them fail.
- [ ] T016 Implement `checkers/checkers/Features/Online/MatchConnection.swift` (the `MatchConnection` protocol and `ConnectionEvent` from contracts/online-match.md "Seams", and `PairedFakeConnection`) until T015 passes.
- [ ] T017 [P] Implement the protocols and fakes `OnlineMatchmaker` + `MatchStart` + `ScriptedMatchmaker(script:)` in `checkers/checkers/Features/Online/OnlineMatchmaker.swift` and `BackgroundTime` + `FakeBackgroundTime` in `checkers/checkers/Features/Online/BackgroundTime.swift`, with `checkers/checkersTests/ScriptedMatchmakerTests.swift` written first for the scripts `invite-ok`, `invite-cancel`, `no-game-center`, `incoming-invite` (contracts/online-match.md "Fakes").
- [ ] T018 Add `Opponent.online`: write first in `checkers/checkersTests/US1SettingsTests.swift` or a new `checkers/checkersTests/SetupStoreOnlineTests.swift` that `Opponent.allCases` includes `online` and that `SetupStore` never stores `online` ("Never stored as setup's remembered choice (FR-006)": after an online setup the stored setup keeps the last `computer` or `twoPlayers` choice); then change `checkers/checkers/Features/Setup/GameSetup.swift` and `checkers/checkers/Features/Setup/SetupStore.swift`.

**Checkpoint**: spikes recorded and any spec change made; messages and fakes tested; the stories can start.

---

## Phase 3: User Story 1 - Invite a friend and play a live game (Priority: P1) 🎯 MVP

**Goal**: two phones play a whole game to a result, sides drawn at random, the friend's turn shown
step by step.

**Independent Test**: two signed-in devices: invite, accept, play to a win or resignation; same moves
and result on both (quickstart §3 items 1 to 3).

### Tests for User Story 1 (write first) ⚠️

- [ ] T019 [P] [US1] Write `checkers/checkersTests/OnlineSidesTests.swift`: "US1 FR-ONL-04: sides are drawn from both nonces": over 1,000 random nonce pairs both phones' `OnlineMatch` reach opposite sides, Light and Dark each occur, and equal nonces are settled by `localPlayerSortsFirst` (research R9).
- [ ] T020 [P] [US1] Write `checkers/checkersTests/US1OnlineGameTests.swift` over `PairedFakeConnection` with a `ManualPacer`: "US1 FR-ONL-04 FR-ONL-05 FR-ONL-06 FR-ONL-07: two sessions play a scripted game to the same result" (identical final `GameState`, opposite `GameResult` kinds; include a capture chain and a crowning); "US1 FR-ONL-06: during the friend's turn the board takes no taps and the turn text is Waiting for <name>"; "US1 FR-ONL-06 FR-A11Y-03: the friend's chain is applied one jump at a time with the computer's pauses and one announcement per step, focus not moved"; "US1 FR-ONL-08 FR-END-02: resigning on the player's own turn sends resign and both sessions show the friend as winner, and Resign is unavailable during the friend's turn"; "US1 FR-ONL-13: each session uses its own settings for hints and sounds"; "US1 FR-ONL-09: with Rules or Settings open the game goes on, sends no away, and the friend's next step waits until the game is visible again" (FR-018); "US1 FR-ONL-02: an invitation while a match is open is declined and the match goes on, and two crossing invitations open one match".
- [ ] T021 [P] [US1] Write `checkers/checkersTests/US1OnlineSessionRulesTests.swift`: "US1 FR-ONL-08 FR-GAME-06: canUndo is false in an online game at every point"; "US1 FR-ONL-11: an online session sends no saved event and has no snapshot".
- [ ] T022 [P] [US1] Write `checkers/checkersUITests/US1OnlineUITests.swift` with the scripted matchmaker (launch argument `-onlineScript invite-ok`): "US1 FR-ONL-01 FR-ONL-14 FR-SETUP-01: setup offers Online friend, Start invites one friend and opens the game"; `online.connecting` shows "Starting the game with <name>…" until sides are drawn; the side line `online.sideLine` reads "You: Light · vs <name>" or "You: Dark · vs <name>"; during the scripted friend's turn `game.turn` reads "Waiting for <name>"; the game menu has no Undo; a scripted resignation shows the result panel. Also `-onlineScript incoming-invite` from Home and from Rules opens the game (FR-ONL-02).

### Implementation for User Story 1

- [ ] T023 [US1] Implement `checkers/checkers/Features/Online/OnlineMatch.swift` (`@Observable`): `connecting` → both `hello` → side draw → `playing` with a `GameSession`; send the local turn as `turn(steps)`; validate a received `turn` (it arrives only during the friend's turn, every step legal for the friend's side, the last step ends the turn) and hand it to the session; `resign` both ways; `ended` (data-model "OnlinePhase transitions"; contracts/online-match.md "Timeline" steps 1 to 5). Until T019 and the match-level parts of T020 pass.
- [ ] T024 [US1] Change `checkers/checkers/Features/Game/GameSession.swift` (and `GameSession+Display.swift`): a remote-player seam for the friend's turn that reuses the board lock, `TurnPacer` pauses and `byComputer`-style announcements; `GameSessionEvent.turnPlayed([Step])` when the local turn ends online; `canUndo` false and no `.saved` and `snapshot` `nil` online; Resign only on the local turn; the `ScreenCover` hold applies to the friend's steps; turn text "Waiting for <name>". Until T020 and T021 pass; the 333 existing tests still pass.
- [ ] T025 [US1] Implement `checkers/checkers/Features/Online/GameKitConnection.swift` (`@MainActor` class, `GKMatchDelegate`; `sendData(toAllPlayers:with: .reliable)`; delegate callbacks into the `AsyncStream<ConnectionEvent>`; `close()` disconnects and clears the delegate) (research R1, R13).
- [ ] T026 [US1] Implement `checkers/checkers/Features/Online/GameKitMatchmaker.swift` and `checkers/checkers/Features/Online/GameKitMatchmakerView.swift`: sign-in through `GKLocalPlayer.local.authenticateHandler` wrapped in `async`, the invite screen (`GKMatchRequest` with `minPlayers = maxPlayers = 2`, the invite mode chosen in T011) as a `UIViewControllerRepresentable`, accepted invites through a `GKLocalPlayerListener` into `acceptedInvites`, declining any invite while a match is open (research R6, R13).
- [ ] T027 [US1] Change `checkers/checkers/App/AppRouter.swift`: Start with Online friend runs the matchmaker and opens the online game; an accepted invite opens it from any route, saving a local game on screen first (FR-ONL-02); online results are sent to `finish` (recording comes in US4); then `checkers/checkers/CheckersApp.swift` creates the GameKit adapters (or `ScriptedMatchmaker` for `-onlineScript <name>`) and registers the invite listener after the first frame (plan, Performance Goals).
- [ ] T028 [US1] Views and texts: the Online friend row in `checkers/checkers/Features/Setup/SetupView.swift` (difficulty and side hidden); the side line in `checkers/checkers/Features/Game/GameView.swift` under the turn indicator (a long name truncated in the middle, never overlapping the board); the starting state `online.connecting` (contracts/screens.md); the menu without Undo online; every online sentence in `checkers/checkers/Features/Online/OnlineText.swift` and `checkers/checkers/Localizable.xcstrings` as whole sentences with `<name>` arguments (contracts/screens.md); previews with fakes at accessibility5 and in Dark Mode, one with a 40-character friend name. Until T022 passes; run `scripts/sync-string-catalog.sh`.
- [ ] T029 [US1] **Owner, Device** Hand check quickstart §3 items 1 to 3 on the two devices with a development build; record in validation §3 with the commit (SC-001 time from Online friend to first move, SC-002 turn delivery, SC-003 same moves and result).

**Checkpoint**: an online game plays end to end; MVP.

---

## Phase 4: User Story 2 - A broken connection ends the game cleanly (Priority: P1)

**Goal**: every failure ends in "Connection lost" (or a result) on both phones, nothing recorded; a
short absence survives.

**Independent Test**: Airplane Mode or Home on one phone during a game; both show Connection lost;
Statistics unchanged (quickstart §3 items 5 and 6).

### Tests for User Story 2 (write first) ⚠️

- [ ] T030 [P] [US2] Write `checkers/checkersTests/US2OnlineFailureTests.swift` with a manual clock: one test per row of contracts/online-match.md "Failures", at `connecting`, `playing` and `ended`: "US2 FR-ONL-09: the friend choosing Home ends the game as Connection lost (left)"; "US2 FR-ONL-09: friendDisconnected ends it (disconnected)"; "US2 FR-ONL-09 FR-017b: 15 s without a message ends it (silence), 14 s does not"; "US2 FR-ONL-07: an undecodable message ends it (badMessage)"; "US2 FR-ONL-07: a turn the rules reject, or one out of turn, ends it (illegalTurn) and the board never shows an illegal position"; "US2 FR-ONL-07 FR-020: v = 2 from the friend ends it (version, friend newer) and v = 0 ends it (version, friend older)"; "US2 FR-ONL-07: a resign received on the local player's turn is a badMessage"; "US2 FR-ONL-09: a send failure ends it"; and that a half-shown friend's chain stops at once.
- [ ] T031 [P] [US2] Write `checkers/checkersTests/US2OnlineAwayTests.swift`: "US2 FR-ONL-09 FR-017a: away then back within 30 s keeps the game, the friend's turn text reads <name> stepped away meanwhile, and the silence limit is paused"; "away for 30 s ends it (awayLimit) within 5 s after" (SC-004); "the local app going to the background sends away and asks for background time; coming back within 30 s sends back"; "a disconnect while away ends it at once".
- [ ] T032 [P] [US2] Write `checkers/checkersUITests/US2OnlineFailureUITests.swift`: `-onlineScript friend-drops` shows the `online.lost` alert with "The game ended without a result." and OK goes Home; "US2 FR-ONL-03: no-game-center shows `online.unavailable` and returns to setup"; `friend-away-back` shows "<name> stepped away" then the game goes on; `invite-cancel` returns to setup with no alert.

### Implementation for User Story 2

- [ ] T033 [US2] Add pings, limits and failures to `checkers/checkers/Features/Online/OnlineMatch.swift`: `ping` every 3 s from `connecting` until closed; the 15 s silence limit; `away`/`back` with the 30 s limit; every failure row to `lost(EndReason)` with `Log.online` reasons (research R3, R16). Until T030 and T031 pass.
- [ ] T034 [US2] Implement the live `BackgroundTime` in `checkers/checkers/Features/Online/BackgroundTime.swift` (`UIApplication.beginBackgroundTask` / `endBackgroundTask`, the only `UIApplication` use) and pass scene phase changes from `checkers/checkers/CheckersApp.swift` through `AppRouter` to the open `OnlineMatch` (research R2, or the decision of T012).
- [ ] T035 [US2] Views: the Connection lost alert (`online.lost`, reason messages from contracts/screens.md "Connection lost"), the Game Center unavailable alert (`online.unavailable`), the "<name> stepped away" turn text, announced once each (research R17), in `checkers/checkers/Features/Game/GameView.swift`, `checkers/checkers/Features/Setup/SetupView.swift` and `OnlineText.swift`. Until T032 passes.
- [ ] T036 [US2] **Owner, Device** Hand check quickstart §3 items 5 and 6; record times against SC-004 and SC-004a in validation §3.

**Checkpoint**: Stories 1 and 2 together are a shippable online play.

---

## Phase 5: User Story 3 - Rematch or finish (Priority: P2)

**Goal**: Rematch with sides drawn again; Done ends the match.

**Independent Test**: finish a game, Rematch on both, new sides; Done on one (quickstart §3 item 4).

### Tests for User Story 3 (write first) ⚠️

- [ ] T037 [P] [US3] Write `checkers/checkersTests/US3OnlineRematchTests.swift`: "US3 FR-ONL-10: rematch from both starts a new game from the standard position with new hellos and sides drawn again"; "one rematch shows waiting for the friend"; "done from the friend disables Rematch and shows <name> left"; "a connection lost at the result panel disables Rematch and Done still closes"; "both rematch then a drop before hello ends as lost with nothing recorded".
- [ ] T038 [P] [US3] Write `checkers/checkersUITests/US3OnlineRematchUITests.swift` with `-onlineScript rematch`: the result panel shows `result.rematch` and `result.done`; Rematch shows "Waiting for <name>…" then a new game; Done goes Home.

### Implementation for User Story 3

- [ ] T039 [US3] Add rematch and done to `checkers/checkers/Features/Online/OnlineMatch.swift` (contracts/online-match.md "Timeline" step 6). Until T037 passes.
- [ ] T040 [US3] Change `checkers/checkers/Features/Game/ResultPanel.swift` for online games: Rematch (and its waiting state), Done, "<name> left." (contracts/screens.md "Result panel, online"). Until T038 passes.

**Checkpoint**: friends can play game after game.

---

## Phase 6: User Story 4 - An Online record in Statistics (Priority: P2)

**Goal**: online wins, losses and draws counted; 1.0 records still load.

**Independent Test**: one online win, one loss by resignation, one lost connection: Online shows 1
win, 1 loss; a 1.0 record loads intact (spec US4).

### Tests for User Story 4 (write first) ⚠️

- [ ] T041 [P] [US4] Write in `checkers/checkersTests/StorageTests.swift` first: version 1 fixtures (the existing ones) decode with `online` at zero (FR-029); a version 2 fixture with an `online` tally round-trips; version 3 is unreadable; the record is written as version 2 after a change (data-model "Record": "`currentVersion` = 2. Decoding accepts 1 and 2; other values are unreadable").
- [ ] T042 [P] [US4] Write `checkers/checkersTests/US4OnlineRecordTests.swift`: "US4 FR-ONL-12 FR-STAT-01: an online game ended by no moves, by either resignation or by a draw rule adds one win, loss or draw to online"; "US4 FR-ONL-12: a game that ends as Connection lost records nothing"; "US4 FR-STAT-04: isEmpty covers all four tallies"; computer results unchanged.
- [ ] T043 [P] [US4] Write in `checkers/checkersUITests/US3StatisticsUITests.swift` (or a new `US4OnlineStatisticsUITests.swift`): `statistics.online` shows "No online games yet." with none, and the sentence after a recorded online win (launch argument `-record <hex>` with a version 2 record).

### Implementation for User Story 4

- [ ] T044 [US4] Change `checkers/checkers/Features/Statistics/Record.swift`: `online: Tally`, `currentVersion = 2`, version 1 decoding, `GameResult.category` (`.computer(Difficulty)` or `.online`). Until T041 passes.
- [ ] T045 [US4] Record online results in `checkers/checkers/App/AppRouter.swift` (`finish` for `ended` online games only). Until T042 passes.
- [ ] T046 [US4] Add the Online section to `checkers/checkers/Features/Statistics/StatisticsView.swift` and `StatisticsText.swift` (contracts/screens.md "Statistics"), with previews. Until T043 passes.

**Checkpoint**: Statistics shows the Online record.

---

## Phase 7: User Story 5 - Online play leaves offline play alone (Priority: P2)

**Goal**: no sign-in or network for offline play; the saved game untouched.

**Independent Test**: saved local game, play online, Continue restores it; offline play never asks to
sign in (quickstart §3 items 7 and 8).

### Tests for User Story 5 (write first) ⚠️

- [ ] T047 [P] [US5] Write `checkers/checkersTests/US5OfflineUnaffectedTests.swift`: "US5 FR-ONL-11 FR-SAVE-01: a saved local game is byte-identical before and after an online game"; "US5 FR-ONL-02: accepting an invite during a local game saves it first and Continue restores it"; "US5 FR-ONL-11: Continue never offers an online game"; "US5 FR-SETUP-03: after an online game setup preselects the last offline opponent"; "US5 FR-SETUP-04: starting an online game never asks Abandon current game?"; "US5 FR-ONL-01 FR-PRIV-01: Computer and Two players games never call the matchmaker's signIn".
- [ ] T048 [P] [US5] Write `checkers/checkersUITests/US5OfflineUnaffectedUITests.swift` with `-onlineScript incoming-invite`: an invite during a local game opens the online game, and after Done, Home offers Continue to the same local game.

### Implementation for User Story 5

- [ ] T049 [US5] Make T047 and T048 pass in `checkers/checkers/App/AppRouter.swift` (and `SetupStore` from T018 if needed).
- [ ] T050 [US5] **Owner, Device** Hand check quickstart §3 items 7 and 8 (App Privacy Report: no network for offline games; record its entries during an online game for FR-032); record in validation §3.

**Checkpoint**: all five stories done.

---

## Phase 8: Polish & Cross-Cutting Concerns

- [ ] T051 [P] Extend `checkers/checkersUITests/US5AccessibilityAuditUITests.swift` with the new states driven by the scripted matchmaker: setup with Online friend, the starting state, the game with the side line (and a 40-character name) and "Waiting for <name>", "<name> stepped away", the online result panel (and its waiting state), the Connection lost and Game Center alerts (system alerts per the existing allow-list), Statistics with the Online section; at the default size and accessibility5, light and dark (FR-033, SC-008).
- [ ] T052 **Owner, Device** VoiceOver hand check quickstart §3 item 9; record in validation §3.
- [ ] T053 [P] Update `docs/privacy.md` (and `docs/index.md` if it says "fully offline") for online play: only game moves to the friend through Game Center, nothing kept, Apple's Game Center privacy notice linked (FR-032, research R5); the owner approves the text.
- [ ] T054 [P] Prepare 1.1's store texts in `release/store-listing.md`: What's New, the description paragraph for online play with its FRD IDs, and a note for the privacy questionnaire (research R5); the owner confirms the App Store privacy answers when submitting 1.1.
- [ ] T055 Remove the "*Planned for version 1.1" line from FRD section 20 in `FRD.md`, run `python3 scripts/traceability.py --check` (no planned or missing FR-ONL rows; FR-ONL-01 to FR-ONL-14 each named by a test) and commit the matrix.
- [ ] T056 [P] Update `checkers/CLAUDE.md`: the Online feature, its seams and fakes, `-onlineScript`, the GameKit adapters and the no-network allowance, `Log.online`, Record version 2.
- [ ] T057 Run `scripts/format.sh`, then confirm `scripts/check-format.sh --strict`, `scripts/tests/run.sh`, `scripts/check-string-catalog.sh checkers/checkers/Localizable.xcstrings .build/DerivedData`, `python3 scripts/traceability.py --check` and `scripts/test.sh` pass with zero warnings; record in validation §1.
- [ ] T058 Run quickstart §1 to §3 end to end once on the final commit and record what stays with the owner; update `HANDOFF.md` and `EXECUTION_PLAN.md` (close-out) and the board.
- [ ] T059 Final verification: push, `CI gate` green with both jobs on the last code commit, fast-forward `main`, record the CI run in validation §1. The 1.1 release itself (build, TestFlight, checklist, submission) is a separate slice.

---

## Dependencies & Execution Order

- **Phase 1**: T001 first (CI on the new toolchain); T002 after T001; T003 (owner) any time before
  T008; T004, T005, T006 in parallel after T001.
- **Phase 2**: spikes T007 → T008 → T009, T010, T011 (any order, owner present) → T012. T013 to T018
  can be written in parallel with the spikes, but nothing from Phase 3 starts before T012.
- **Stories**: US1 (Phase 3) first; US2 (Phase 4) builds on `OnlineMatch` from T023; US3 needs US1's
  result panel path; US4 and US5 need only US1 and can run in parallel with US2 and US3.
- **Polish** after all stories.

Story order: US1 → US2 → (US3 ∥ US4 ∥ US5) → Polish.

## Parallel Examples

- Phase 2: T013, T015 and T017 (tests and fakes in different files) together.
- US1: T019, T020, T021 and T022 written together; then T025 and T026 (GameKit adapters) in parallel
  with T023 and T024.
- US2: T030, T031 and T032 together.
- After US1: US3's T037/T038, US4's T041/T042/T043 and US5's T047/T048 in parallel.

## Implementation Strategy

1. **MVP = US1 + US2** (both P1): an online game that plays and fails cleanly. Without US2 a dropped
   connection hangs a game, so they ship together.
2. Then US3 (rematch), US4 (record), US5 (offline untouched), each tested on its own.
3. Every story ends with its hand check on two devices, recorded in validation §3, which become the
   1.1 release checklist's rows.
