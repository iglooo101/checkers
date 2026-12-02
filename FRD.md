# Functional Requirements Document: Checkers

Version 1.4 · 2026-12-01

Changes in 1.4 (for version 1.1 of the app): online play against an invited friend through Game
Center. Section 20 added (FR-ONL-01 to FR-ONL-14); sections 2, 3, 4, 5, 6 (FR-GAME-01), 9, 12,
13, 18 and 19 updated for it; FR-PRIV-01 reworded: the app uses the network only through Game
Center during online play.

Changes in 1.3.4: FR-AI-02 changed: every level plays more weakly. Easy, Medium and Hard look
1, 2 and 3 turns ahead, and Easy now and then gives a man away.

Changes in 1.3.3: FR-SET-05 added: at the default text size, Settings fits on screen without
scrolling.

Changes in 1.3.2: FR-SETUP-08 added: at the default text size, every Game setup choice fits on
screen without scrolling.

Changes in 1.3.1: FR-SETUP-07 added: Start stays on screen in Game setup without scrolling.

Changes in 1.3: FR-SND-05 added: when sound effects are on but cannot be played, Settings
says so and the app tries again with the next sound.

Changes in 1.2: FR-STAT-06 added: an unreadable record starts again from zero and the player is
told once.

Changes in 1.1: the first release is iPhone only (FR-PLAT-01 reworded, FR-PLAT-02 removed,
iPad added to section 19).

## 1. Purpose and scope

This document specifies how a player interacts with the Checkers app for iPhone: what they
see, what they can do, and how the app responds. It describes the target product, not the
current prototype. Implementation decisions (architecture, AI algorithm, storage format) belong in
feature plans and must satisfy the project constitution (`.specify/memory/constitution.md`).

Requirements use **MUST** for mandatory behavior and **SHOULD** for strong recommendations. Each
requirement has an ID (for example `FR-MOVE-03`) so specs, plans and tests can reference it.

## 2. Product summary

- A single player plays American checkers against the computer at one of three difficulty levels,
  or two players take turns on one device.
- From version 1.1, two players can also play a live game on their own iPhones: one invites a
  friend through Game Center (section 20).
- Everything except online play works offline. The app has no accounts or servers of its own and
  no analytics; online play uses only Apple's Game Center.
- The first release ships in English on iPhone, in portrait only.

## 3. Glossary

| Term | Meaning |
|---|---|
| Light / Dark | The two sides. Light moves first. |
| Man | An uncrowned piece. It moves and captures diagonally forward only. |
| King | A crowned piece. It moves and captures one square diagonally in any direction. |
| Capture chain | A sequence of one or more jumps made by one piece in one turn. |
| Movable piece | A piece of the side to move that has at least one legal move. |
| Saved game | The single unfinished game the app keeps for resuming. |
| Online game | A live game between two iPhones, started by inviting a friend through Game Center. |
| Friend | The other player in an online game, shown by their Game Center name. |
| Record | The player's win/loss/draw totals against the computer and in online games. |

## 4. Screens and navigation

```
Home
 ├── Continue ───────────────► Game
 ├── New game ─► Game setup ─► Game ─► Result panel ─► Play again / Home
 │                  └─ Online friend ─► Game Center invite ─► Online game ─► Rematch / Done
 │   (an accepted invite opens the online game from anywhere)
 ├── Statistics
 ├── Rules
 └── Settings
```

- **FR-NAV-01** The app MUST open on the Home screen.
- **FR-NAV-02** Home MUST offer New game, Statistics, Rules and Settings. It MUST also offer
  Continue, but only when a saved game exists.
- **FR-NAV-03** The Game screen MUST let the player return to Home at any time. Leaving does not end
  the game; it stays the saved game.
- **FR-NAV-04** Rules and Settings MUST also be reachable from the Game screen's menu, and returning
  from them MUST bring the player back to the same game position.

## 5. Starting a game

- **FR-SETUP-01** New game MUST open Game setup, where the player chooses the opponent:
  **Computer**, **Two players** or **Online friend** (section 20).
- **FR-SETUP-02** With Computer, the player MUST choose a difficulty (**Easy**, **Medium**,
  **Hard**) and a side (**Light**, **Dark**, **Random**).
