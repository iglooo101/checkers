# Validation: Online play (E9, version 1.1)

Results of the checks in `tasks.md`, newest last in each section.

## §1 Automated

- **T001, CI on Xcode 27.2 (#225)**, 2026-12-03: `build-and-test` and `engine-strength` run on
  GitHub's `xcode-27` runner (`/Applications/Xcode_27.2.app`), tests on the iPhone 17 simulator
  on iOS 27.2. `scripts/screenshots.sh` moved to the same simulator. Locally on the Mac Studio
  (Xcode 27.2): script tests and `check-format.sh --strict` pass. CI run: pending.
- **T002, the second restore alert (#224)**, 2026-12-03: reproduced on the iPhone 17 simulator
  on iOS 27.2 (`testUS4_bothDamaged`: "No alert \"Your record couldn't be restored…\"", the
  other two restore UI tests passed). iOS 27 drops an alert presented while the previous one is
  still closing; `HomeView` now closes the notice when the alert's binding turns false and
  presents the next after 0.4 s. Locally `US4RestoreFailureUITests` (3) and
  `US4RestoreFailureTests` (4) pass. CI run: pending.

## §2 Spikes

## §3 Hand checks
