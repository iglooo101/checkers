# Contract: Online Match

How two phones run one online match. The seams (`MatchConnection`, `OnlineMatchmaker`) are what the
tests drive; the GameKit adapters must behave the same way (research R1, R11).

## Seams

```swift
/// One live link to the friend's phone.
@MainActor protocol MatchConnection: AnyObject {
    var events: AsyncStream<ConnectionEvent> { get }
    func send(_ message: OnlineMessage) throws(OnlineError)
    func close()
}

enum ConnectionEvent: Equatable, Sendable {
    case received(Data)       // raw bytes; decoding is OnlineMatch's job
    case friendDisconnected
}

/// Finding the friend: sign-in, inviting, accepting.
@MainActor protocol OnlineMatchmaker {
    /// Signs in if needed; throws `.gameCenterUnavailable` when off or declined.
    func signIn() async throws(OnlineError)
    /// Shows Apple's invite screen; returns when a friend joined, throws when cancelled or failed.
    func inviteFriend() async throws(OnlineError) -> MatchStart
    /// Invitations the player accepted from outside the app, as they arrive.
    var acceptedInvites: AsyncStream<MatchStart> { get }
}

struct MatchStart {
    let connection: any MatchConnection
    let friendName: String
    let localPlayerSortsFirst: Bool   // the R9 tie-break
}

enum OnlineError: Error, Equatable {
    case gameCenterUnavailable   // FR-005
    case inviteCancelled          // back to setup, no message
    case inviteFailed             // FR-005
    case sendFailed               // ends the game as "Connection lost"
}
```

Fakes: `PairedFakeConnection.pair()` returns two linked ends; each end can `drop()`, `garble()`,
`inject(Data)` and hold or release messages. `ScriptedMatchmaker(script:)` plays a named script
(`invite-ok`, `invite-cancel`, `no-game-center`, `incoming-invite`, `friend-drops`,
`friend-away-back`, `friend-away-gone`, `rematch`) with a scripted friend on the other end.

## Timeline of a game

1. **Start** (setup Start, or an accepted invite): `signIn` then `inviteFriend` (inviter) or the
   accepted `MatchStart` (invitee). A local game on screen is saved first (FR-004). Phase
   `connecting`.
2. **Hello**: both send `hello(nonce)`; on receiving the friend's, sides are drawn (R9) and a
   `GameSession` is created with `playerSide` = local side. Phase `playing`. The side line shows.
3. **Turns**: Light moves first. The local player's turn is sent whole when it ends. The friend's
   turn is validated (data-model "Validation on receipt") and shown step by step: 0.5 s before the
   first step and between jumps, as for the computer.
4. **Pings**: every 3 s from `connecting` until the match closes.
5. **End by rules or resignation**: Resign is offered only on the local player's turn, so no
   friend's turn can be in flight; `resign` is sent before the local result shows; a received
   `resign` ends the game with the friend resigned, and one that arrives on the local player's
   turn or after the game ended is a `badMessage`. Both phones show the result panel; each records
   one result once. Phase `ended`.
6. **Rematch / Done**: `rematch` from both → back to step 2 with new nonces. `done` from either →
   the other phone's Rematch is disabled ("<name> left"), Done still returns Home. Phase `closed`.

## Failures (every path ends in `lost` or a result, FR-021)

| Event | During `connecting`/`playing` | At the result panel (`ended`) |
|---|---|---|
| friend sends `done` (Home) | lost(`left`) | Rematch disabled |
| `friendDisconnected` | lost(`disconnected`) | Rematch disabled |
| 15 s without any message, friend not away | lost(`silence`) | Rematch disabled |
| `away`, no `back` within 30 s | lost(`awayLimit`) | Rematch disabled |
| undecodable message, unknown kind | lost(`badMessage`) | lost(`badMessage`) |
| `v` ≠ 1 | lost(`version`) | n/a |
| an invitation while a match is open | declined; the match goes on | declined |
| `turn` out of turn or rejected by the engine | lost(`illegalTurn`) | lost(`illegalTurn`) |
| `send` throws | lost(`disconnected`) | Rematch disabled |
| local player chooses Home | sends `done`, closes, Home; nothing recorded | Done |
| local app background | sends `away`; ≤ 30 s: `back` and go on; > 30 s: lost(`awayLimit`) on return | same |

On `lost`, any half-shown friend's turn stops at once; the board shows the last complete position
under a "Connection lost" alert with OK (to Home); nothing is recorded (FR-028).

## Guarantees the tests check

- Two sessions over a `PairedFakeConnection` playing scripted games end in identical `GameState`s and
  opposite results (SC-003).
- Every row of the failures table, at each phase (SC-005).
- Sides: over 1,000 draws with random nonces both sides occur, the two phones never agree on the
  same side, and the tie-break settles equal nonces.
- No `.saved` event and no `SavedGameStore` write during an online game; a saved local game is
  byte-identical before and after (FR-025, FR-026).
- The record gains exactly one online result per `ended` game and none per `lost` game (FR-028).