- **FR-SETUP-03** Game setup MUST preselect the opponent, difficulty and side used in the previous
  game. On first use the defaults are Computer, Easy and Light. Online friend is never
  preselected: after an online game, setup keeps the last Computer or Two players choice.
- **FR-SETUP-04** If a saved game exists, starting a new Computer or Two players game MUST first
  ask "Abandon current game?" Confirming discards the saved game; cancelling returns to setup
  with the saved game intact.
- **FR-SETUP-05** An abandoned game MUST NOT change the record.
- **FR-SETUP-06** Every game MUST start from the standard American checkers position: 12 men per
  side on the dark squares of the three rows nearest each player, with Light to move.
- **FR-SETUP-07** Start MUST stay on screen in Game setup without scrolling, whichever opponent is
  chosen and at every text size.
- **FR-SETUP-08** At the default text size, every Game setup choice MUST be on screen without
  scrolling on every supported iPhone. At accessibility text sizes the choices keep their full
  text and may scroll.

## 6. The game screen

- **FR-GAME-01** The Game screen MUST show the board and a turn indicator. It shows no other game
  information, such as piece counts, a move list or timers, except an online game's line with
  the player's side and the friend's name (FR-ONL-04).
- **FR-GAME-02** The turn indicator MUST state whose turn it is ("Light to move", "Dark to move").
  When a capture is mandatory it MUST say so ("Light to move · capture required").
- **FR-GAME-03** Against the computer, the player's own pieces MUST be at the bottom of the board,
  even when the player is Dark.
- **FR-GAME-04** In a two-player game, Light MUST be at the bottom, and the board MUST NOT rotate
  between turns.
- **FR-GAME-05** Players MUST be referred to as Light and Dark. Two-player games have no name
  entry.
- **FR-GAME-06** The Game screen menu MUST offer Undo, Resign, Rules, Settings and Home. An online
  game's menu has no Undo (FR-ONL-08).
- **FR-GAME-07** The board MUST be drawn in the board theme selected in Settings (see
  FR-SET-02).

## 7. Making moves

### 7.1 Selecting and moving

- **FR-MOVE-01** The player MUST be able to move by **tapping** a piece and then tapping a target
  square.
- **FR-MOVE-02** The player MUST also be able to move by **dragging** a piece onto a target square.
  Dropping it anywhere other than a legal target returns the piece to its square with no move
  made.
- **FR-MOVE-03** Tapping one of the player's movable pieces MUST select it. Tapping another movable
  piece switches the selection. Tapping the selected piece again, or any square that is not a legal
  target, clears the selection.
- **FR-MOVE-04** Only pieces of the side to move can be selected. During the computer's turn the
  board MUST NOT accept input.
- **FR-MOVE-05** If a capture is mandatory and the player taps a piece that cannot capture, the app
  MUST tell them a capture is required and MUST NOT select that piece.

### 7.2 Move aids

- **FR-AID-01** When the move hints setting is on, the board MUST highlight every movable piece of
  the side to move. When a capture is mandatory, only pieces that can capture are highlighted.
- **FR-AID-02** When the move hints setting is on and a piece is selected, the board MUST highlight
  its legal target squares.
- **FR-AID-03** The selected piece MUST always be visibly marked, whether hints are on or off.
- **FR-AID-04** Move hints MUST be on by default.

### 7.3 Capture chains

- **FR-CHAIN-01** A multi-jump capture MUST be entered **one jump at a time**. After each jump the
  piece stays on its landing square, and the captured piece is removed.
- **FR-CHAIN-02** After a jump, if the same piece can jump again, the turn MUST continue with that
  piece selected. Only its next legal jumps are shown as targets (when hints are on), and no other
  piece can be selected.
- **FR-CHAIN-03** The turn MUST end when the moving piece has no further jump or when a man reaches
  the far row and is crowned.

## 8. Rules (American checkers)

- **FR-RULE-01** The board MUST be 8×8, and play MUST use only the dark squares.
- **FR-RULE-02** A man MUST move one square diagonally forward onto an empty square.
- **FR-RULE-03** A man MUST capture by jumping diagonally forward over an adjacent opposing piece
  onto the empty square beyond it.
