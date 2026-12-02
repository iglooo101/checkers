# Research: Online Play

Decisions for E9 (spec.md; FRD 1.4 section 20). Each entry: the decision, why, and what else was
weighed. Entries marked **Spike** are settled on real devices by the first tasks (US0 in
`tasks.md`) before any story code; their decision here is the expected outcome and the fallback.

Sources read on 2026-12-01: Apple's GameKit documentation (`GKMatch`, `GKMatchDelegate`,
`GKMatchmakerViewController`, "Creating real-time games", "Finding multiple players for a game"),
the WWDC21 session 10066 (Messages suggestions in the matchmaker), Apple's Game Center privacy
pages and "App privacy details on the App Store", and Apple Developer Forums threads 666141,
684661, 727366, 762091, 767888 and 663775 (Local Network Privacy FAQ). Several answers are only in
forum posts, some old, which is why four entries are spikes.

## R1 Transport: a GameKit live match

**Decision**: `GKMatch` from Apple's matchmaker (`GKMatchRequest` with exactly two players,
invite-only), messages sent with `sendData(toAllPlayers:with: .reliable)`. One adapter type,
`GameKitConnection`, owns the match and its delegate and turns delegate callbacks into an
`AsyncStream` of events; the rest of the app sees only the `MatchConnection` protocol.

**Rationale**: The owner's design (#207) chose Game Center: no server, no cost, Apple's sign-in and
invite screen. Reliable mode keeps turns in order, so the protocol needs no sequence numbers for
ordering.

**Alternatives**: Turn-based matches (`GKTurnBasedMatch`): rejected by the design (games are live).
Own server or CloudKit: rejected (no servers, FR-PRIV-01). MultipeerConnectivity: same-room only and
needs the Local Network permission.

## R2 The 30-second away time (Spike S1)

**Decision**: When the scene goes to the background the app sends `away`, asks iOS for background
time (`beginBackgroundTask`), and keeps the match open for up to 30 seconds; on return it sends
`back`. The friend's phone shows "<name> stepped away" on `away` and starts its own 30-second limit.
If the player is not back in 30 seconds, both sides end the game as "Connection lost". The
background task is the only `UIApplication` use, inside an adapter (`BackgroundTime` protocol, live
and fake).

**Rationale**: FR-017a. iOS usually grants about 30 seconds of background execution, enough to keep
the match's connection alive for the grace period; a forum report says a backgrounded player's match
disconnects, which the background task should prevent while it lasts.

**Spike S1** (two devices): background one phone for 10 s and 40 s; record whether the `GKMatch`
stays connected for 30 s and whether messages queued on the friend's side arrive on return.
**Fallback**: if iOS drops the match sooner, the game ends as "Connection lost" when it drops; the
spec's 30 seconds cannot be met, and the owner decides (keep the shorter real limit, or a
reconnection design in a later slice).

## R3 The 15-second silence limit

**Decision**: Each phone sends `ping` every 3 seconds while a game or the result panel is shown, and
treats 15 seconds without any message from the friend (or a `GKMatch` disconnect for that player,
whichever is first) as a lost connection. While the friend is away (R2) the silence limit is replaced
by the 30-second away limit.

**Rationale**: FR-017b and SC-004. A dropped phone sends no goodbye and GameKit's own disconnect can
take longer than 15 seconds; a heartbeat makes the limit the app's own and testable with a fake
clock. Five missed pings ride out short signal dips.

**Alternatives**: Rely only on `match(_:player:didChange: .disconnected)`: timing not under the app's
control. Unreliable-mode pings: reliable is simpler and the traffic is tiny.

## R4 The Local Network permission (Spike S2)

**Decision (expected)**: no permission prompt. GameKit matches go through Apple's servers and
peer-to-peer paths that the system manages, and the app uses no Bonjour or multicast itself; no
`NSLocalNetworkUsageDescription` is added.

**Spike S2**: on the phone, with a fresh install, play an online game with the other device on the
same Wi-Fi and then on mobile data; record any prompt and the App Privacy Report's entries for the
app. **Fallback**: if a prompt appears, FR-PRIV-02 cannot hold as written; the owner decides before
1.1 (accept the prompt with a purpose string and an FRD change, or drop online play).

