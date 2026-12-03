# Validation: Settings, Themes, Sound and Rules

Results of the quickstart scenarios ([../quickstart.md](../quickstart.md)) and the measurements the
plan relies on. Development Mac: Intel Core i9-9980HK, 2.4 GHz, Xcode 26.3, Swift 6.2.4.

## Baseline (before any slice code)

- 2026-10-24, branch `007-settings-themes-sound-and-rules` at `0c898e0` (no slice code yet; app
  code identical to `main`): `scripts/test.sh` passes on the iPhone 17 simulator: **264 tests**
  (133 app unit tests in 31 suites, 86 engine tests in 15 suites, 45 UI tests in 15 classes),
  14 min 53 s.

## Measurements from the plan (2026-10-23, research.md)

Taken with throwaway programs outside the repository while planning; the implementation
measurements below check the ones the code depends on.

- **Environment facts**: `GameSession(` appears 46 times in the app and its tests, so new
  initializer parameters get defaults; reading the three settings from `UserDefaults` takes
  2.4 µs, so they are read on the main actor before the first frame (R1); Python 3.14.3 on the Mac
  and Python 3 on CI's runners for the sound script.
- **R4, contrast** (WCAG, the 8 pairs of `US4ContrastTests`, the target blended at its alpha over
  the dark square, light and dark appearance): every pair passes 3:1 in all three themes.
  Weakest pair: Classic the target at 3.64:1 (E7, unchanged), Modern the target at 5.64:1,
  Playful the light piece on the dark piece at 4.16:1. The prototype's own colors fail: Modern's
  dark piece on its square 1.11:1, Playful's pieces on their squares 1.36:1 and 1.67:1 and
  against each other 2.28:1.
- **R6, sounds** (the prototype of `scripts/make-sounds.py`, seed 20261023): `move` 0.12 s,
  `capture` 0.22 s, `crowning` 0.45 s, `gameEnd` 1.2 s (FR-019: at most 0.5 s and 2 s); 10.6,
  19.4, 39.7 and 105.9 KB (176 KB in all); RMS −21.2, −21.8, −19.1 and −18.2 dBFS; two runs give
  byte-identical files; generation takes 0.4 s.
- **R7, players** (on the Mac, the closest proxy for an iPhone): loading and preparing the four
  `AVAudioPlayer`s takes 107 ms the first time, and each `play()` call 11–69 ms, so both run in
  the `SoundBank` actor, off the main actor. The actor compiles in Swift 6 with complete strict
  concurrency and no warnings.

## Implementation measurements

- Setup and Foundational (T001–T005), 2026-10-24: before T004 the new tests failed to compile
  (`build-for-testing`: no `Log.settings`, `Log.sound`). With it, `SettingsStoreTests`,
  `LoggingTests` and `PrivacyManifestTests` pass (12 tests), and all 141 app unit tests ran.
  Found on the way: `UserDefaults` skips a write that equals the stored value, and the number 0
  equals `false`, so the unreadable-value test removes the key before storing the bad value. The
  store reads only real booleans: 0, 1 and 3.5 are unreadable, though Foundation would convert
  them.
- US1 (T006–T010), 2026-10-24: before T009 the new tests failed to compile (no
  `GameSession.settings`). With T009 and T010, US1's independent test set passes on the iPhone 17
  simulator: 19 unit tests in 4 suites (`US1SettingsTests`, `US7NavigationTests`,
  `LocalizationTests`, `US3HintsDragTests`, unchanged) and 9 UI tests (`US1SettingsUITests`,
  `US7NavigationUITests`, `testUS5_auditSettings`). **Research R10 holds in the simulator**:
  `testUS1_launchArgumentSetsHints` launches with `-moveHints <false/>` and Settings shows hints
  off. A form's switch fills its row, so `setSwitch` taps near the trailing edge; `@Bindable`
  cannot bind through the router's `let settings`, so `SettingsView` binds to the settings object
  in its body. CI run 40069158202 on `5ee5297` (Setup, Foundational and US1) passed: `CI gate`
  green with both jobs.
