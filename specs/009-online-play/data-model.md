# Data Model: Online Play

Types new or changed in E9. The engine (`CheckersEngine`) does not change. Everything here is in the
app target; `Features/Online/` unless noted.

## Opponent (changed, `Features/Setup/GameSetup.swift`)

| Case | Meaning |
|---|---|
| `computer` | unchanged |
| `twoPlayers` | unchanged |
| `online` | new: an invited friend. Never stored as setup's remembered choice (FR-006): `SetupStore` saves the last `computer` or `twoPlayers` setup only. |

## OnlineMessage

What one phone sends the other, JSON with a top-level protocol version.

| Field | Type | Rule |
|---|---|---|
| `v` | Int | `OnlineMessage.protocolVersion` = 1. Another value ends the game with `EndReason.version` (FR-020). |
| `kind` | String | One of the kinds below; an unknown kind ends the game with `badMessage`. |
| payload | per kind | as below |

| Kind | Payload | Sent when |
|---|---|---|
| `hello` | `nonce`: UInt64 | a game or rematch starts (R9) |
| `turn` | `steps`: [[from, to]] square names, 1 or more | the local player's turn ends |
| `resign` | none | the local player resigns |
| `away` | none | the scene goes to the background |
| `back` | none | the scene is active again within 30 s |
| `ping` | none | every 3 s while connected (R3) |
| `rematch` | none | the local player chooses Rematch |
| `done` | none | the local player chooses Done or Home |

Validation on receipt: decodes with `v` = 1; a `turn` arrives only during the friend's turn, every
step is legal in order for the friend's side, and the last step ends the turn; anything else ends
the game as `illegalTurn` or `badMessage`.

## OnlineMatch (`@Observable`, one per match)

| Field | Type | Meaning |
|---|---|---|
| `friendName` | String | the friend's Game Center display name, in memory only |
| `localSide` | Side? | drawn per game (R9); `nil` until both `hello`s arrived |
| `phase` | `OnlinePhase` | see transitions |
| `session` | GameSession? | the game on screen, created when sides are known |
| `isFriendAway` | Bool | between the friend's `away` and `back` |
| `localWantsRematch`, `friendWantsRematch` | Bool | at the result panel |

### OnlinePhase transitions

```
connecting ──both hello──► playing ──rules/resign end──► ended
    │                         │                          │ both rematch
    │                         │                          ▼
    │                         │                     connecting (new hello, new sides)
    └──────────── any failure ┴──────── any failure ─────┴──► lost(EndReason)
ended ──done (either)──► closed
lost ──OK──► closed (Home)
```

`EndReason`: `left` (friend chose Home or Done during a game), `disconnected` (GameKit reports the
friend gone), `silence` (15 s without a message, FR-017b), `awayLimit` (friend away over 30 s,
FR-017a), `badMessage`, `illegalTurn`, `version(friendIsNewer: Bool)`.

A `lost` game records nothing (FR-028). An `ended` game records one result (below).

## GameSession (changed, `Features/Game/`)

| Change | Rule |
|---|---|
| `setup.opponent == .online` | `playerSide` is the drawn local side; the friend's side is `playerSide.opponent`. |
| friend's turn | replaces the computer's: the board is locked (`remotePhase`), the turn indicator says "Waiting for <name>", then the received steps are applied with the computer's pacing and announcements (FR-010, FR-011). |
| local turn ends | the session hands the turn's steps to its owner (`onEvent(.turnPlayed(steps))`) to send. |
| Undo | `canUndo` is false online (FR-013). |
| saving | no `.saved` events online; `snapshot` is `nil` (FR-025). |
| ended | `.ended` as today; the owner records it as an online result. |

## Record (changed, `Features/Statistics/Record.swift`)

| Field | Type | Rule |
|---|---|---|
| `version` | Int | `currentVersion` = 2. Decoding accepts 1 and 2; other values are unreadable (FR-STAT-06 as today). |
| `easy`, `medium`, `hard` | Tally | unchanged |
| `online` | Tally | new; absent in version 1, read as zero (FR-029) |

`isEmpty` covers all four tallies.

## GameResult (changed)

| Field | Type | Rule |
|---|---|---|
| `category` | `.computer(Difficulty)` or `.online` | replaces `difficulty` |
| `kind` | win, loss, draw | from the local player's side, as today |

An online game ended by no legal moves, either resignation or a draw rule gives a result; a `lost`
game gives none (FR-028).

## Friend

No stored entity. The friend's display name and player ID live in `OnlineMatch` for one match and
are dropped with it; nothing about the friend is written to disk or logged (R16).