- **FR-RULE-04** A king MUST move and capture like a man, but in all four diagonal directions,
  one square at a time (no flying kings).
- **FR-RULE-05** Capturing MUST be mandatory. If any capture is available, the player MUST make a
  capture, but may choose which one. They do not have to choose the longest chain.
- **FR-RULE-06** A capture chain MUST continue while the moving piece can keep jumping
  (see FR-CHAIN-02).
- **FR-RULE-07** A man reaching the far row MUST be crowned king, and crowning MUST end the turn.

## 9. Ending a game

- **FR-END-01** **No legal moves:** A side to move that has no legal move (including having no
  pieces) MUST lose.
- **FR-END-02** **Resignation:** The player MUST be able to resign from the game menu after
  confirming. Against the computer, the human player resigns. In a two-player game, the side whose
  turn it is resigns.
- **FR-END-03** **Draw by repetition:** The game MUST end in a draw when the same position with the
  same side to move occurs for the third time.
- **FR-END-04** **Draw by no progress:** The game MUST end in a draw after 40 consecutive moves by
  each side (80 turns in total) with no capture and no man moved.
- **FR-END-05** There MUST be no draw offers and no draw by agreement.
- **FR-END-06** When a game ends, a result panel MUST appear over the board. It states the outcome
  and reason (for example "Dark wins: no moves left", "Light resigned", "Draw by repetition") and
  offers **Play again** and **Home**. The final position MUST stay visible behind it. An online
  game's result panel offers Rematch and Done instead (FR-ONL-10).
- **FR-END-07** Play again MUST start a new game with the same opponent, difficulty and side
  settings. For a side of Random, it assigns a new random side.
- **FR-END-08** A finished game MUST NOT be the saved game. After it ends, Continue is no longer
  offered.

## 10. Undo

- **FR-UNDO-01** The player MUST be able to undo moves repeatedly, back to the start of the game.
- **FR-UNDO-02** In a two-player game, each undo MUST take back the last turn, whichever side made
  it.
- **FR-UNDO-03** Against the computer, each undo MUST take back the player's last turn and the
  computer's reply, returning to the player's turn. Undo MUST be unavailable until the player has
  made at least one move.
- **FR-UNDO-04** If undo is used while the computer is thinking, the app MUST cancel the computer's
  turn and take back the player's last turn.
- **FR-UNDO-05** Undo during an unfinished capture chain MUST restore the position from before the
  chain began.
- **FR-UNDO-06** Undo MUST be unavailable after a game has ended.
- **FR-UNDO-07** Undo MUST restore the full game state, including the turn and the draw-rule
  counters.
- **FR-UNDO-08** Using undo MUST NOT change how the game counts in the record.

## 11. Computer opponent

