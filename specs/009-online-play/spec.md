# Feature Specification: Online Play

**Feature Branch**: `009-online-play`

**Created**: 2026-12-01

**Status**: Draft

**Input**: User description: "E9 Online play (#207), version 1.1 of Checkers. Use the existing branch 009-online-play (already created from main; do not create another). Scope: FRD.md 1.4 section 20 Online play, FR-ONL-01 to FR-ONL-14, plus the related changes in sections 2-6, 9, 12, 13, 18 (FR-PRIV-01, FR-PRIV-02) and 19. The owner-approved design is in GitHub issue #207 (decisions, what players see, how it fits the code, privacy, tests, open research): live games against an invited friend through Game Center (GameKit live match, no own server); random sides every game including rematches; each phone shows its own side at the bottom; the friend's turn plays step by step with "Waiting for <name>"; every received turn is checked by the engine, and an illegal turn, unreadable message or incompatible version ends the game as Connection lost; no undo online; leaving, a lost connection or suspension ends with no result and is not recorded; Rematch and Done; online games are never saved and the local saved game is untouched; a separate Online record in Statistics (Record version 1 to 2, 1.0 records must still load); offline play never asks to sign in. Open research to carry as questions: whether the App Store privacy label stays Data Not Collected, whether a GameKit live match triggers the Local Network permission (FR-PRIV-02), whether Apple's invite screen can invite through Messages, and whether the simulator can be the second player (the owner has one iPhone)."

## Clarifications

### Session 2026-12-01

- Q: If a player briefly leaves the app during an online game, should the game end at once or
  survive a short absence? → A: It survives up to 30 seconds away; meanwhile the friend sees
  "<name> stepped away", and after 30 seconds both see "Connection lost" (FRD FR-ONL-09 revised
  in 1.4 before release).
- Q: During an online game, how should the screen show which side you play and who your friend
  is? → A: A permanent short line under the turn indicator, "You: Light · vs <name>", for the
  whole game (FRD FR-ONL-04 and FR-GAME-01 revised in 1.4 before release).
- Q: When a friend's phone drops off the network without warning, how quickly must "Connection
  lost" appear on the other phone? → A: Within 15 seconds; a signal dip shorter than that does
  not end the game.
- *Added after `/speckit-analyze`*: a resignation could cross the friend's game-ending turn and
  leave the two phones with different results. The owner chose: online, Resign is available only
  on the player's own turn, so no turn can be in flight (FRD FR-ONL-08 revised in 1.4 before
  release).

## User Scenarios & Testing *(mandatory)*

Users are the app's existing players, now with a friend who has their own iPhone and the app:
beginners to experienced casual players, including VoiceOver users. Both players have Game Center
on their iPhones. This slice builds on the rules engine (E2), the game screen (E3), the computer's
step-by-step turns (E4), saving and statistics (E5), sound and settings (E6), VoiceOver (E7) and
version 1.0 (E8). Version 1.0's offline play stays as it is.

### User Story 1 - Invite a friend and play a live game (Priority: P1)

A player chooses Online friend in Game setup, signs in to Game Center the first time, and invites
a friend from Apple's invite screen. The friend accepts from the invitation and lands straight in
the game. Sides are drawn at random; each phone says which side its player has and shows the
friend's name, with its own pieces at the bottom. Each player moves on their own phone; while the
friend thinks, the board is locked and says "Waiting for <name>", and the friend's turn then
appears step by step with sounds and announcements. The game ends by the usual rules or a
resignation, and both phones show the same result. (FR-ONL-01, FR-ONL-02, FR-ONL-04 to FR-ONL-08,
FR-ONL-13, FR-ONL-14, FR-SETUP-01, FR-GAME-06, FR-END-06)

**Why this priority**: This is the feature: two people playing each other on their own phones.
Every other story depends on a game existing.

**Independent Test**: On two signed-in iPhones, invite from one, accept on the other, play a game
to a win (or resign), and check both phones show the same moves, the same sides and the same
result.

**Acceptance Scenarios**:

1. **Given** Game setup, **When** the player looks at the opponent choices, **Then** they are
   Computer, Two players and Online friend.
2. **Given** a player not yet signed in to Game Center, **When** they choose Online friend and
   Start, **Then** Apple's sign-in sheet appears, and after signing in, Apple's invite screen
   opens.
3. **Given** a signed-in player, **When** they choose Online friend and Start, **Then** Apple's
   invite screen opens at once, and they can invite one friend.
4. **Given** an invitation from a friend, **When** the player accepts it, **Then** the app opens on
   the online game, wherever it was, with no further step.