- US2 (T011–T015), 2026-10-24: before T015 the new tests failed to compile (no `RulesContent`).
  With T014 and T015, US2's independent test set passes on the iPhone 17 simulator: 9 unit tests
  in 3 suites (`US2RulesTests`, `US7NavigationTests`, `LocalizationTests`) and 8 UI tests
  (`US2RulesUITests`, `US7NavigationUITests`, `testUS5_auditRules`). `US2RulesTests` reads
  contracts/rules-content.md itself and requires every title, text and picture description to
  match it word for word, so the contract stays the one source; `LocalizationTests` takes the
  Rules strings from `RulesContent`. Section texts: 364 words; descriptions: 156. CI run
  40071432056 on `4abbe44` passed every test, but `build-and-test` reached its 30-minute limit
  during "Launch timing" (25 minutes of build and tests against US1's 19: US2's UI tests added
  about 50 s, and the runner was about 15% slower), so `CI gate` failed. With the limit at 45
  minutes (#204, T036), CI run 40116301945 on `3b8ba4d` passed: `build-and-test` 24 minutes,
  `engine-strength` 7.
- US3 (T016–T020), 2026-10-24: written on a local work branch and brought onto the slice branch
  in one commit. The three themes' colors are namespaced asset folders (`Classic/`, `Modern/`,
  `Playful/`); `US4ContrastTests` passes its 8 pairs for every theme in light and dark, and
  `US3ThemeTests` pins Classic to E7's values and Modern and Playful to research R4's table.
  `testUS5_auditSettings` failed with the theme rows as an inline picker: "Contrast failed" on
  the Classic and Playful rows whichever theme was chosen. A probe found each picker row's label
  merged into one text element covering the preview and the name (142 × 72 points), so the
  audit measured the board's squares as the name's colors; containing the row's children
  exposed the preview and its crowns as elements and failed "Element has no description"
  instead. As one button per theme (selected trait, checkmark hidden from VoiceOver) the name is
  its own text element (54 × 20 points) and every audit type passes (research R11, "Found in
  US3"). `scripts/test.sh` passes on the iPhone 17 simulator: **294 tests** (155 app unit tests
  in 35 suites, 86 engine tests, 53 UI tests), formatting strict and the string catalog in sync.
  CI run 40121012315 on `20096e7` passed: `build-and-test` 27 minutes, `engine-strength` 5.
- US4 (T022–T027), 2026-10-24: tests first. Before T025 `test-make-sounds.sh` failed (no script,
  no files); before T026–T027 the unit tests failed to compile (no `SoundEffect`,
  `RecordingSoundPlayer`). **The sounds** (`scripts/make-sounds.py`, 0.39 s; a second run writes
  byte-identical files):

  | File | Length | Size | Peak |
  |---|---|---|---|
  | `move.wav` | 0.120 s | 10,628 bytes | −3.0 dBFS |
  | `capture.wav` | 0.220 s | 19,448 bytes | −3.0 dBFS |
  | `crowning.wav` | 0.450 s | 39,734 bytes | −6.0 dBFS |
  | `gameEnd.wav` | 1.200 s | 105,884 bytes | −6.0 dBFS |

  Research R6's lengths and sizes, reproduced. The check names a file with one sample changed by
  two steps, a missing file and a longer file. Found on the way: the drafted silent-actions test
  tapped c3 after a refused drop, which deselects it (the drop leaves it selected), so it now taps
  only the target; E3's `NoWebContentTests` allowed no `.wav` in the bundle (the prototype had a
  `move.wav`), and now requires exactly the four `SoundEffect` files; the Sound section moved the
  Game section's header and footer to the bottom edge, where the Settings audit reported them as
  "partially unsupported" Dynamic Type, the edge-cut report known from setup. On screen at the
  largest size both scale (the footer wraps over six lines), so the audit's allow-list gained a
  Settings row (plan, "Audit allow-list"). Every `SoundBank` test passed in the simulator,
  including preparing the four bundled files. `scripts/test.sh` with warnings as errors passes:
  **309 tests** (168 app unit tests in 37 suites, 86 engine tests, 55 UI tests), the script tests,
  formatting strict and the string catalog in sync.

## 1. All blocking tests (SC-001 to SC-003, SC-006, SC-007, SC-009)

- 2026-10-24 (T031, T033), after Polish: `scripts/format.sh` changed nothing;
  `scripts/check-format.sh --strict`, `scripts/tests/run.sh` (7 script tests, the sound recipe
  check among them) and `scripts/check-string-catalog.sh` pass; `scripts/test.sh` with warnings
  as errors passes on the iPhone 17 simulator: **313 tests** (168 app unit tests in 37 suites,
  86 engine tests in 15 suites, 59 UI tests), zero warnings, zero SwiftLint errors.
- SC-009: the quickstart's search finds all 22 of the slice's FRD IDs in the tests (FR-SET-01 to
  04, FR-SND-01 to 05, FR-HELP-01 and 02, FR-GAME-07, FR-AID-01 to 04, FR-NAV-04, FR-A11Y-04 and
  05, FR-PRIV-01 and 02, FR-PLAT-03).

## 2. Move hints (US1, SC-001)

- Covered by the blocking tests: `US1SettingsUITests` (Settings from Home with Classic, sound and
  hints as stored; hints off and on; kept after a relaunch; set by a launch argument),
  `US1SettingsTests` (no rings or dots with hints off, the capture notice still shown, hints back
  in the same position, a change mid-game) and `US7NavigationUITests` (Settings from the game
  menu returns to the game).

## 3. Rules (US2, SC-006)