- **FR-AI-01** The computer MUST play only legal moves under section 8.
- **FR-AI-02** The three difficulty levels MUST differ noticeably in strength. Easy is beatable by a
  beginner, and Hard is a challenge for an experienced casual player. Easy MUST look 1 turn ahead
  (its own turn), Medium 2 (its turn and the player's reply) and Hard 3; each level also sees the
  captures that follow the last turn it looks at. Easy MUST now and then give a man away, and
  never two men in one turn.
- **FR-AI-03** The computer MUST show a "thinking" indicator during its turn and MUST make its move
  after a short pause of about 0.5–1 second, even if it chose sooner.
- **FR-AI-04** The app MUST stay responsive while the computer thinks. The menu, Undo and Home MUST
  keep working.
- **FR-AI-05** When the computer plays a capture chain, the board MUST show each jump in order so
  the player can follow it.
- **FR-AI-06** If the computer plays Light, it MUST make the first move when the game starts.

## 12. Saving and resuming

- **FR-SAVE-01** The app MUST save the unfinished game automatically after every turn and when the
  app goes to the background. The player never saves manually. Online games are never saved
  (FR-ONL-11).
- **FR-SAVE-02** The app MUST keep at most one saved game.
- **FR-SAVE-03** Continue MUST restore the saved game exactly: the position, side to move, opponent
  and difficulty, undo history and draw-rule counters.
- **FR-SAVE-04** If the game was saved during the computer's turn, the computer MUST make its move
  after the game resumes.
- **FR-SAVE-05** If a saved game cannot be read, the app MUST discard it, hide Continue and tell the
  player that the previous game could not be restored.

## 13. Statistics

- **FR-STAT-01** The Statistics screen MUST show wins, losses and draws against the computer for
  each difficulty level, and in a separate Online section, wins, losses and draws in online games
  (FR-ONL-12).
- **FR-STAT-02** A game against the computer MUST be recorded when it ends by no legal moves,
  resignation (a loss for the player) or a draw rule.
- **FR-STAT-03** Two-player games and abandoned games MUST NOT be recorded. Online games are
  recorded as FR-ONL-12 says.
- **FR-STAT-04** When no game has been recorded, Statistics MUST show an empty state that explains
  how to get a record.
- **FR-STAT-05** The record cannot be reset in this release.
- **FR-STAT-06** If the record cannot be read, the app MUST start it again from zero and tell the
  player once that it could not be restored.

## 14. Settings

- **FR-SET-01** Settings MUST contain: board theme, sound effects on/off and move hints on/off.
- **FR-SET-02** Board theme MUST offer **Classic**, **Modern** and **Playful**. The default is
  Classic. Each theme option MUST show a small preview of the board.
- **FR-SET-03** Setting changes MUST take effect immediately, including in a game in progress, and
  MUST persist across launches.
- **FR-SET-04** Sound effects MUST be on by default.
- **FR-SET-05** At the default text size, every Settings control and the move hints explanation
  MUST be on screen without scrolling on every supported iPhone and in iPhone compatibility mode on
  iPad. At accessibility text sizes the theme options keep their full text and may scroll.

## 15. Sound

- **FR-SND-01** When sound effects are on, the app MUST play distinct sounds for a move, a capture,
  a crowning and the end of a game.
- **FR-SND-02** Sounds MUST respect the device's silent mode and volume.
- **FR-SND-03** The app has no haptic feedback and no music in this release.
- **FR-SND-04** Pieces move without animation. A moved piece appears directly on its target square,
  and captured pieces disappear when they are jumped.
- **FR-SND-05** If sound effects are on but sounds cannot be played, Settings MUST say so, and the
  app MUST try again with the next sound. The game goes on without sound meanwhile.

## 16. Rules screen

- **FR-HELP-01** A Rules screen MUST explain, briefly and with illustrations, the setup, moving,
  mandatory capture, capture chains, crowning, how a game is won and drawn, and the app's undo and
  resign options.
- **FR-HELP-02** The Rules screen MUST be reachable from Home and from the Game screen menu.

## 17. Accessibility

- **FR-A11Y-01** Every square MUST be a VoiceOver element whose label states its coordinate and
  contents. Columns are a–h from left to right and rows 1–8 from Light's side, for example
  "c3, Light man, can move" or "d4, empty, legal target".
- **FR-A11Y-02** A VoiceOver user MUST be able to move square by square: double-tap a piece to
  select it, then double-tap a target square. Capture chains continue one jump at a time.
- **FR-A11Y-03** VoiceOver MUST announce each move, including the opponent's (for example "Dark
  c5 to d4", "Light captures d4", "Light crowned on b8"), plus turn changes, mandatory captures and
  the game result.
- **FR-A11Y-04** Every screen MUST support Dynamic Type up to the largest accessibility size
  without losing essential content, MUST render correctly in Dark Mode, and MUST meet the
  constitution's accessibility gates (Principle V).
- **FR-A11Y-05** Light and dark pieces, kings, selection and hints MUST be distinguishable without
  relying on color alone in every theme.

## 18. Devices, language and privacy

- **FR-PLAT-01** The app MUST run on iPhone only, in portrait orientation, and size the board to
  fit every supported iPhone screen.
- **FR-PLAT-02** *Removed in v1.1: iPad is out of scope for the first release (see section 19).*
- **FR-PLAT-03** The first release MUST ship in English. All user-facing text MUST be localizable.
- **FR-PRIV-01** All data (saved game, record, settings) MUST stay on the device. The app MUST NOT
  use the network except through Game Center during online play, MUST NOT have servers or
  accounts of its own and MUST NOT collect analytics. Everything except online play MUST work
  without a network connection.
- **FR-PRIV-02** The app MUST NOT request any system permission. Signing in to Game Center is
  Apple's own sheet, not a permission. If online play turns out to need one (for example Local
  Network), this requirement is decided again before version 1.1 ships.