5. **Given** a new online game, **When** it starts, **Then** each phone shows a line under the
   turn indicator, "You: Light · vs <name>" or "You: Dark · vs <name>", for the whole game; the
   two phones hold opposite sides, and <name> is the friend's Game Center name.
6. **Given** an online game, **When** the board is shown, **Then** each player's own pieces are at
   the bottom of their phone's board.
7. **Given** it is the friend's turn, **When** the player looks at their phone, **Then** the board
   does not accept moves and the turn indicator says "Waiting for <name>".
8. **Given** the friend plays a turn with a capture chain, **When** it reaches the player's phone,
   **Then** the jumps appear one at a time, as for the computer, with the move sounds and, with
   VoiceOver on, one announcement per step.
9. **Given** an online game, **When** the player opens the game menu, **Then** it offers Resign,
   Rules, Settings and Home, and no Undo; Resign is available only on the player's own turn.
10. **Given** an online game and the player's turn, **When** the player resigns and confirms,
    **Then** both phones show the result panel with the friend as the winner.
11. **Given** an online game, **When** a side has no legal move or a draw rule applies, **Then**
    both phones show the same result panel at the same position.
12. **Given** two phones with different settings, **When** they play each other, **Then** each
    phone shows its own board theme and move hints and plays sounds by its own setting.

---

### User Story 2 - A broken connection ends the game cleanly (Priority: P1)

When something goes wrong, neither player is left waiting forever or sees a game that no longer
matches. If either player goes Home, loses the connection or stays away from the app for more than
30 seconds, both see "Connection lost" and the game ends with no result. The same happens if a
received turn is not legal, a message cannot be read or the friend's app version cannot play with
this one. If Game Center is off or sign-in is declined, the player is told online play needs Game
Center. (FR-ONL-03, FR-ONL-07, FR-ONL-09)

**Why this priority**: A live game over the network fails in many ways; without this, a single
dropped connection freezes a game or records a false result. It ships together with Story 1.
A short absence (up to 30 seconds in the background) does not end the game.

**Independent Test**: In an online game, turn on Airplane Mode on one phone (or choose Home), and
check both phones show "Connection lost" and that Statistics is unchanged.

**Acceptance Scenarios**:

1. **Given** an online game, **When** one player chooses Home, **Then** that player is on Home and
   the friend sees "Connection lost"; the game is not recorded on either phone.
2. **Given** an online game, **When** one phone loses its network connection, **Then** both phones
   show "Connection lost" and the game is not recorded.
3. **Given** an online game, **When** one player sends the app to the background, **Then** the
   friend sees "<name> stepped away"; if the player comes back within 30 seconds the game goes
   on, and otherwise it ends as "Connection lost" on both phones.
4. **Given** an online game, **When** the player opens Rules or Settings from the game menu and
   comes back, **Then** the game goes on as before.
5. **Given** a turn arrives that the rules reject, or a message that cannot be read, **When** the
   phone receives it, **Then** the game ends as "Connection lost" and nothing illegal is shown on
   the board.
6. **Given** the friend's app speaks an incompatible version, **When** the game starts, **Then** it
   ends as "Connection lost" and the player is told their friend needs to update the app (or that
   they need to).
7. **Given** Game Center is turned off, or the player declines to sign in, or the invitation fails,
   **When** they choose Online friend and Start, **Then** the app says online play needs Game
   Center and returns to Game setup.

---

### User Story 3 - Rematch or finish (Priority: P2)

At the end of an online game, both players can ask for a rematch while still connected; when both
have asked, a new game starts with sides drawn again. Done ends the match and returns Home.
(FR-ONL-04, FR-ONL-10)

**Why this priority**: Friends usually play more than one game; without Rematch they must invite
each other again each time. It is not needed for a first game.

**Independent Test**: Finish an online game, choose Rematch on both phones, and check a new game
starts with sides drawn again; then finish and choose Done on one phone.

**Acceptance Scenarios**:

1. **Given** an online game has ended, **When** the result panel appears, **Then** it offers
   Rematch and Done.
2. **Given** both players are still connected, **When** both choose Rematch, **Then** a new game
   starts from the standard position with sides drawn again.
3. **Given** one player chose Rematch, **When** the friend has not chosen yet, **Then** the player
   sees that the rematch waits for the friend.
4. **Given** the result panel, **When** a player chooses Done, **Then** that player returns Home
   and the friend can no longer rematch.
5. **Given** the result panel, **When** the connection is lost, **Then** Rematch is no longer
   possible and Done still returns Home.

---

