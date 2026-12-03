# Validation: Release 1.0

Results of [quickstart.md](../quickstart.md), story by story, with every measurement (data model,
"Device measurement"). The release checklist that gates submission is
[release.md](release.md) (from T042).

- **Mac**: MacBook Pro 15-inch 2019 (Intel Core i9-9980HK), macOS 15.8.1, Xcode 26.3 (17C529),
  iOS 26.2 SDK.
- **Phone**: HKH16, iPhone 16 (iPhone17,3), iOS 27.0.1 (24A446), by cable, Developer Mode on.

## Baseline (T001, 2026-10-25)

Before any app code of the slice, on `008-release-1-0`:

- `scripts/test.sh` (blocking plan on the iPhone 17 simulator, iOS 26.3), at `5e45a6a`, whose
  changes since `5bf6a87` are scripts, the `checkers-device` scheme and `Device.xctestplan` only
  (no app, test or blocking-plan change): **313 tests pass** (168 app unit tests, 59 UI tests,
  86 engine tests; 0 failed, 0 skipped), the same 313 as E6's close-out; no compiler warning; 18.7
  minutes.
- `scripts/tests/run.sh`: 7 script tests pass at `5bf6a87`; 12 at `5e45a6a` (the five added by
  T002, T003, T006, T007 and T008).

## Research measurements (2026-10-25)

| What | Result | Research |
|---|---|---|
| Build, sign, install, launch on iOS 27.0.1 | works (Debug and Release, development signing; profile valid until 2027-10-15) | R1 |
| LLDB attach (`device select`, `device process attach`) | works once Xcode has copied the iOS 27.0.1 symbols (6.6 GB, several minutes the first time) | R1 |
| UI tests on the phone | work through `xcodebuild test` with a scheme; `test-without-building` cannot launch the app ("The process identifier of the launched application could not be determined") | R1, R3 |
| Instruments | `xctrace record` works (App Launch template); `xctrace export` crashes on every table of an iOS 27 trace (a simulator trace exports, 3 MB) | R1 |
| Release test build | the `checkers` scheme fails on the engine's `@testable` tests; a scheme without `CheckersEngineTests` builds | R3 |
| Cold launch, Release, five launches | 0.240, 0.237, 0.230, 0.230, 0.231 s; median 0.231 s (budget 0.4 s) | R4 |
| `XCTHitchMetric`, thirty fast Rules swipes, three iterations, Release | hitch time ratio 0, 0, 0 ms/s; hitches 0, 0, 0; total 0, 0, 0 s | R5 |
| The app's log on the Mac | `devicectl device process launch --console` with `OS_ACTIVITY_DT_MODE=YES` prints the app's `Logger` lines with microsecond times; a UI test using `activate()` drove the same process (ID unchanged) | R6 |
| UI test result bundles | do not contain the app's log | R6 |
| iPad compatibility | the iPhone-only app runs on the "iPad (A16) E8" simulator (iPadOS 26.3) in an iPhone-shaped window with window controls and a resize handle; Home shows normally | R17 |
| Found on the way | Developer Mode was off on the phone mid-session (`devicectl` error 10005; Instruments: "The device is missing the required developer tools"); after reconnecting, the phone showed as unavailable for about 15 s | R1 |

## §1 Automated checks

- **Script tests** (2026-10-25, `5e45a6a`): `scripts/tests/run.sh` passes all 12, among them
  `test-no-secrets`, `test-device`, `test-no-network`, `test-traceability` and
  `test-release-check`.
- **Traceability** (T009, 2026-10-25): `python3 scripts/traceability.py --check` passes;
  [traceability.md](../traceability.md) lists 84 FRD IDs covered by tests, FR-PLAT-02 removed and
  none missing.
- **Release test build** (T005, 2026-10-25, `5e45a6a`): `xcodebuild build-for-testing -scheme
  checkers-device -configuration Release -destination generic/platform=iOS` succeeds ("TEST BUILD
  SUCCEEDED"); it compiles only `checkers`, `CheckersEngine` and `checkersUITests` (the log never
  names `CheckersEngineTests`), and its `.xctestrun` holds the `Device` plan with
  `checkersUITests` alone. `scripts/test.sh` is unchanged since `970b5a9`.
- **Blocking plan with US3** (2026-10-26, US3's code on `4fc7275`, iPhone 17 simulator, iOS
  26.3): 320 of 321 tests pass (176 app unit tests, 8 more than the baseline; 59 UI tests; 85 of
  86 engine tests), no compiler warning, 19.8 minutes. The one failure is the engine's
  `US3 SC-004: the 6-turn count takes under 10 seconds of CPU time` at 10.2 s, with the engine
  unchanged since `16ecf98`: alone the count takes 4.8 s (`swift test --filter
  ReferenceCountTests/sixTurnSpeed`), beside the other engine suites 9.6 s (`swift test`, 89
  tests pass), as the busy cores of this Mac (8 cores, 16 hardware threads) slow the counting
  thread and inflate its own CPU time; CI's last code run (40238654507) measured 14.3 s of wall
  clock and stayed under 10 s of CPU time. Tracked as #206 (T058). The script tests (12), the
  strict format check and `scripts/check-string-catalog.sh` ("String catalog is up to date.")
  pass; `traceability.md` is unchanged (the new tests name spec IDs, no FRD ID).
- **#206 investigation** (T058, 2026-10-26; engine unchanged, a temporary `print` of the CPU
  time in `sixTurnSpeed`, removed afterwards). CPU time of the 6-turn count, first session:

  | Where | Beside it | Mac's `CPU_Speed_Limit` | CPU time (s) |
  |---|---|---|---|
  | `swift test` (Mac, Debug) | nothing | 100 | 3.97 (4.8 earlier) |
  | `swift test` (Mac, Debug) | the whole engine suite | not read | 6.97, 7.50, 7.82 |
  | Simulator, `xcodebuild test` | the engine's tests | not read | 11.6, 14.2 (both fail) |
  | Simulator, `xcodebuild test` | nothing | 62 after the run | 11.1, 11.1 (fail) |
  | Simulator, `xcodebuild test` | nothing | 100 before, 54 after | 9.5 |
  | Simulator, `test-without-building` | nothing | 100 before and after | 9.26, 9.21 |

  Second session: code coverage, the first session's last hypothesis. The built engine test
  binary is instrumented (`otool -l` shows `__llvm_prf_cnts` and the other profile sections),
  so a run with `-enableCodeCoverage NO` alone would still run instrumented code; a second build
  with `build-for-testing -enableCodeCoverage NO` (no profile sections) was timed beside it.
  Every run is `test-without-building` in the simulator, alone unless stated:

  | Simulator | Build | Mac's `CPU_Speed_Limit` | CPU time (s) |
  |---|---|---|---|
  | booted by the run | instrumented | 100 before and after | 7.77 |
  | booted by the run | coverage off | 100 before and after | 9.60, 8.55 |
  | booted by the run, Mac heating | instrumented, coverage off, instrumented | 100 → 82, 82 → 56, 56 → 64 | 8.94, 9.89, 10.83 (fail) |
  | booted and settled first | coverage off, instrumented | 100 before and after | 4.47, 4.47 |
  | booted and settled first, beside the engine's tests in parallel | coverage off, instrumented, instrumented | 100 before and after | 6.76, 7.87, 7.43 |
  | booted and settled first, the engine's tests one at a time (`-parallel-testing-enabled NO`) | instrumented | 100 before and after | 3.79 |

  So **coverage changes nothing** (4.47 s with and without), and the "2.3 times" was **the
  simulator's boot**: `test-without-building` and `xcodebuild test` boot the simulator when it
  is shut down and shut it down afterwards, and a boot drives the load average to about 50 and
  the Mac down to `CPU_Speed_Limit` 68 for about four minutes (`simctl boot`, then the load
  read every 10 s). Booted and settled first, the simulator build of the count takes 4.5 s like
  the Mac build. Beside the other engine suites it takes 6.8–7.9 s, as in `swift test`, and one
  at a time 3.8 s (the engine bundle then takes 55 s of wall clock instead of 28 s).
  In the blocking plan the boot is not the problem: the action log of US3's failed run
  (`xcresulttool get log --type action`) shows the engine bundle starting last, at 1,131 s of
  the 1,193-second run, once the UI tests had finished (1,118 s), so it ran with the other
  engine suites beside it on a Mac heated by 18 minutes of UI tests, and the run ended 62 s
  later (the bundle takes 28 s on a cool Mac). Of the three factors, heat cannot be removed by a test, while running the
  engine's tests one at a time removes the neighbours, the larger of the two others, and
  matches what SC-004 times: the engine's own speed.
