# Implementation Plan: Online Play

**Branch**: `009-online-play` | **Date**: 2026-12-01 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/009-online-play/spec.md`

## Summary

Version 1.1 adds live games against an invited friend through Game Center (FRD 1.4 section 20). A
GameKit live match (`GKMatch`, reliable mode) carries small versioned JSON messages between the two
phones; each phone runs the full rules engine and accepts a friend's turn only if the engine does,
so the engine is unchanged. The friend's turn reuses the computer's turn machinery in `GameSession`
(board lock, pacing, announcements). A new `Features/Online/` folder holds the message format, two
injected seams (`MatchConnection`, `OnlineMatchmaker`) with live GameKit adapters and in-memory
fakes, and `OnlineMatch`, the model that draws sides, sends pings, enforces the 15-second silence
and 30-second away limits, and runs Rematch and Done. `Record` moves to version 2 with an Online
tally. Four questions Apple's documentation does not settle (background behavior, the Local Network
prompt, Messages invites, a second test device) are answered by device spikes before story code
(research R2, R4, R6, R7).

## Technical Context

**Language/Version**: Swift 6 language mode, complete strict concurrency; Xcode 27.2 on the Apple
silicon development Mac (issue #225 moves CI to it first).

**Primary Dependencies**: SwiftUI, Observation, GameKit (new: `GKLocalPlayer`, `GKMatchRequest`,
`GKMatchmakerViewController`, `GKMatch`), the local `CheckersEngine` package (unchanged), OSLog.

**Storage**: `UserDefaults` as today; `Record` version 2 (research R10). Online games are never
stored.

**Testing**: Swift Testing for unit and integration tests over `PairedFakeConnection` and
`ScriptedMatchmaker`; XCUITest for UI flows and the accessibility audit, with the scripted
matchmaker chosen by launch argument; hand checks on two devices (quickstart §3).

**Target Platform**: iPhone, iOS 26.2 and later, portrait.

**Project Type**: mobile app (single app target plus the engine package).

**Performance Goals**: a friend's turn arrives within 1 s on a normal connection (SC-002);
"Connection lost" within 15 s of silence (SC-004); cold launch and hitch budgets unchanged
(Constitution VII; online code does nothing at launch except register the invite listener after
first frame).

**Constraints**: no network use except GameKit, and none at all for offline play (FR-030); no
system permission (FR-031, spike S2); no servers, accounts or analytics; engine unchanged.

**Scale/Scope**: two players per match; one match at a time; about 12 new source files, changes to
`GameSession`, `AppRouter`, `Record`, `GameSetup`, setup, game, result and statistics views.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Evidence |
|---|---|---|
| I. Native & Modern Apple Stack | Pass, with a recorded UIKit use | SwiftUI and `@Observable`; GameKit is Apple's. `GKMatchmakerViewController` and Game Center's sign-in view controller are UIKit and shown through one `UIViewControllerRepresentable` (I.1: SwiftUI has no matchmaker). GameKit's delegates and completion handlers are wrapped in `@MainActor` adapters into `async` functions and `AsyncStream`s (I.3's adapter exception, R13); `UIApplication.beginBackgroundTask` only inside the `BackgroundTime` adapter (R2). No Combine, Dispatch or threads. |
| II. Feature-Based Architecture | Pass | `Features/Online/` owns the feature; rules of the match live in `OnlineMatch` and `GameSession`, not views; `MatchConnection`, `OnlineMatchmaker` and `BackgroundTime` are injected protocols with one live and one fake conformance each (II.3, exempt from II.5). `OnlineMatch` and the adapters are classes (shared mutable state, GameKit delegates); messages and results are structs and enums. |
| III. Test-First Quality | Pass | Every story's tests come first and are observed failing; logic is tested against the fakes, never the live network (III.4); acceptance tests name US1 to US5; UI tests use the scripted matchmaker. The device spikes are investigations, not code paths; their findings land in research and validation before story code. |
| IV. Safety & Correctness | Pass | Typed `OnlineError`; every failure ends in a visible state with a way out (IV.3): Game Center unavailable (alert, back to setup), Connection lost (alert, OK to Home), version mismatch (says who updates). No force unwraps; no `@unchecked Sendable`. |
| V. UX & Accessibility | Pass | New texts in the String Catalog as whole sentences with arguments (contracts/screens.md); VoiceOver announcements once each (R17); the side line wraps at large sizes; new states join the accessibility audit; previews with fakes at accessibility5 and in Dark Mode; the connecting and waiting states are explicit (V.3). |
| VI. Privacy & Security | Pass | The app sends only game messages through GameKit (VI.4 as amended in 1.3.0); nothing collected or stored about the friend (R5); `PrivacyInfo.xcprivacy` unchanged; no secrets; no permission expected (spike S2 confirms or the owner decides). |
| VII. Performance | Pass | Nothing heavy on the main actor: message coding is microseconds (R13); the invite listener registers after first frame, so the launch budget holds; the friend's turn uses the existing pacer. Measurements: SC-002 and SC-004 in the hand checks; launch and hitches re-measured on the phone for 1.1. |
| VIII. Simplicity & Dependencies | Pass | No third-party dependency. No leaderboards, achievements, chat or reconnection (YAGNI, FRD section 19). Pings and limits are the minimum to meet FR-017a and FR-017b. |
| IX. Observability | Pass | New `Log.online` category; end reasons and message kinds public, names and player IDs never logged (R16). |
| Workflow gates | Pass | FRD 1.4 and constitution 1.3.0 first (#209); spec, clarify, this plan, then tasks; CI on Xcode 27.2 (#225) before story code lands on `main`. |

**Gate result (pre-research)**: PASS. No violations; one recorded UIKit use.

### Dependency justification (Principle VIII)

| Dependency | Why Apple frameworks fall short | Maintenance | License | Added via |
|---|---|---|---|---|
| *(none added)* | GameKit is Apple's | | | |

### Lint allow-list

| File | Rule | Reason |
|---|---|---|
| *(none)* | | GameKit adapters need no SwiftLint exception; the no-network check's GameKit allowance is in `test-no-network.sh` (R14). |

### Audit allow-list

| Screen | Element | Issue type | Reason |
|---|---|---|---|
| Apple's invite and sign-in screens | any | any | System view controllers the app cannot style; they are not audited (the audit runs on the app's own screens with the scripted matchmaker). |

### Other recorded decisions

- **UIKit**: one `UIViewControllerRepresentable` (`MatchmakerView`) for Apple's invite screen and
  the Game Center sign-in view controller (I.1).
- **Background time**: `UIApplication.beginBackgroundTask` behind `BackgroundTime` (R2).
- **The no-network check** allows `import GameKit` only in `Features/Online/GameKit*.swift` (R14).
- **Live adapters without unit tests**: `GameKitConnection`, `GameKitMatchmaker` and the live
  `BackgroundTime` wrap system APIs and cannot run without devices; every behavior above them is
  tested through the fakes (III.4), and the adapters through the hand checks (quickstart §3).
- **Spikes first**: S0 to S3 run on devices before story code; a result that breaks the 30-second
  away time or the no-permission promise goes to the owner (research R2, R4).

### Post-design re-check

Re-checked after data-model.md and the contracts: still PASS. The design adds no dependency, no
singleton (the GameKit adapters are created by the app and injected into `AppRouter`), no view logic
(the screens contract lists texts and identifiers only; `OnlineMatch` decides), and every failure
row in contracts/online-match.md ends in a visible state. `GKLocalPlayer.local` is a system
singleton used only inside `GameKitMatchmaker` (II.3).

## Project Structure

### Documentation (this feature)

```text
specs/009-online-play/
├── plan.md              # This file
├── research.md          # Phase 0: R1–R17, spikes S0–S3
├── data-model.md        # Phase 1
├── quickstart.md        # Phase 1
├── contracts/
│   ├── online-match.md  # seams, timeline, failures, guarantees
│   └── screens.md       # texts and identifiers
├── checklists/
│   └── requirements.md
└── tasks.md             # Phase 2 (/speckit-tasks)
```

### Source Code (repository root)

```text
checkers/
├── checkers/
│   ├── checkers.entitlements                # new: com.apple.developer.game-center (R15)
│   ├── App/
│   │   ├── AppRouter.swift                  # opens online games, records online results
│   │   └── CheckersApp.swift                # creates the GameKit adapters, invite listener
│   ├── Features/
│   │   ├── Online/                          # new feature
│   │   │   ├── OnlineMessage.swift
│   │   │   ├── OnlineMatch.swift            # @Observable: sides, pings, limits, rematch
│   │   │   ├── OnlineError.swift
│   │   │   ├── MatchConnection.swift        # protocol + PairedFakeConnection
│   │   │   ├── OnlineMatchmaker.swift       # protocol + ScriptedMatchmaker
│   │   │   ├── BackgroundTime.swift         # protocol + live and fake
│   │   │   ├── GameKitConnection.swift      # GKMatch adapter
│   │   │   ├── GameKitMatchmaker.swift      # GKLocalPlayer, invites
│   │   │   ├── GameKitMatchmakerView.swift  # UIViewControllerRepresentable
│   │   │   └── OnlineText.swift             # every online sentence
│   │   ├── Game/                            # GameSession: the friend's turn, no undo/save online;
│   │   │                                    # GameView side line; ResultPanel Rematch/Done
│   │   ├── Setup/                           # Opponent.online; SetupView row; SetupStore rule
│   │   └── Statistics/                      # Record v2, GameResult category, Online section
│   ├── Support/Logging.swift                # Log.online
│   └── Localizable.xcstrings
├── checkersTests/                           # US1…US5 online suites, Record v2, messages, sides
├── checkersUITests/                         # online flows with the scripted matchmaker, audit
└── CheckersEngine/                          # unchanged
scripts/tests/test-no-network.sh             # GameKit allowed only in Features/Online/GameKit*
scripts/release.sh                           # check the Game Center entitlement
docs/privacy.md                              # online play described (FR-032)
```

**Structure Decision**: one new feature folder in the existing app target, as for E5 and E6; the
engine package does not change. No new module: the online code has no second user (II.1).

## Complexity Tracking

No violations to justify.

## Follow-ups for other slices

- **#225 first**: CI moves to Xcode 27.2 before E9's code lands on `main`, and #224 (the second
  restore alert on iOS 27) is fixed, so the blocking plan is green on the new toolchain.
- 1.1's release checklist (a new slice's checklists) gains the quickstart §3 hand checks and the
  re-measured launch (#220) and sound (#223) results.
- #221 (a neutral word for "man") and #222 (Redo) are separate 1.1 items, not part of E9.