### User Story 4 - An Online record in Statistics (Priority: P2)

Statistics gains an Online section with wins, losses and draws in online games. Games that end by
the rules or a resignation count; games that end as "Connection lost" do not. The record of games
against the computer is unchanged, and a record from version 1.0 still loads after the update.
(FR-ONL-12, FR-STAT-01, FR-STAT-03)

**Why this priority**: Players like to see how they do against friends, but online play works
without it.

**Independent Test**: Win one online game and lose one by resigning, lose a third to a lost
connection, and check the Online section shows one win and one loss; install the update over 1.0
with games recorded and check the computer record is intact and Online starts at zero.

**Acceptance Scenarios**:

1. **Given** an online game ends by the rules or a resignation, **When** the player opens
   Statistics, **Then** the Online section counts it once, as a win, loss or draw.
2. **Given** an online game ends as "Connection lost", **When** the player opens Statistics,
   **Then** nothing has changed.
3. **Given** a record kept by version 1.0, **When** version 1.1 opens for the first time, **Then**
   every computer result is still there and the Online section starts at zero.
4. **Given** no online game has been recorded, **When** the player opens Statistics, **Then** the
   Online section shows zero or an empty state, and the computer record shows as before.

---

### User Story 5 - Online play leaves offline play alone (Priority: P2)

Players who never play online notice nothing new besides the extra choice in setup: offline play
never asks them to sign in, and their saved game is never touched by an online game. An invitation
accepted in the middle of a local game saves that game first, so Continue brings it back later.
(FR-ONL-01, FR-ONL-02, FR-ONL-11, FR-SETUP-03, FR-SETUP-04, FR-SAVE-01, FR-PRIV-01)

**Why this priority**: Version 1.0's promises (offline play, automatic saving) must hold for
everyone after the update.

**Independent Test**: With a saved local game, play and finish an online game, then check Home
offers Continue and it restores the local game unchanged; play offline with Game Center signed out
and check no sign-in is ever asked for.

**Acceptance Scenarios**:

1. **Given** a player who chooses Computer or Two players, **When** they play, **Then** the app
   never asks them to sign in to Game Center and works without a network connection.
2. **Given** a saved local game, **When** the player plays an online game to its end, **Then**
   Continue on Home restores the local game exactly as it was.
3. **Given** a local game on screen, **When** the player accepts an invitation, **Then** the local
   game is saved first and later restored by Continue.
4. **Given** an online game in progress, **When** the app is closed and opened again, **Then** Home
   does not offer the online game through Continue.
5. **Given** the last game was online, **When** the player opens Game setup, **Then** the opponent
   preselected is the last Computer or Two players choice, never Online friend.
6. **Given** a saved local game, **When** the player starts an online game, **Then** the app does
   not ask "Abandon current game?".

---

### Edge Cases

- Both players invite each other at the same time: only one game must start between them; the
  other invitation is dropped or declined.
- An invitation arrives while the player is already in an online game: it is declined or ignored;
  the current game goes on.
- An invitation arrives while the player is on Game setup, Rules or Settings: the online game opens
  as from anywhere else.
- The friend declines or ignores the invitation: the inviting player can cancel from Apple's invite
  screen and returns to Game setup.
- A capture chain is half shown when the connection drops: the game ends as "Connection lost"; the
  board is not left in a half-played state that could be continued.
- A player tries to resign during the friend's turn: Resign is unavailable until the friend's
  turn has been shown, so a resignation never crosses a turn in flight.
- The connection drops after the last move but before both phones show the result: each phone
  records only a result its own rules reached; neither records a game it saw as "Connection lost".
- Both players choose Rematch and then one loses the connection before the new game starts: both
  see "Connection lost" and nothing is recorded for the game that never started.
- A player is away for under 30 seconds while it is their own turn: when they return the board is
  as they left it; the friend saw "<name> stepped away" and then the usual "Waiting for <name>".
- The connection drops while a player is away: the game ends as "Connection lost" without waiting
  for the 30 seconds to pass.
- A player turns the phone sideways or changes the text size during an online game: the game goes
  on, as for offline games.
- The friend's Game Center name is long or uses another script: it is shown in full or truncated
  cleanly, never overlapping the board.
- With VoiceOver on, the friend's turn arrives while the player's focus is elsewhere: each step is
  announced once and focus follows the move, as for the computer.

## Requirements *(mandatory)*

### Functional Requirements

**Starting a game**

- **FR-001**: Game setup MUST offer Online friend beside Computer and Two players (FR-SETUP-01).
  Online friend has no difficulty or side choice.