- **#206 fix** (T058, 2026-10-26): `checkers.xctestplan` sets `"parallelizable" : false` on
  `CheckersEngineTests` only (the built `.xctestrun` then holds `InProcessParallelizationEnabled`
  0 for that bundle), so Swift Testing runs the engine's tests one at a time; the test and the
  engine are unchanged, only `sixTurnSpeed`'s comment says why. Alternating runs of the engine
  bundle in a settled simulator, as the Mac heated:

  | Run | Engine tests | Mac's `CPU_Speed_Limit` | Count's CPU time | Bundle (wall) |
  |---|---|---|---|---|
  | forced parallel (`-parallel-testing-enabled YES`, which also runs them on a new simulator clone) | in parallel | 100 → 100 | passed | 66 s |
  | the plan | one at a time | 100 → 100 | 4.15 s | 85 s |
  | forced parallel | in parallel | 100 → 76 | run failed (output not kept) | 106 s |
  | the plan | one at a time | 76 → 100 | 4.38 s | 89 s |
  | forced parallel | in parallel | 100 → 72 | run failed (output not kept) | 105 s |
  | the plan | one at a time | 72 → 100 | 4.32 s | 92 s |
  | forced parallel, output kept | in parallel | 100 → 68 | `sixTurnSpeed` failed (11.0 s) | — |

  (The wall times include starting the simulator's test runner.) `swift test --no-parallel` in
  `checkers/CheckersEngine` gives the same: 4.04 s (89 tests in 54.8 s) against 7.72 s in a
  plain `swift test` (27.3 s). **Blocking plan with the fix** (`scripts/test.sh` with CI's
  warnings-as-errors settings, iPhone 17 simulator, iOS 26.3, with the temporary `print`):
  **321 of 321 tests pass** (176 app unit tests, 59 UI tests, 86 engine tests in 50.3 s), the
  count took 3.86 s of CPU time, 19.8 minutes (Mac at 88 at the start, 100 at the end); after
  removing the `print`, the strict format check and the 12 script tests pass.

## §2 Promises on the phone (US1)

- **Archive check** (T010, 2026-10-25, `5e45a6a`): `scripts/release.sh archive 0` archives
  version 1.0 (0) in Release with Xcode 26.3 and the iOS 26.2 SDK, signed for team 5RH237UKVE
  (build 0 is never uploaded), then `check` passes: "no tracking, no tracking domains, no
  collected data, user defaults with CA92.1 only, no permission asked" (one manifest,
  `PrivacyInfo.xcprivacy`). The archive is `.build/Release/Checkers-1.0-0.xcarchive` for T013 and
  T014.
- **Board fit** (T011, FR-PLAT-01, 2026-10-25, `5e45a6a`): `testUS1_boardFitsAndShowsOnlyTheIndicator`
  passes alone on both ends of the supported sizes (iOS 26.3.1 simulators, Debug), and a
  screenshot of its two-player game on each shows the whole board in portrait under "Light to
  move", with the menu button and nothing else (the plan keeps attachments only on failure, so
  the built test ran from a copy of its `.xctestrun` with `SystemAttachmentLifetime` set to
  `keepAlways` and `PreferredScreenCaptureFormat` to `screenshots`; frames from its UI snapshot):

  | Device | Window (pt) | Board (pt) | Square (pt) |
  |---|---|---|---|
  | iPhone SE (3rd generation) | 375 × 667 | 367 × 367 at (4, 214.5) | 44.9 |
  | iPhone 17 Pro Max | 440 × 956 | 432 × 432 at (4, 330.3) | 53.0 |

  The SE's squares clear the 44-point minimum by 0.9 point: any wider frame or margin on the
  board would fail there first.
- **English and localizable** (T011, FR-PLAT-03, 2026-10-25): `LocalizationTests` passed in the
  baseline run (both tests), and `scripts/check-string-catalog.sh
  checkers/checkers/Localizable.xcstrings .build/DerivedData` reports "String catalog is up to
  date."

