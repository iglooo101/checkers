# Contract: Screens and Texts for Online Play

Changes to the screens of `specs/003-game-experience/contracts/screens.md` (as changed by E5 to E7).
Every text is in `Localizable.xcstrings` as a whole sentence with `<name>` as an argument.
Identifiers are for UI tests.

## Game setup

| Element | Identifier | Text |
|---|---|---|
| Opponent row | `setup.opponent.online` | "Online friend" |
| Difficulty and Side | hidden while Online friend is chosen | |
| Start | `setup.start` | "Start" (unchanged); with Online friend it signs in and opens Apple's invite screen |
| Game Center unavailable alert | `online.unavailable` | Title "Online play needs Game Center", message "Sign in to Game Center in Settings, then try again.", button OK (back to setup) |

## Game screen, online

| Element | Identifier | Text |
|---|---|---|
| Starting (phase `connecting`) | `online.connecting` | "Starting the game with <name>…" over the empty board, board locked, a progress indicator; the menu offers Home only |
| Turn indicator, own turn | `game.turn` | as today ("Light to move", "· capture required") |
| Turn indicator, friend's turn | `game.turn` | "Waiting for <name>" |
| Turn indicator, friend away | `game.turn` | "<name> stepped away" |
| Side line (new) | `online.sideLine` | "You: Light · vs <name>" or "You: Dark · vs <name>" |
| Menu | `game.menu` | Resign, Rules, Settings, Home (no Undo); Resign disabled during the friend's turn |
| Resign confirmation | | as today ("Resign as Light?") |

The side line sits directly under the turn indicator, in primary text, wraps at large sizes and
truncates a very long name in the middle; the board shrinks to fit as for a two-line indicator.

## Result panel, online

| Element | Identifier | Text |
|---|---|---|
| Outcome | `result.text` | as today ("Dark wins: no moves left", "<Side> resigned", draws) |
| Rematch | `result.rematch` | "Rematch"; after choosing: "Waiting for <name>…" (disabled) |
| Done | `result.done` | "Done" |
| Friend left | `online.friendLeft` | "<name> left." (Rematch disabled) |

## Connection lost

| Element | Identifier | Text |
|---|---|---|
| Alert | `online.lost` | Title "Connection lost", message per reason below, button OK (Home) |

| Reason | Message |
|---|---|
| left, disconnected, silence, awayLimit, badMessage, illegalTurn | "The game ended without a result." |
| version, friend newer | "Your friend has a newer version of Checkers. Update Checkers to play together." |
| version, friend older | "Your friend needs to update Checkers to play together." |

## Statistics

| Element | Identifier | Text |
|---|---|---|
| Online section (new) | `statistics.online` | heading "Online"; one sentence like the computer levels ("2 wins, 1 loss, 0 draws") |

Shown after the three computer levels; with no online game it reads "No online games yet." The
empty state of the whole screen (no game at all) is unchanged.

## VoiceOver

- "Waiting for <name>", "<name> stepped away" and the Connection lost alert are each announced once.
- The friend's steps are announced as the computer's are (E7 contract), focus staying where the
  player left it.
- The side line is one static element after the turn indicator.