- **FR-002**: Start with Online friend MUST sign the player in to Game Center when needed, using
  Apple's sign-in, and then open Apple's invite screen to invite exactly one friend (FR-ONL-01).
- **FR-003**: Offline play MUST never ask the player to sign in to Game Center (FR-ONL-01).
- **FR-004**: Accepting an invitation MUST open the online game from any screen of the app; a
  Computer or Two players game on screen is saved first (FR-ONL-02, FR-SAVE-01).
- **FR-005**: If Game Center is off, sign-in is declined or the invitation fails, the app MUST say
  that online play needs Game Center and return to Game setup (FR-ONL-03).
- **FR-006**: Game setup MUST never preselect Online friend, and starting an online game MUST NOT
  ask "Abandon current game?" (FR-SETUP-03, FR-SETUP-04).

**Playing**

- **FR-007**: Sides MUST be drawn at random for every online game, rematches included; the two
  phones always hold opposite sides (FR-ONL-04).
- **FR-008**: Each phone MUST show, for the whole game, a line under the turn indicator with its
  player's side and the friend's Game Center name: "You: Light · vs <name>" or "You: Dark · vs
  <name>" (FR-ONL-04, FR-GAME-01).
- **FR-009**: Each phone MUST show its own player's pieces at the bottom of the board (FR-ONL-05).
- **FR-010**: During the friend's turn the board MUST be locked and the turn indicator MUST say
  "Waiting for <name>" (FR-ONL-06).
- **FR-011**: The friend's turn MUST appear step by step, a capture chain one jump at a time at the
  computer's pace, with the move sounds and one VoiceOver announcement per step, and focus
  following the move (FR-ONL-06, FR-AI-05, FR-A11Y-03).
- **FR-012**: Each phone MUST check every received turn against the rules before showing it
  (FR-ONL-07).
- **FR-013**: An online game's menu MUST offer Resign, Rules, Settings and Home and MUST NOT offer
  Undo (FR-ONL-08, FR-GAME-06).
- **FR-014**: Resign MUST be available only on the player's own turn; resigning, after the usual
  confirmation, MUST end the game on both phones with the friend as the winner (FR-ONL-08,
  FR-END-02).
- **FR-015**: A game that ends by no legal moves or a draw rule MUST show the same result on both
  phones (FR-END-01, FR-END-03, FR-END-04).
- **FR-016**: Move hints, the board theme and sound effects MUST follow each phone's own settings
  (FR-ONL-13).

**When it goes wrong**

- **FR-017**: If either player goes Home or loses the connection, both players MUST see
  "Connection lost" and the game MUST end with no result (FR-ONL-09).
- **FR-017a**: If a player's app goes to the background, the friend MUST see "<name> stepped
  away". If the player returns within 30 seconds the game MUST go on as before; otherwise both
  players MUST see "Connection lost" and the game MUST end with no result (FR-ONL-09).
- **FR-017b**: A phone that hears nothing from the friend's phone MUST treat the connection as
  lost after at most 15 seconds of silence; a shorter dip that recovers MUST NOT end the game
  (FR-ONL-09).
- **FR-018**: Opening Rules or Settings from an online game MUST NOT end it (FR-ONL-09).
- **FR-019**: A received turn the rules reject, or a message the app cannot read, MUST end the game
  as "Connection lost" without showing anything illegal on the board (FR-ONL-07).
- **FR-020**: If the friend's app cannot play with this version, the game MUST end as "Connection
  lost" and the player MUST be told which side needs to update (FR-ONL-07).
- **FR-021**: The player MUST never be left on a game that can no longer progress: every way the
  connection or the friend can fail ends in "Connection lost" or a result.

**Ending and rematch**

- **FR-022**: The result panel of an online game MUST offer Rematch and Done instead of Play again
  and Home (FR-ONL-10, FR-END-06).
- **FR-023**: Rematch MUST start a new game, with sides drawn again, once both players have chosen
  it while connected; until then the player MUST see that the rematch waits for the friend
  (FR-ONL-10).
- **FR-024**: Done MUST return the player Home and end the match for both (FR-ONL-10).

**Saving and statistics**

- **FR-025**: Online games MUST NOT be saved, and Continue MUST NOT offer them (FR-ONL-11).
- **FR-026**: A saved Computer or Two players game MUST stay unchanged while the player plays online
  (FR-ONL-11).
- **FR-027**: Statistics MUST show an Online section with wins, losses and draws (FR-STAT-01,
  FR-ONL-12).
- **FR-028**: An online game that ends by no legal moves, resignation or a draw rule MUST be
  recorded once in the Online section; a game that ends as "Connection lost" MUST NOT be recorded
  (FR-ONL-12).