- **Promises on the phone** (T012, 2026-10-29, build 1 from TestFlight, `363f98e`, Release,
  on HKH16, iPhone 16, iOS 27.2): a first session did not count, because App Privacy Report was
  off. With the report on, the owner deleted Checkers, reinstalled build 1 from TestFlight (a
  fresh Release install of the commit players get; T012's text names a `device.sh launch`
  install of the same build configuration), played against the computer and a two-player game,
  opened every screen and turned the phone to both landscape sides and upside down on each.
  Results: no permission prompt; every screen stayed in portrait; App Privacy Report recording
  (it listed TestFlight's own network activity from the install) with no entry for Checkers in
  any section, so no network activity and no data or sensor access (SC-002, FR-001 to FR-003,
  FR-005; FR-PRIV-01, FR-PRIV-02, FR-PLAT-01).

- **Organizer report and iPad check, started** (T013, T014, 2026-10-29): build 1's archive is
  open in Xcode's Organizer (listed as 1.0 (1), "Uploaded to Apple"); Generate Privacy Report
  is the owner's next step. The archive's app is an iPhone device build (arm64, `iphoneos`),
  which no simulator runs (this Mac's are x86_64), so R17's "the archive's app" is replaced by a
  Release simulator build of the same code: `xcodebuild build -configuration Release` for
  "iPad (A16) E8" (iOS 26.3), version 1.0 (1), x86_64, no app file changed since `363f98e`;
  installed fresh on the booted simulator for the owner's smoke check.
- **Organizer report** (T013, RC-20, 2026-11-02, build 1, `363f98e`, FR-004): Generate Privacy
  Report, from the archive's row in the Organizer (listed as 1.0 (1)), saved two PDFs, at 00:22
  and 00:26. Both are blank: 808 bytes, one page of size 0 × 0 whose content is only `q Q`, with
  no text. So the report lists no collected data, no tracking and no tracking domains, which is
  what FR-004 asks, but it does not show the `UserDefaults` entry the quickstart expected. Not
  confirmed: that a blank PDF is Xcode's normal output for an app with nothing to declare.
  Apple's documentation does not say, and the one forum thread found
  (developer.apple.com/forums/thread/749511) has no answer, so a consistent export fault on this
  Mac would look the same. The evidence is therefore the archive itself: the app holds one
  manifest and no frameworks or plug-ins; the manifest declares no tracking, no tracking domains,
  no collected data and `UserDefaults` with CA92.1; and `scripts/release.sh check` passes on it.
  The owner accepted this as passed. A report from a copy of the archive that declares one data
  type would show whether the export works; it was not run, because either result leaves the
  manifest check as this build's evidence.
- **A duplicate in the Organizer** (2026-11-02): `open` on
  `.build/Release/Checkers-1.0-1.xcarchive` while the Organizer already listed it added a second
  copy, `Checkers-1.0-1 2.xcarchive`, to Xcode's Archives folder at 00:15:22. `diff -r` found no
  difference between the two, one PDF above came from each, and the copy was deleted with the
  owner's agreement; the original stays.
- **iPad check** (T014, RC-21, 2026-11-02, the Release simulator build above, "iPad (A16) E8",
  iOS 26.3, FR-005): the owner ran the smoke check and reported that it went "fantastic", with
  nothing else to report. Simulator screenshots show the app in a portrait-shaped window with
  the iPad in each landscape direction, so turning the iPad does not turn the app.
- **Finding: `Start` below the visible part of Game setup** (2026-11-02, #215, T059): with
  Computer chosen, in that window, the form's visible part ended at Side's Random row. A UI
  snapshot listed the rows through Dark as tappable, but not Random or `Start`, and nothing on
  screen showed that more followed. The owner did not find `Start` until told to drag the form
  up, and needed an attached mouse to drag in the Simulator, because a two-finger trackpad
  scroll was not easy (so part of the difficulty was the Simulator's input); it then appeared and the game started, so RC-21 stands. No UI test can notice this, because
  `scrolledTo` swipes until `Start` exists. Not yet known: whether `Start` shows without scrolling
  at the default text size on the iPhones. A game against the computer was reached on the
  iPhone 16 (T012).
- **`Start` on the iPhones** (T059, #215, 2026-11-02, iOS 26.3 simulators, the default text size
  set by launch argument, a temporary UI test that was not committed; the app's code is unchanged
  since build 1). Frames in points, read from the UI and confirmed on the SE's and the 16e's
  screenshots:

  | Device | Window | `Start` with Computer | `Start` with Two players |
  |---|---|---|---|
  | iPhone SE (3rd generation) | 375 × 667 | Off screen; Random is cut by the edge (646.5 to 698.5) | Shown, 305.5 to 357.5 |
  | iPhone 16e | 390 × 844 | Shown, 760 to 812 | Shown, 332.3 to 384.3 |
  | iPhone 17 | 402 × 874 | Shown, 775 to 827 | Shown, 347.3 to 399.3 |

  The owner reports that on their iPhone 16 (393 × 852, build 1 from TestFlight, iOS 27.2),
  `Start` with Computer chosen does not show without scrolling. That differs from the 16e, which
  is nearly the same size, and the cause is not known: the phone's text size or Display Zoom, or
  iOS 27.2's layout, which this Mac cannot simulate (Xcode 26.3 has no iOS 27 runtime). The six
  store screenshots do not show Game setup, so a change there would not affect them. The owner
  decided to keep `Start` always visible (#216).
- **`Start` pinned below the form** (T060, #216, FR-SETUP-07, 2026-11-02): `FRD.md` 1.3.1 first,
  then `testUS6_startStaysOnScreen`, observed failing on the iPhone 17 at the largest text size
  and on the iPhone SE at the default size, with no app code changed. With `Start` in
  `safeAreaInset(edge: .bottom)`, styled like Home's main button, it passes on both. The tests
  around the screen (`US2AbandonUITests`, `US5AccessibilityAuditUITests`, `US6SetupUITests`,
  `US7NavigationUITests`; 29 tests) pass on the iPhone 17, with `setup.start` removed from the
  audit's allow-list.
- **The audit on the iPhone SE** (2026-11-02): one of those 29 fails there,
  `testUS5_auditSetupComputer`, with "Contrast failed". A probe audited the screen twice: at rest
  it flags "Light", the row the pinned area cuts (542.5 to 594.5, the area's button from 588.5);
  scrolled to the end it flags "Computer" and "Two players", the rows then under the navigation
  bar, and not "Light". So the report follows whichever row sits under an edge while the colors
  stay the same: the limit in E6 `validation.md` §6, not a contrast problem. The native
  `safeAreaBar` was tried once and reported more (the headers too), so `safeAreaInset` stays. The
  blocking plan runs on the iPhone 17, where it passes. The SE is not part of it, so the failure
  stays local. The compact choices below remove the cut row at the default text size.
- **Compact choices** (T061, #217, FR-SETUP-08, 2026-11-02): the owner's iPad check on build 2
  showed Side's choices hidden until scrolling, so the owner chose one-line controls. `FRD.md`
  1.3.2 first. `testUS6_choicesFitWithoutScrolling` failed on the iPhone 17 (Easy and Hard on
  different lines) and the iPhone SE ("Dark" not fully on screen), with no app code changed.
  `testUS6_largestTextKeepsChoicesInRows` passed at first, because the choices were rows, and was
  seen failing with segmented controls at every size, before the fallback was added. With the
  fallback, all 33 tests around the screen (`US1ComputerGameUITests`, `US2AbandonUITests`,
  `US5AccessibilityAuditUITests`, `US6SetupUITests`, `US7NavigationUITests`) pass on both phones,
  including the SE's `testUS5_auditSetupComputer`. Screenshots on the SE show every choice and
  `Start` with room to spare at the default size, in light and dark; at the largest size the rows
  keep their full text and scroll under the pinned `Start`. The owner confirmed it on 2026-11-04 on
  the iPhone 16 (iOS 27.2) with build 3 from TestFlight: `Start` and every choice show without
  scrolling. This Mac cannot simulate iOS 27, so that look is the proof for that phone.
- **Move hints in Settings** (2026-11-05, found by the owner on "iPad (A16) E8" with build 3's code):
  the "Game" heading sits at the bottom edge and Move hints starts below it. A temporary UI test at
  the default text size, removed afterwards, measured it. iPhone SE (375 × 667): the switch at y
  664.5–716.5 at rest, outside the window; after one swipe the switch at 569–621 and its explanation
  at 621–667, all inside. iPhone 17 (402 × 874): everything inside without scrolling, the
  explanation ending at 803.7. The iPad's window has the SE's proportions and shows the same layout.
  The iPhone 16e simulators could not run the test, and the swipe was not measured on the iPad. The
  owner confirmed on the iPhone 16 (iOS 27.2) with build 3 that Move hints and its explanation show
  without scrolling, and it was first recorded as a known limit; the owner then chose to fix it
  before the beta, with the themes side by side.
- **Themes side by side** (T062, #218, FR-SET-05, 2026-11-05): `FRD.md` 1.3.3 first.
  `testUS3_settingsFitWithoutScrolling` failed on the iPhone 17 (the themes 220 points apart) and on
  the SE (the switch outside the window, the explanation missing, the themes apart), with no app code
  changed. `testUS3_largestTextKeepsThemesInRows` passed at first, because the themes were rows, and
  was seen failing with the themes side by side at every size, before the fallback was added.
  The audit then failed the first version on both phones, while the old layout passed the same two
  audits on both. A temporary switch tried the variants in one build. Contrast on Classic and Playful
  and not on black-and-white Modern: the name's text element had the whole column's frame (98.5 ×
  108.5), so the board's colors were measured as text. A label on the button and the visible text
  hidden from VoiceOver narrows it to the name (54.5 × 20.5) and ends the report; `.borderless` and
  `.accessibilityElement(children: .contain)` did not. Text size reports at the largest size: an `if`
  swapped two sets of views when the size changed; one `AnyLayout` over the same buttons ends them.
  With both, all 18 tests around the screen (`US3ThemeUITests`, `US1SettingsUITests`,
  `US4SoundUITests`, `US7NavigationUITests`, `testUS5_auditSettings`,
  `testUS5_auditSettingsLargestText`) pass on the iPhone 17 and the SE, and the two audits and the fit
  test pass on the SE in dark appearance. Measured at the default size, the explanation ends at 571
  of 667 on the SE (96 points to spare) and at 612 of 874 on the iPhone 17. Screenshots on the SE show
  light, dark and XL side by side with no name cut, and XXL one below the other. The owner confirmed
  on 2026-11-05: Settings on the iPhone 16 with build 4 from TestFlight, and on "iPad (A16) E8" with a
  Release simulator build of the same commit, where RC-21 also passed (the iPhone-shaped window,
  portrait when rotated, a game played through). The phone's layout was seen, not measured: this Mac
  cannot simulate iOS 27.

## §3 Diagnostics on the phone (US3)

- **Tests** (T023–T027, 2026-10-26): the fixtures (`Support/DiagnosticFixtures.swift`, key
  names written out, not taken from the app) and `US3DiagnosticsTests` (8 tests, 12 cases: one
  per kind, the contract's order and names, two crashes and a hang in kind order, no arrays,
  eight damaged payloads, a damaged payload before a good one, the detail's sorted keys, "none")
  failed to compile before `DiagnosticReport` existed, and `LoggingTests` lists the
  `diagnostics` category; with T025–T027 both suites pass alone and in the blocking plan.
- **Mutations** (2026-10-26): a wrong key for launch diagnostics failed only the launch case;
  skipping items that are not objects failed only the "crashDiagnostics holding strings" case
  of the two FR-010 tests; writing the detail without sorted keys failed every case that checks
  a detail, the reordered metadata among them. The parser was restored after each.
- **Start**: `CheckersApp` keeps one `DiagnosticsSubscriber` with an `OSLogDiagnosticsLog` and
  starts it from a `.task` on the root view; `PrivacyManifestTests` pass unchanged and the
  privacy manifest is untouched.
- **On the phone** (T028, 2026-10-26, owner): a Debug build from Xcode 26.3 at `a4a05f3` on
  HKH16 (iOS 27.0.1); after Home appeared, Debug › Simulate MetricKit Payloads gave five lines
  in Xcode's console, one per kind in the contract's order: "Crash reported for 2026-10-26
  01:45:41 to 2026-10-26 01:45:41; details: {…}", then Hang, CPU exception, Disk-write exception
  and Launch, each with its metadata as JSON with sorted keys (for example `"hangDuration":"20
  sec"`, `"totalCPUTime":"20 sec"`, `"writesCaused":"2000 byte"`, `"launchDuration":"20000
  ms"`, and for the crash `"signal":11` with an Objective-C exception reason). No "could not be
  read" line. Apple's key names match contracts/diagnostics.md; the time stamps have no zone
  (the contract's example now shows that form; the parser keeps them as written). The details
  were readable because Xcode's debugger was attached; without it they are redacted as private.
  The sample payloads report `"lowPowerModeEnabled":true`, most likely sample data (`pid` 123,
  "testEventName"), but Low Power Mode is checked off before US2's measurements (T021). SC-006
  met.

## §4 Icon, name, launch screen, screenshots, listing, pages (US4)

- **Icon** (T029, T033, 2026-10-26): `scripts/make-icon.py` draws the three 1024 × 1024 files in
  1.4 s on the development Mac: `AppIcon.png` (8-bit RGB, 19,105 bytes), `AppIcon-Dark.png`
  (8-bit RGBA, the piece and its crown only, 19,428 bytes) and `AppIcon-Tinted.png` (8-bit
  grayscale, Rec. 709 weights, 12,296 bytes), each with an `sRGB` chunk, and names them in
  `Contents.json` (Xcode's layout kept: the file round-trips byte for byte). The artwork: a disc
  of radius 320 with a 40-pixel `#A88F5F` edge (6.25% of the diameter; the app's is 6.6%) and a
  `#FFFAF0` face, a drawn crown (`#6B4426`, a polygon 376 pixels wide at its points with three
  balls of radius 28: 59% of the piece's width at its points, where the app's crown is 55%; the app's `crown.fill` is an SF Symbol, which Apple does not allow
  in app icons), on a two-by-two corner with dark squares at the bottom left and top right.
  `test-make-icon.sh` failed on the missing script and files before, and passes. **Mutation**:
  one channel of `AppIcon-Dark.png` raised by two steps made `--check` fail, naming the file;
  restored from a backup (the files were untracked). `--check` also reads a `sips` re-encode of
  `AppIcon.png` (row filters 1–4) as the same pixels.
- **Name, encryption, launch screen** (T030, T032, T035, 2026-10-26): the app target's Debug and
  Release settings have `INFOPLIST_KEY_CFBundleDisplayName = Checkers` and
  `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO`, and `App/InfoPlist.xcstrings` holds the
  name (en, translated). `PlatformSettingsTests`: the FR-016 (also through
  `localizedInfoDictionary`) and FR-022 tests failed with both keys nil, and pass; the FR-017
  test passed at once and was proven by a mutation (a temporary `INFOPLIST_FILE` adding
  `UILaunchScreen` › `UIColorName` AccentColor to the Debug build failed only that test;
  removed). `release.sh check` now names a display name other than "Checkers", a missing
  encryption key and a version other than 1.0; the three fixture variants of
  `test-release-check.sh` passed the old check. The owner's phone check of the name and the
  launch screen in light and dark is part of T034.
- **Icon, name and launch approved** (T034, 2026-10-29, build 1 from TestFlight, `363f98e`, on
  HKH16, iPhone 16, now on iOS 27.2; App Store Connect showed the owner's tester state
  `INSTALLED`): the owner looked at the three 1024 × 1024 files in Preview (store size) and at
  the icon on the Home Screen in Light, Dark and Tinted (Edit › Customize), saw the name
  "Checkers" under it, and launched the app after closing it in light and in dark appearance:
  a plain screen, then Home, without a flash. Approved as it is; no change to `make-icon.py`
  (SC-007, FR-015, FR-016, FR-017).
- **Full checks** (2026-10-26, the batch before its push): the blocking plan with CI's
  warnings-as-errors settings passes 324 of 324 in 20 minutes (179 app unit tests, 59 UI tests,
  86 engine tests; the 6-turn count passed after 5.0 s); the strict format check and the 13
  script tests pass; `traceability.py --check` is unchanged (no new FRD IDs).
- **Store listing** (T031, T039, 2026-10-28): `release/store-listing.md` holds the 15 fields of
  the contract, each paragraph and list item on one line (App Store Connect keeps line breaks).
  Lengths with comments removed: name 29 characters ("Checkers – Classic Board Game", a proposal),
  subtitle 29, promotional text 149, description 1,641 in seven paragraphs (each followed by its
  FRD IDs), keywords 94 bytes, App Review notes 744 bytes, What to Test 636. Every description
  sentence was read against FRD v1.3 and the review notes' labels against the string catalog
  (New game, Two players, Computer, Start, Continue, Statistics; the game menu at the top
  right). `test-store-listing.sh` failed on the missing listing, then passes; it is the 14th
  script test. Open for the owner: the texts, the name and the copyright holder's name.
- **Listing approved** (T039, 2026-10-29): the owner read `release/store-listing.md` in full and
  approved every field as written, with the copyright "2026 Hussein Helmy"; the name was
  already accepted by App Store Connect when the record was made. The review notes' labels were
  checked against the string catalog again the same day (all 16 present, exact case).
- **Listing entered** (T040, 2026-10-29, at the owner's choice through the API with the key; each
  value parsed from `release/store-listing.md` without its comments and read back): name,
  subtitle and privacy policy URL (app info, en-US); description, keywords, promotional text and
  support URL (version 1.0, en-US); copyright "2026 Hussein Helmy" and manual release; category
  Games › Board, no secondary; App Review notes, no demo account; age rating with every
  question None or No (13 frequency, 10 yes/no; Made for Kids left unset), which Apple rates
  `FOUR_PLUS`; price free (USA $0.00 manual, the other territories 0.00 automatically);
  available in all 175 territories and in new ones; build 1's What to Test (en-US). All 16
  text and setting read-backs match the file. The empty English (Canada) localization from
  the record's creation was deleted, so only en-US remains (spec: English (U.S.) only). The
  six approved screenshots were uploaded in order to the `APP_IPHONE_61` set (the API's type
  for 1179 × 2556 and 1206 × 2622); Apple processed each (`COMPLETE`, 1206 × 2622, no errors;
  the first took about 10 minutes) and each one's MD5 matches the approved file. The owner
  set the privacy label to "Data Not Collected" and published it (the API cannot read it). The
  owner turned off availability on Apple silicon Macs and Apple Vision Pro (the API cannot read
  it either) and entered the App Review contact, which the API shows filled (first name, last
  name, phone, email; their values are not recorded here). T040 is done, and with it #185.
- **TestFlight groups** (2026-10-29, made by the owner): an internal group with automatic
  distribution, one tester invited and build 1 in beta testing (`IN_BETA_TESTING`); an external
  group with one tester, not invited yet, no build (external testing waits for Beta App Review,
  T047).
- **Beta App Review, found done** (read from the API on 2026-11-02; not recorded at the time):
  build 1 was submitted on 2026-10-29 at 11:33 Pacific, its review state is `APPROVED` and its
  `externalBuildState` is `IN_BETA_TESTING`. The external group has build 1, one tester invited by
  email who has not installed it, and its public link on. The beta description in App Store
  Connect is a placeholder of 14 characters; the feedback email and the Beta App Review contact
  are filled (their values are not recorded here, because this repository is public). Usage so
  far: 2 installs, 8 sessions, 0 crashes, 0 feedback reports. T047's two to five testers and its
  week of testing are still ahead.
- **Beta description and public link** (2026-11-02, the owner's choices, through the API): the
  placeholder is replaced by this text (535 characters), read back identical; the external
  group's public link is off; build 1 stays `APPROVED` and `IN_BETA_TESTING` afterwards.

  > Checkers is American checkers for iPhone. Play against the computer at Easy, Medium or Hard,
  > or with a friend on the same phone.
  >
  > It works fully offline, with no account and no analytics. Your game is saved as you play, so
  > you can leave and continue later. Statistics keeps your record against the computer, Settings
  > has three board themes, sound effects and move hints, and Rules explains the game with
  > illustrations.
  >
  > This is a test build of version 1.0, so please tell us what works and what doesn't. What to
  > Test lists what to try.
- **Public pages** (T038, 2026-10-28): `docs/index.md` and `docs/privacy.md` landed on `main` in
  `74541c2` (docs-only CI); the owner enabled Pages from `main` and `/docs` (the auto-mode safety
  check blocks that call); the first build took 36 s. `https://iglooo101.github.io/checkers/`
  and `https://iglooo101.github.io/checkers/privacy/` answer 200, the support page contains
  "GitHub" and links to `privacy/`, and the privacy page contains "collects no data"
  (quickstart §4). The privacy page also says the data is part of the iPhone's own backups.
- **Screenshots** (T036, 2026-10-28): `ScreenshotUITests` (six tests, skipped by the blocking
  plan) through `Screenshots.xctestplan` (English, US, no coverage) on the iPhone 17 simulator,
  iOS 26.3, by `scripts/screenshots.sh`. States: Home with a saved game; a Medium game against
  the computer ten turns in, Light to move, six pieces hinted; a two-player game where c3 has
  jumped to e5 and must go on to c7 ("capture required", e5 selected, c7 marked); a two-player
  game after e7–d8 crowns a Light king, Dark to move; the top of Rules; Statistics with
  7/1/1, 4/3/2 and 1/4/1. The three game positions come from seeded random games played by the
  engine in a scratch package (20,000 seeds in 0.2 s), checked as boards, and are saved with an
  empty history. Each test redraws `XCUIScreen.main.screenshot()` on an opaque
  `UIGraphicsImageRenderer` (standard range), so every file is 1206 × 2622, 8-bit RGB, no alpha,
  sRGB IEC61966-2.1 (`sips`), 104–275 KB. First run: all six written, 3.3 minutes with the
  build, the tests 75 s. Second run: "No screenshot changed.", 1.2 minutes, every file
  byte-identical (`shasum`) (FR-019). The status bar shows 9:41, full signal and a charging
  battery (`--batteryState charged`, as the contract says). The owner's approval is T037.
- **Screenshots approved** (T037, 2026-10-29): the owner reviewed the six files in Finder and
  approved them as they are, charging battery included. Approved files (SHA-256 prefixes):
  `01-home` dcd55f2a0c26, `02-computer-game` 42d117d88984, `03-capture-chain` 8018787d80d9,
  `04-king` d3a37fbd1ef2, `05-rules` 081ac80648f1, `06-statistics` 977ef4800742. A rerun of
  `scripts/screenshots.sh` that changes any of them needs approval again before an upload.

## §5 Performance on the phone (US2)

- **Code and rehearsal** (T015–T020, 2026-10-28; the phone was not connected, so the numbers on
  it are T021's): `device-timings.py` and `test-device-timings.sh` (six captures; 15 script
  tests); `scripts/device-session-game.json` with its unit test (180 app unit tests, 325
  blocking); the three log lines (T018); `DeviceSessionUITests`; `device.sh session`. On the
  iPhone 17 simulator, Debug build, the app started as `session` starts it
  (`SIMCTL_CHILD_OS_ACTIVITY_DT_MODE=YES xcrun simctl launch --console-pty …` with the same
  arguments) and the test attached: passed in 4.5 minutes; the capture held 71 measurement lines
  among 214,872; `device-timings.py`: easy, medium and hard 6 turns each (the block ran twice),
  100% within 0.5–1.0 s, slowest 534, 535 and 819 ms; 52 sounds, slowest start 66.0 ms, output
  latency 0.1 ms (the simulator's). The same session with the test launching the app
  (`TEST_RUNNER_SESSION_GAME`) passed in 4.6 minutes. Neither bundle had hitch metrics, nor did a
  throwaway probe on a launched app: the simulator reports none, so the attached-or-launched
  question of research R6 is settled by the first run on the phone, which `session` handles
  either way.

- **On the phone** (T021, T022, 2026-12-01, build 5's code at `3f67195` on HKH16, iPhone 16,
  iOS 27.2.1, charging): `device.sh launch` twice, medians 0.409 and 0.405 s against 0.4 s
  (miss by 5–9 ms, #220); `device.sh session`: hitch-time ratio 1.47 ms/s, 12 hitches, 0.200 s in
  all (pass); the computer's first step within 0.5–1.0 s in 100% of turns at each level, slowest
  535 ms (pass); slowest sound 128.2 ms plus 15.4 ms output latency = 143.6 ms against 100 ms
  (miss; median 116 ms, #223). `device.sh`'s hitch report failed on a stdin bug (#220's notes);
  the hitches were read from the result bundle. The owner accepted both misses for 1.0 as not
  noticeable (release checklist RC-22, RC-23); their Instruments study is 1.1's (#220, #223).

## §6 TestFlight (US5)

- **Tooling** (T041–T043, 2026-10-28): `release/ExportOptions.plist` (the contract's six values,
  `plutil -lint` OK), `release/builds.md` (empty table), `scripts/release.sh` `archive` guards
  (clean tree, `CI gate` success for HEAD through `gh`, a build number above every row), `upload`
  (the key from `../secrets`, mode 600, its ID and issuer replaced in everything printed) and
  `record` (rows in order, states forward, a rejected build stays rejected);
  `checklists/release.md` with 27 items (T042). `test-release-guards.sh` (16 script tests) runs
  every case against a temporary repository with stub `gh` and `xcodebuild`. Nothing has been
  archived or uploaded for TestFlight yet: that needs the owner's API key (T044).
- **Key in place** (T044, 2026-10-29): the owner requested API access (granted at once) and
  generated a Team Key with the App Manager role. `../secrets/AuthKey_<KEY_ID>.p8` (an EC P-256
  private key) and `../secrets/appstoreconnect.txt` (one `KEY_ID=` and one `ISSUER_ID=` line)
  both have mode 600, the file name's Key ID matches `KEY_ID=`, and no copy is left in
  Downloads; neither value was printed. A read-only call signed with it (`GET /v1/apps`)
  returned HTTP 200 with no apps, so the Key ID, the issuer and the key agree. `GET /v1/bundleIds`
  lists only two wildcard IDs and two old sample IDs: `Hussein-Helmy.checkers` is not
  registered yet, and App Store Connect's New App dialog offers only registered bundle IDs, so
  it is registered before the record (T040). The external testers (the rest of T044) are open.
- **Bundle ID and record** (2026-10-29): `Hussein-Helmy.checkers` registered with the key
  (`POST /v1/bundleIds`, 201; Apple stores it as a Universal App ID named "Checkers"). The owner
  created the app record (T040's first half): app 6828523739, "Checkers – Classic Board Game"
  (the listing's proposed name was free), SKU `checkers-ios`, confirmed with `GET /v1/apps`. Its
  primary language came out English (Canada); the spec says English (U.S.), so the owner changes
  it in App Information.
- **First upload** (T045, 2026-10-29): build 1 archived from `363f98e` (its `CI gate` green) with
  `release.sh archive 1`; the archive check passed. The first `release.sh upload` stopped in the
  export before anything was sent: "Cloud signing permission error" and "No profiles for
  'Hussein-Helmy.checkers' were found": the App Manager key may not use cloud signing, so it
  cannot create the App Store profile. As R14 planned, the Xcode account signed in on this Mac
  (the Account Holder) exported the archive once to a scratch folder (`destination` `export`,
  `-allowProvisioningUpdates`, no key), which created "iOS Team Store Provisioning Profile:
  Hussein-Helmy.checkers" (expires 2027-10-29) and signed with the Mac's Apple Distribution
  certificate (expires 2027-10-14; `get-task-allow` false, `beta-reports-active` true). The
  same `release.sh upload` then succeeded with the key alone ("Upload succeeded") and recorded
  build 1 as uploaded; no log holds the key's values. So the key uploads, and the Xcode account
  makes the profile once, again only when the profile or the certificate expires or changes.
- **Build 1 processed** (2026-10-29): uploaded 10:35 Pacific, `VALID` by 13:37 local (about
  2 minutes after it was listed); `usesNonExemptEncryption` false, so App Store Connect asks no
  export-compliance question; internal state "ready for beta testing", external "ready for beta
  submission". `release.sh record 1 processed`. T045 is done; T054's full checks ran after the
  upload instead of before it (below).
- **Full checks on build 1's commit** (T054, 2026-10-29, `363f98e`, run after the upload, which
  `tasks.md` puts after them; the commit's `CI gate` had passed): `scripts/format.sh` changed no
  file; `check-format.sh --strict`, `scripts/tests/run.sh` (16 script tests, 17 s),
  `check-string-catalog.sh` and `traceability.py --check` pass; `scripts/test.sh` passed 325 of
  325 tests (`xcresulttool`: none failed or skipped; the engine's 86 in 63 s; 21.5 minutes in
  all, `CPU_Speed_Limit` 100). No compiler warning and no SwiftLint error; the only "warning"
  lines are Xcode's `appintentsmetadataprocessor` notice "Metadata extraction skipped. No
  AppIntents.framework dependency found.", printed for every app target without App Intents
  (the release archive prints it too), not a warning in the project's code. Build 1 stands. T054
  runs again before submission.
- **Build 2** (T060, 2026-11-02, `5e23e82`, CI run 41406069069, which took 34 minutes):
  `release.sh archive 2` with its check passing, `upload` at 03:01 local with the key (no signing
  error, and neither key value in the log), `VALID` within three minutes, with no export-compliance
  question. What to Test was empty on the new build and now has the listing's text, the same as
  build 1's. The internal groups have access to all builds (`IN_BETA_TESTING`). External testing
  reads `READY_FOR_BETA_SUBMISSION`, so build 2 needs its own Beta App Review submission, which
  waits for the owner's go-ahead. The external group still has only build 1. A Release simulator
  build of the same commit (version 1.0 (2)) is installed fresh on "iPad (A16) E8" for RC-21.
- **Build 3** (T061, 2026-11-04, `718afe0`, whose only code since build 2 is `b1de6e2`'s `SetupView`
  change, with CI run 41415993172 green on it in 33 minutes; `718afe0` itself is Markdown only):
  `release.sh archive 3` with its check passing, `upload` at 23:38 local with the key (no signing
  error, and neither key value in the log), `VALID` within about two minutes, with no
  export-compliance question. What to Test was empty on the new build and now has the listing's
  text, the same as build 2's (read back equal). The internal groups have access to all builds
  (`IN_BETA_TESTING`). External testing reads `READY_FOR_BETA_SUBMISSION`, so build 3 needs its own
  Beta App Review submission, which waits for the owner's go-ahead. The external group still has
  only build 1. A Release simulator build of the same commit (version 1.0 (3)) is installed over
  build 2's on "iPad (A16) E8" for RC-21, keeping that simulator's saved data.
- **Build 4** (T062, 2026-11-05, `abfa729`, whose only code since build 3 is the Settings view and its
  tests, with CI run 41978292013 green on it in 30 minutes): `release.sh archive 4` with its check
  passing, `upload` at 01:39 local with the key (no signing error, and neither key value in the log),
  `VALID` within about three minutes, with no export-compliance question. What to Test was empty on
  the new build and now has the listing's text, the same as build 3's (read back equal). The internal
  groups have access to all builds (`IN_BETA_TESTING`). External testing reads
  `READY_FOR_BETA_SUBMISSION`, so build 4 needs its own Beta App Review submission, which waits for
  the owner's go-ahead. The external group still has only build 1. A Release simulator build of the
  same commit (version 1.0 (4)) is installed over build 3's on "iPad (A16) E8" for RC-21, keeping that
  simulator's saved data.
- **Build 4's Beta App Review** (T047, 2026-11-05, 01:53 local, on the owner's go-ahead): the beta
  description, feedback email, review contact and What to Test read as filled, and the build had no
  earlier submission. The submission returned `WAITING_FOR_REVIEW` and read `APPROVED` moments later,
  with the external state `IN_BETA_TESTING`. Why Apple approved it at once is not known; build 1 had
  been approved before it. Build 4 joined the external group beside build 1. The group has one tester,
  whose state reads `INVITED`, and its public link is off. Two to five testers are still to come, at
  least one new to checkers, then at least a week for feedback.
- **First external feedback** (T047, T048, 2026-11-05, read through the API: `GET
  /v1/apps/<id>/betaFeedbackScreenshotSubmissions` and `…/betaFeedbackCrashSubmissions`): two
  screenshot-feedback reports on build 4, both from the external group's one tester, whose state now
  reads `INSTALLED` (an iPhone 17 Pro Max on iOS 27.2), sent a minute apart: "Hard game" and "Not an
  easy game to play". Neither has a screenshot attached, and there is no crash feedback. The app keeps no
  analytics, so the level they played is not known. The owner decided to treat the reports as Easy being
  too strong for a beginner (FR-AI-02): T048's first problem, fixed under T063 (#219) in build 5. The
  tester's answer (RC-27) is the owner's. No tester's name or email is recorded here.
- **Easy's options, measured** (T063, 2026-11-05, Release on the development Mac, in a scratch copy of
  the engine with no change to it; 100 games each, 50 openings of two random turns played twice with the
  sides swapped, a win 1 and a draw 0.5; the points are the candidate's). Opponents: build 4's Easy
  (depth 2, margin 40); a one-turn player (depth 1, margin 0: its best-looking turn, without the reply);
  random turns.

  | Candidate | Against build 4's Easy | Against the one-turn player | Against random turns |
  |---|---|---|---|
  | Depth 2, margin 40 (build 4's Easy) | 55 | 75.5 | 100 |
  | Depth 2, margin 100 | 47.5 | 73 | 100 |
  | Depth 2, margin 150 | 42.5 | 70.5 | 100 |
  | Depth 2, margin 250 | 19 | 39 | 99 |
  | **Depth 1, margin 40** (chosen) | **16** | **57.5** | **100** |
  | Depth 1, margin 100 | 16 | 52 | 100 |
  | Depth 2, margin 40, one turn in five random | 15.5 | 19.5 | 99.5 |
  | Depth 2, margin 40, 35% of turns random | 5 | 8.5 | 93 |

  A wider margin at depth 2 barely weakens Easy until 250 points. The owner first chose depth 1 with
  margin 40, on the session's description that it would leave men where they can be jumped.
- **Correction and the owner's final choice** (T063, 2026-11-05): that description was wrong. The
  search follows captures past its depth until the position is quiet (`Search.swift`), so at margin
  40 even a one-turn Easy never gives a man away outright; it only misses the player's quiet set-ups.
  Measured against the one-turn player over 100 games, the turns that score a man or more below the
  level's own best: depth 1 with margin 40, none in 5,698 turns; margin 100, 62; margin 150, 82 (about
  0.8 a game, never two men); depth 2 with margin 250, 336 (two men or more on 198). Told this, the
  owner chose depth 1 with margin 150, then asked for every level to be easier: Easy, Medium and Hard
  look 1, 2 and 3 turns ahead (`FRD.md` 1.3.4). Medium keeps build 4's Easy margin (40 points) and
  Hard keeps 0, which beat margin 8 (84.5 against 78.5 points against Medium).
- **The three levels, measured** (T063, 2026-11-05, Release, the same matches): Medium (2 turns, 40)
  scores 82.5 against Easy (1 turn, 150) and Hard (3 turns, 0) 84.5 against Medium, so SC-003 still
  holds. Build 4's Medium scores 87 against today's Medium and build 4's Hard 100 against today's
  Hard; today's Hard scores 38 against build 4's Medium. Whether Hard still challenges an experienced
  casual player (FR-AI-02, RC-05) is now open; RC-04 and RC-05 run again on build 5.
- **Tests on the change** (T063, 2026-11-05): on build 4's values the depths test, the two-turn trap,
  the three-turn win, the full-board give-away and the strength match against the earlier level all
  failed (that match scored 52, below 70); with the new values the engine's 91 tests pass one at a time
  (45 s), and the Release strength suite passes: Medium 84.5 against Easy, Hard 85.5 against Medium,
  build 4's Medium 90 against Medium, build 4's Hard 98 against Hard (176 s), and the counts to 9 turns.
- **Build 5** (T063, 2026-11-05, `dbae342`, CI run 42123712973 green with both jobs, `main` fast-forwarded):
  `release.sh archive 5` with its check passing, `upload` at 18:19 local with the key (no signing error,
  and neither key value in the log), `VALID` within a few minutes, with no export-compliance question.
  What to Test now has build 4's text (read back equal). The internal groups have it
  (`IN_BETA_TESTING`); external testing reads `READY_FOR_BETA_SUBMISSION`, so build 5 needs its own Beta
  App Review submission, which waits for the owner's go-ahead. Its notes in `release/builds.md` name the
  17 checklist items an engine-only change cannot affect. A Release simulator build of the same commit
  (version 1.0 (5)) is installed over build 4's on "iPad (A16) E8": it opened in the iPhone window in
  portrait, and the owner played a game there ("enjoyable"), so RC-21 passed on build 5.
- **Build 5's Beta App Review** (T063, T047, 2026-11-05, on the owner's go-ahead): the submission
  returned `WAITING_FOR_REVIEW` and read `APPROVED` 20 seconds later, as build 4's had; build 5 joined
  the external group (now builds 1, 4 and 5), whose one tester can install it. The push of this record
  was refused four times by GitHub ("fatal error in commit_refs", no incident listed) and went through
  on a later retry.
- **Reports answered** (RC-27 in part, 2026-11-05): the owner emailed the tester that build 5 has easier
  levels, how to update in TestFlight, and asked for three games against Easy and a try of Hard. Both
  reports so far are answered; RC-27 stays open until the testers are in and their week has closed.
- **More external testers** (T044, T047, 2026-11-06): the owner named two more, added to the external
  group through the API (`POST /v1/betaTesters` with the group, 201 each; neither was a tester of the
  app before). Both read `INVITED` with an email invite, and the first tester reads `INSTALLED`, so the
  group has three testers, both new ones new to checkers (the owner's word, so either can play RC-04),
  and builds 1, 4 and 5; its public link stays off. `release.sh record 5 external`. Their week of feedback runs from 2026-11-06 to
  at least 2026-11-13. No tester's name or email is recorded here.
- **A fourth external tester** (T047, 2026-11-09): the owner named one more, added to the external
  group through the API (`GET /v1/betaTesters?filter[email]=` found no tester of the app, then `POST
  /v1/betaTesters` with the group, 201). The new one reads `INVITED` with an email invite, and the
  other three read `INSTALLED`, so the group has four testers, within T047's two to five. The new
  one is new to checkers too (the owner's word), so three of the four can play RC-04. The new one's
  week runs to at least 2026-11-16. No tester's name or email is recorded here.
- **A fifth external tester** (T047, 2026-11-09): the owner named one more, new to checkers (the
  owner's word), added to the external group the same way (`GET /v1/betaTesters?filter[email]=` found
  no tester of the app, then `POST /v1/betaTesters` with the group, 201, `inviteType` `EMAIL`). The
  group has five testers, T047's most: three `INSTALLED` and two `INVITED`; four of the five can play
  RC-04. The fifth's week runs to at least 2026-11-16. No tester's name or email is recorded here.

## §7 Submission (US6)

- **Gate** (T049, T050, 2026-10-28): `scripts/release.sh submit-check <build>` passes the good
  fixture pair (four items, two carried from build 1 by "cannot affect RC-01, RC-03") and refuses
  an open item, a failed one, one accepted without a reason, a build that is not the latest, one
  only uploaded, a rejected one, and an item from an earlier build that a later build's notes do
  not cover.
- **Submission and release** (T051, T052, SC-010): build 5 submitted as version 1.0 on 2026-12-01,
  manual release. App Review asked for more information (Guideline 2.1) on 2026-12-02; the owner
  answered with a screen recording from the iPhone (iOS 27.2.1) and new review notes and
  resubmitted the same day. Approved 2026-12-02 at 14:03 EST, "Pending Developer Release" (App
  Apple ID 6828523739, SKU `checkers-ios`); `release.sh record 5 approved`. Released by the owner on
  2026-12-03: App Store Connect shows "1.0 Ready for Distribution". Tag `v1.0` on `dbae342` pushed
  2026-12-03.

## §8 CI

- **US3** (2026-10-26, `f328c30`, run 40272374316): `CI gate` green with both jobs:
  `build-and-test` 27.9 minutes (176 app unit tests, 59 UI tests, 86 engine tests; the engine's
  SC-004 check passed, 14.0 s of wall clock) and `engine-strength` 5.3 minutes. `main`
  fast-forwarded to `f328c30`.
- **US4, first batch** (2026-10-27, `325b4b3`, run 40432329029): `CI gate` green with both jobs:
  `build-and-test` 31.9 minutes (179 app unit tests, 59 UI tests, 86 engine tests in 42.9 s one
  at a time; the SC-004 count passed after 4.6 s; the launch timing test reported) and
  `engine-strength` 6.1 minutes. `main` fast-forwarded to `325b4b3` on 2026-10-28.
- **US4, second batch** (2026-10-28, `614fdca`, run 40766132938): `CI gate` red. `build-and-test`
  failed after 34.7 minutes with three failures in code the batch did not touch, on an older
  runner image (`macos-26-arm64` 20261013.0424, against 20261021.0445 for the last green run)
  that ran everything about twice as slowly (the app's unit tests 21.0 s against 9.6 s, the
  unchanged engine tests 81.8 s against 42.9 s): `US4SoundPlaybackTests`' "a player whose sounds
  cannot be prepared says they are unavailable" (its 5-second wait expired; the test took 2.5,
  8.6, 12.9 and 15.7 s in four CI runs and 0.8 s locally, so its wait now allows 30 s, a test-only
  change); `testUS3_finishedGameCounts` (the tap on Computer in setup did not take, the form
  stayed on Two players with no difficulty buttons); `testUS5_auditNewGame` ("Audit failed to
  complete in time", an XCTest limit). The screenshot tests did not run (59 UI tests, as
  before). `engine-strength` passed. The batch was not landed on its own: the next push carries
  it with US2's code and one full run tests both.
- **US4's second batch and US2's code** (2026-10-28, `4e095e3`, run 40772536644): `CI gate`
  green with both jobs on image 20261021.0445: `build-and-test` 31.2 minutes (180 app unit tests,
  59 UI tests, 86 engine tests in 34.0 s; the SC-004 count passed after 2.7 s; the sound test
  passed after 13.2 s, beyond its old 5-second wait) and `engine-strength` 6.1 minutes. `main`
  fast-forwarded to `4e095e3`; posted on #185, #181 and #182.
- **The release tooling and checklist** (2026-10-28, `ba1b928`, run 40777068059): `CI gate`
  green with both jobs on image 20261021.618: `build-and-test` 28.4 minutes (16 script tests,
  among them the new `test-release-guards.sh`; 180 app unit tests in 9.9 s, 59 UI tests, 86
  engine tests in 30.7 s; the SC-004 count passed after 2.3 s; the sound test passed in about
  5 s) and `engine-strength` 5.6 minutes. `main` fast-forwarded past `ba1b928` with the
  session's close-out; posted on #186 (T041–T043) and #187 (T049, T050).

## §9 Quickstart and close-out (T055, T057, 2026-12-03)

- §1 on the Mac Studio (Xcode 27.2) at `3a5a32a` plus the `CLAUDE.md` change: `scripts/tests/run.sh`
  16 of 16, `traceability.py --check` and `check-format.sh --strict` pass. The blocking plan runs
  on CI (iOS 26.2); locally on iOS 27.2 it has one known failure, #224 (T054).
- §2 to §6: recorded above on build 5 (privacy, iPad, diagnostics, icon and listing, phone
  timings, TestFlight and testers). §7: build 5 approved 2026-12-02 and released 2026-12-03, tag
  `v1.0`.
- CI (T057): the last code commit, `ef1bb87`, passed with both jobs (run 46785492277:
  `build-and-test`, `engine-strength`, `CI gate`); the later commits change only documents and
  passed `CI gate` (runs 47076845126, 47077273404). `main` was fast-forwarded to the branch on
  2026-12-03.
- Left with the owner: install 1.0 from the App Store on the phone once it appears; the VoiceOver
  items accepted on automated tests (RC-07, RC-11, RC-17, RC-18) when VoiceOver can be run on the
  phone; 1.1's follow-ups #220 to #225.