## R5 The App Store privacy label

**Decision (to confirm at release)**: the label stays "Data Not Collected". The app sends the friend
only game messages, in real time, peer to peer through Game Center; the developer receives and keeps
nothing; the friend's display name is held in memory for one match. Apple's own Game Center data is
covered by Apple's Game Center privacy notice, not the app's label. `PrivacyInfo.xcprivacy` keeps
`NSPrivacyCollectedDataTypes` empty.

**Rationale**: Apple's "App privacy details" counts data the app or its partners collect and keep
beyond servicing a request in real time. Nothing leaves the device for the developer.

**Open until release**: the owner re-reads Apple's current definitions when answering the
questionnaire for 1.1 (FR-032); if Apple counts Game Center identifiers for apps that use GameKit,
the label gains "Identifiers: not linked to you, not used for tracking" and the privacy page says so.

## R6 Inviting a friend, and Messages (Spike S3)

**Decision**: Apple's `GKMatchmakerViewController` in invite mode, shown through a
`UIViewControllerRepresentable` (Principle I.1: SwiftUI has no equivalent). Since iOS 15 its
suggestions include the player's Messages conversations (WWDC21 10066), so a friend can be invited
in Messages even if they are not a Game Center friend. The invitee's app receives the invite through
`GKLocalPlayer`'s listener (`player(_:didAccept:)`) and opens the game with
`GKMatchmakerViewController(invite:)`.

**Spike S3**: invite through a Messages suggestion and through a Game Center friend; check
`matchmakingMode = .inviteOnly` works on iOS 26/27 (a 16.4-era forum report says it dismissed the
screen). **Fallback**: leave `matchmakingMode` at its default with `maxPlayers = 2` and no
auto-match button press; the invite screen still only invites.

## R7 A second device for testing (Spike S0, first)

**Decision**: the second player is the app on the Mac Studio, run from Xcode as "My Mac (Designed
for iPhone)", signed in to Game Center with a second Apple account (a sandbox or family account).
Unit and UI tests never need a second device (fakes, R11).

**Rationale**: the owner has one iPhone; forum reports say simulator GameKit matches are unreliable
or unsupported (threads 684661, 767888); Apple's sample uses two devices; an Apple-silicon Mac runs
iPhone apps natively with GameKit. The App Store availability on Macs stays off; this is local only.

**Spike S0**: build and run on the Mac, sign in with the second account, and complete one invite and
one move with the phone. **Fallback**: an external tester's iPhone through TestFlight for the hand
checks (RC rows), with the owner on the phone.

## R8 The message protocol

**Decision**: `OnlineMessage`, a `Codable` enum encoded as JSON with a top-level `"v"` protocol
version (1 in 1.1): `hello(nonce)`, `turn(steps)`, `resign`, `away`, `back`, `ping`, `rematch`,
`done`. A whole turn is sent when it ends (one step, or every jump of a chain), as square names.
The receiver applies it to its own `GameState` through the engine and accepts it only if every step
is legal and the turn ends with the last step (FR-012). A message with another `"v"`, one that does
not decode, or a rejected turn ends the game as "Connection lost"; with another `"v"`, the text says
which app is older (FR-020).

**Rationale**: whole turns keep the step-by-step display on the receiving phone, paced by the
existing `TurnPacer` like the computer's (FR-011); each phone runs the full rules, so a cheating or
broken peer can only end the game, never corrupt it.

**Alternatives**: one message per step: more messages and half-turns to handle on a drop. Binary
encoding: smaller but harder to test and version; JSON turns are under 200 bytes.

## R9 Drawing sides

**Decision**: each phone sends `hello` with a random 64-bit nonce when a game (or rematch) starts;
the larger nonce plays Light; on a tie (practically never) the phone whose Game Center
`gamePlayerID` sorts first plays Light. Both phones reach the same answer without a host.

**Rationale**: FR-007: random every game and always opposite sides, with no round trip beyond one
message each.

## R10 Record version 2

**Decision**: `Record` gains `online: Tally`; `Record.currentVersion` becomes 2. Decoding accepts
version 1 (no `online` key: online starts at zero) and version 2; the record is written as version 2
on its next change. A version 1.0 app cannot read a version 2 record, which only matters for a
downgrade the App Store does not offer. `GameResult` gains a category: computer at a difficulty, or
online.