- **FR-029**: A record kept by version 1.0 MUST load in version 1.1 with every computer result
  intact and the Online section at zero.

**Privacy and accessibility**

- **FR-030**: The app MUST use the network only through Game Center, and only for online play; it
  MUST NOT have servers or accounts of its own or collect analytics (FR-PRIV-01).
- **FR-031**: The app MUST NOT request any system permission for online play. If research shows
  online play cannot work without one, the owner decides before version 1.1 ships (FR-PRIV-02).
- **FR-032**: The privacy page and the App Store privacy answers MUST describe online play
  accurately before version 1.1 ships.
- **FR-033**: Every new or changed screen and message MUST meet the accessibility gates already in
  force: VoiceOver labels, Dynamic Type to the largest size, Dark Mode and the accessibility audit
  (FR-A11Y-04).
- **FR-034**: Every new user-facing text MUST be in English and localizable (FR-PLAT-03).

### Key Entities *(include if feature involves data)*

- **Online game**: a live game between two phones. It has the two players (the local player and
  the friend), the side each holds, the rules state on each phone, and an outcome: a result by
  the rules or resignation, or "Connection lost". It is never saved.
- **Friend**: the other player, known only by their Game Center display name for the duration of
  the game. The app keeps nothing about them after the game.
- **Turn message**: what one phone sends the other: a whole turn (one move or a capture chain), a
  resignation, or a rematch request, labelled with a version so incompatible apps can tell.
- **Record**: the player's totals, now with an Online tally (wins, losses, draws) beside the
  per-difficulty totals against the computer; it stays on the device and loads records from
  version 1.0.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Two players who are both signed in can go from choosing Online friend to the first
  move on both phones in under one minute, including accepting the invitation.
- **SC-002**: With both phones on a normal Wi-Fi or mobile connection, a turn appears on the
  friend's phone within 1 second of being completed, before the step-by-step pacing.
- **SC-003**: In a hand test of at least 5 complete games between two devices, both phones show
  the same moves and the same result in every game.
- **SC-004**: When one phone loses its connection or goes Home, the other phone shows "Connection
  lost" within 15 seconds in every trial; when one phone stays in the background, the game ends
  within 5 seconds after its 30 seconds away; neither phone records the game.
- **SC-004a**: A player who leaves the app for less than 30 seconds and comes back finds the game
  unchanged in every trial.
- **SC-005**: 100% of illegal, unreadable or wrong-version messages in the automated tests end the
  game as "Connection lost" without an illegal position ever shown.
- **SC-006**: Every record saved by version 1.0 in the automated tests loads in version 1.1 with
  all computer results intact.
- **SC-007**: Offline play (Computer and Two players) completes without any network use or sign-in
  request, as checked by the App Privacy Report on the phone.
- **SC-008**: Every new screen passes the accessibility audit, and a VoiceOver user can play a full
  online game hearing each of the friend's moves announced once.
- **SC-009**: Version 1.0's blocking tests all still pass with online play added.

## Assumptions

- Both players have an iPhone with the app at version 1.1 or later, Game Center signed in (or they
  sign in when asked), and a working network connection. Game Center, sign-in and the invite
  screen are Apple's, and the app only starts and answers them.
- Players are friends who invite each other; there is no random matchmaking, chat, reporting or
  blocking (FR-ONL-14, FRD section 19), so no moderation is needed.
- Games are live: both players keep the app open. A game cannot be paused, resumed later or played
  at each player's own pace.
- The friend's turn is sent whole and then shown step by step at the computer's pace, so the
  pacing of the player's own phone, not the network, sets how a chain looks.
- The owner confirmed 15 seconds to show "Connection lost" (SC-004). If Game Center cannot meet
  it, the plan says so and the owner decides again.
- Version 1.0's computer record format is kept and extended; there is no migration step the player
  sees.
- No server, account or analytics is added; App Store Connect's Game Center setting is turned on
  for the app as part of this slice.

### Open questions for research (plan phase)

These do not change what players see; the plan settles them, and the owner decides where a
result conflicts with the FRD:

- Whether the App Store privacy label can stay "Data Not Collected" when Apple handles Game Center
  data for the app.
- Whether a live Game Center match makes iOS ask for the Local Network permission (FR-PRIV-02;
  FR-031).
- Whether Apple's invite screen can invite a friend through Messages, or only Game Center friends.
- Whether the iPhone simulator can be the second player in a real match, since the owner has one
  iPhone, and otherwise how the hand checks get a second device.