- Covered by the blocking tests: `US2RulesUITests` (Rules from Home and from the game menu, its
  first and last pictures), `US2RulesTests` (the seven sections, their pictures and every text
  word for word against the contract, 364 words of text) and E4's cover tests (the computer's
  next step waits while Rules covers the game).
- **Moved to E8 release checklist RC-17**: VoiceOver through Rules, each heading read as a heading and the rotor
  moving between sections (FR-025's header trait; XCUITest cannot read traits).

## 4. Themes, visual review (US3, FR-012, SC-002)

- 2026-10-24 (T021): the user reviewed simulator screenshots of a new two-player game with c3
  selected in Classic, Modern and Playful, light and dark, and Settings' previews, beside the
  prototype's `Classic.html`, `Modern.html` and `Playful.html` (rendered from `e3c0c2b^`), with
  research R4's colors and where they differ from the prototype. **Approved: Modern and Playful as
  they are**; no color changes, so R4's table, the asset catalog and `US3ThemeTests` stand.

## 5. Sounds, by ear and on a device (US4, FR-019, SC-003 to SC-005)

- **Measured on an iPhone** (E8 T021, 2026-12-01, build 5's code on HKH16, iOS 27.2.1): the
  slowest sound started 128.2 ms after its step plus 15.4 ms output latency (median 116 ms),
  over the 0.1 s budget; by ear it sounds instant, and the owner accepted it for 1.0 (#223,
  `specs/008-release-1-0/checklists/validation.md` §5).

- 2026-10-24 (T028): the user listened to the four files on the Mac with `afplay` (move, capture,
  crowning, game end, in that order). **Approved as they are**; the recipes and files stand.
- **Moved to E8 release checklist RC-12 to RC-16** (quickstart §5; the delay also by `scripts/device.sh session`, RC-23): a sound's delay after a step (SC-004,
  within 0.1 s), silent mode (SC-005, FR-016), the volume buttons (FR-016), other apps' music
  going on (FR-016), and a second sound starting over the first (FR-019).
- **Moved to E8 release checklist RC-18**: VoiceOver in Settings reads each theme row as its name, the chosen one
  as selected, and nothing for the small boards or the checkmark (quickstart §4).

## 6. Largest text and Dark Mode (FR-026, SC-007)

- 2026-10-24 (T029–T030), audits on the iPhone 17 simulator, the blocking plan's device, each
  with all audit types: Settings with its three sections; Settings at the largest accessibility
  size; Rules at its top and at its end; a two-player game with c3 selected in Modern and in
  Playful. All six pass (twice in a row after the change below); the only allowed report is
  US4's, the Game section's texts that the form cuts at the bottom edge (Dynamic Type).
- **A scrolled audit at the largest size is not deterministic, so it was dropped.** At first the
  largest-size test also audited Settings scrolled to Move hints. That audit reported "Contrast
  failed", sometimes on no element and sometimes naming the Sound header, whenever the swipe left
  a large text under the navigation bar: the check measures the text there. A probe found the
  header at y −13.5 to 70 under a bar ending at 74; CI run 40128348379's recording shows the
  header cut by the bar, nothing faint on screen. An opaque bar and a hard scroll edge were tried
  and did not stop it (the audit measures hidden text too), and the report passed or failed with
  the swipe: twice locally, then on CI and on the iPhone SE. The audit at the top of Settings,
  with nothing under the bar, passed in every run, so the test audits only the top (what T029
  asks) and the default-size audit covers the lower sections; Settings keeps the system's bar and
  the allow-list gained no entry for it.
- iPhone SE (3rd generation), `accessibility-extra-extra-extra-large`, Dark Mode (the simulator
  reset to `large` and light afterwards): Settings at the largest size, Rules at its top and end,
  and the Modern and Playful games pass. `testUS5_auditSettings` cannot run at this system size
  (it expects all three sections on one screen); the largest-size test covers Settings there.

## 7. Launch time (SC-008)

- 2026-10-24 (T033): `TEST_PLAN=Performance scripts/test.sh`: cold launch **2.085 s**, average of
  5 runs on the iPhone 17 simulator (Intel Mac, Debug), against the 3.635 s local baseline
  (−42.6%); the native app measured 2.1 s before E6, so preparing the sounds at launch, off the
  main actor, costs nothing visible.

## Final verification (T035)

- 2026-10-24: CI run 40130998987 on `d85df26` (the last code commit of the slice): `CI gate`
  green with both jobs, `build-and-test` 32 minutes and `engine-strength` 5; `main`
  fast-forwarded to `d85df26`. Earlier runs on the branch: 40069158202 (US1), 40116301945 (US2,
  after #204), 40121012315 (US3), 40124926324 (US4, rerun after the runner found no simulator)
  and 40128348379 (the scrolled audit that failed, see §6).