## 19. Out of scope

These are excluded from this release by decision:

- Random online opponents, turn-by-turn online games, chat, achievements and leaderboards, and
  records per friend
- Rule variants other than American checkers, and rule options
- Draw offers or draw by agreement
- Game clocks and timers
- Haptics, music and move animation
- Piece counts, a move list or notation, game history and replays
- Hints that suggest moves, and an interactive tutorial
- Player names, multiple saved games and resetting statistics
- Languages other than English, iPad, and iPhone landscape

## 20. Online play

Added in 1.4, for version 1.1 of the app. Two players play a live game on their own iPhones,
each with the app open; there is no own server.

*Planned for version 1.1: E9 (#207) adds the tests and removes this line.*

- **FR-ONL-01** With **Online friend** chosen in Game setup, Start MUST sign the player in to Game
  Center if needed (Apple's sheet, the first time only) and then open Apple's invite screen, where
  the player invites one friend. Offline play MUST never ask the player to sign in.
- **FR-ONL-02** A friend who accepts an invite MUST land directly in the online game, from
  anywhere in the app. A Computer or Two players game on screen is saved first, as when the app
  goes to the background.
- **FR-ONL-03** If Game Center is turned off, sign-in is declined or the invite fails, the app
  MUST say that online play needs Game Center and return to Game setup.
- **FR-ONL-04** Sides MUST be drawn at random for every online game, rematches included. Both
  phones MUST show, for the whole game, a line under the turn indicator with their player's side
  and the friend's Game Center name: "You: Light · vs <name>" or "You: Dark · vs <name>".
- **FR-ONL-05** Each phone MUST show its own player's pieces at the bottom of the board.
- **FR-ONL-06** During the friend's turn the board MUST be locked and the turn indicator MUST say
  "Waiting for <name>". The friend's turn MUST then appear step by step, a capture chain one jump
  at a time as for the computer (FR-AI-05), with sounds and VoiceOver announcements (FR-A11Y-03).
- **FR-ONL-07** Each phone MUST check every turn it receives against the rules (section 8). A turn
  the rules reject, a message the app cannot read or a friend's app that is too old or too new
  MUST end the game as "Connection lost" (FR-ONL-09).
- **FR-ONL-08** An online game's menu MUST offer Resign, Rules, Settings and Home, and MUST NOT
  offer Undo. Resign is available only on the player's own turn; resigning (after confirming)
  ends the game and the friend wins.
- **FR-ONL-09** If either player leaves the game (Home) or loses the connection, both players MUST
  see "Connection lost". The game ends with no result and is not recorded. A player whose app goes
  to the background may return within 30 seconds and the game goes on; meanwhile the friend sees
  "<name> stepped away", and after 30 seconds the game ends as "Connection lost". Opening Rules or
  Settings from the game does not leave it. A phone that hears nothing from the friend's phone
  for 15 seconds treats the connection as lost; a shorter dip does not end the game.
- **FR-ONL-10** When an online game ends, the result panel MUST offer **Rematch** and **Done**.
  Rematch starts a new game, with sides drawn again, once both players choose it while still
  connected. Done returns Home and ends the match.
- **FR-ONL-11** Online games MUST NOT be saved, and Continue MUST NOT offer them. A saved Computer
  or Two players game MUST stay unchanged while the player plays online.
- **FR-ONL-12** Statistics MUST record an online game that ends by no legal moves, resignation or
  a draw rule, as a win, loss or draw in the Online section. A game that ends as "Connection lost"
  MUST NOT be recorded.
- **FR-ONL-13** Move hints, the board theme and sound effects MUST follow each phone's own
  settings.
- **FR-ONL-14** Online play MUST only be with a friend the player invites through Game Center.
