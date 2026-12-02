# Quickstart: Validating Online Play

Run from the repository root on the `009-online-play` branch.

## 1. Automated checks (no second device)

```sh
scripts/test.sh                       # blocking plan: unit, UI (scripted matchmaker) and engine tests
scripts/tests/run.sh                  # script tests, including test-no-network (GameKit allowed only
                                      # in Features/Online/GameKit*.swift) and test-traceability
python3 scripts/traceability.py --check   # every FR-ONL ID named by a test or manual check
scripts/check-format.sh --strict
```

Expected: everything passes; the matrix shows no "planned" or "missing" FR-ONL rows once E9 removes
the "*Planned" line from FRD section 20.

What the unit tests prove (contracts/online-match.md, "Guarantees"): two sessions over
`PairedFakeConnection` play full games to the same result; every failure row ends in "Connection
lost" with nothing recorded; sides are random and opposite; online games are never saved; version
1 records load (FR-029).

## 2. Spikes before story code (research S0 to S3)

Prerequisites: the phone (HKH16) signed in to Game Center with the owner's account; the Mac Studio
running the app from Xcode as "My Mac (Designed for iPhone)", signed in with a second Apple account;
Game Center turned on for the app in App Store Connect.

| Spike | Steps | Record in `checklists/validation.md` |
|---|---|---|
| S0 second device | Run on the Mac, sign in, invite the phone, play one move each way | works / fallback (tester's iPhone) |
| S1 away time | Background the phone 10 s, then 40 s | match kept 30 s? messages after return? |
| S2 Local Network | Fresh install with App Privacy Report on; game on the same Wi-Fi, then on mobile data | any permission prompt; the report's entries |
| S3 invites | Invite through a Messages suggestion and a Game Center friend; `inviteOnly` mode | each works? |

A spike result that breaks a spec promise (30 s away, no permission) goes to the owner before the
stories start.

## 3. Hand checks on two devices (release checklist rows for 1.1)

1. Setup › Online friend › Start: sign-in the first time, then Apple's invite screen.
2. The friend accepts from the notification and lands in the game; both show "You: … · vs <name>"
   with opposite sides, own pieces at the bottom.
3. Play to a win with at least one capture chain; both phones show the same moves and result; each
   phone's Statistics › Online counts it once.
4. Rematch on both: new game, sides drawn again. Resign: the friend wins on both phones.
5. Background one phone for 10 s: the other shows "<name> stepped away", then the game goes on.
   Background for 40 s: both show Connection lost; nothing recorded.
6. Airplane Mode on one phone: the other shows Connection lost within 15 s.
7. With a saved local game: play online, then Home › Continue restores the local game unchanged.
8. Offline play with Game Center signed out: never asked to sign in; App Privacy Report shows no
   network activity for Computer and Two players games.
9. VoiceOver on: the friend's moves are announced once each; "Waiting for <name>" is read.