**Rationale**: FR-027 to FR-029 and E5's rule that a new format needs a new version with fixtures
(`StorageTests` keeps version 1 fixtures; version 2 fixtures are added).

## R11 Seams for tests

**Decision**: two injected protocols with live and fake conformances (Constitution II.3, exempt from
II.5): `MatchConnection` (send a message; an `AsyncStream` of `ConnectionEvent`: message, friend
disconnected) with `GameKitConnection` and `PairedFakeConnection` (two ends linked in memory, with
switches to drop, delay, garble or inject messages); `OnlineMatchmaker` (sign in, invite, accept an
invite; returns a connection and the friend's name) with `GameKitMatchmaker` and
`ScriptedMatchmaker`, chosen by the launch argument `-onlineScript <name>` for UI tests. Time comes
through the existing `TurnPacer` and a `Clock` for the 3 s ping and the 15 s and 30 s limits, so
tests use a manual clock.

**Rationale**: Constitution III.4 (network layers tested against protocol fakes; unit tests never
touch the live network); two `GameSession`s over a `PairedFakeConnection` play a whole game in a
test.

## R12 Where online play lives in the code

**Decision**: a new feature folder `Features/Online/` with `OnlineMessage`, `MatchConnection`
(+ fakes), `OnlineMatchmaker` (+ scripted fake), `OnlineMatch` (an `@Observable` model that owns one
match: connection, friend's name, local side, phase, the side draw, ping and limits, rematch) and the
GameKit adapters (`GameKitConnection`, `GameKitMatchmaker`, `MatchmakerView`). `GameSession` gains a
remote-player seam: during the friend's turn it waits for the next turn from `OnlineMatch` instead of
`ComputerOpponent`, reusing the board lock, the pacer and the announcements; Undo and `saved` events
are off for online games. `AppRouter` opens an online game from setup or an accepted invite (saving a
local game first), and records online results.

**Rationale**: Principle II (feature folders, thin views, logic testable without UI); the engine is
unchanged (each phone runs the full rules); the computer's turn machinery already does everything
the friend's turn needs.

## R13 Concurrency and the GameKit adapters

**Decision**: the adapters are `@MainActor` classes (GameKit calls its delegates and handlers on the
main thread and its view controllers are UIKit); they are the only place with `NSObject` delegates
and completion handlers, wrapped into `async` functions and `AsyncStream`s (Principle I.3's adapter
exception). Encoding and decoding messages is microseconds of work and stays on the main actor.
No `@unchecked Sendable`.

## R14 The no-network check and lint

**Decision**: `scripts/tests/test-no-network.sh` keeps every forbidden API except `import GameKit`,
which it allows only in files under `Features/Online/` whose names start with `GameKit` (and the
Game Center entitlement in the project). Anything else stays forbidden, including `URLSession` and
`NSAppTransportSecurity`. `.swiftlint.yml` needs no change.

**Rationale**: FR-030 and Constitution VI.4 as amended in 1.3.0: the app uses the network only
through GameKit; the check keeps every other path closed and names exactly where GameKit may appear.

## R15 Project and App Store Connect

**Decision**: add the Game Center capability (`checkers.entitlements` with
`com.apple.developer.game-center`) to the app target, and turn on Game Center for the app in App
Store Connect (owner, through the website; the API key cannot). `release.sh check` gains the
entitlement check. No leaderboards or achievements are configured (FRD section 19).

## R16 Logging

**Decision**: a new `Log.online` category: match start and end, the reason a game ended
("disconnected", "silence", "awayLimit", "badMessage", "illegalTurn", "version"), and message kinds,
all public; the friend's name and player IDs never appear (Constitution IX.3).

## R17 Accessibility of the new states

**Decision**: "Waiting for <name>", "<name> stepped away" and "Connection lost" are announced once
each; the side line "You: Light · vs <name>" is a static text read after the turn indicator; the
friend's steps are announced like the computer's (FR-011). The new screens' states join the
accessibility audit UI test, driven by the scripted matchmaker.
