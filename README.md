# Interval Timer

An iPhone interval timer for jump rope style workouts.
You build routines (warmup, repeated cycle, cooldown) with a sound or spoken cue per interval, and run them with the phone locked while music plays.
Behavior is defined in `spec.md`, architecture in `plan.md`, and work items in `tasks.md`.

## Requirements

- macOS with Xcode 26.x and the iOS 26 simulator runtime, including the `iPhone 17 Pro` simulator.
- XcodeGen, installed by `make bootstrap` through Homebrew.
- iOS 17.0 or later on the device, iPhone only, portrait only.
- No third-party dependencies ship in the app.

## Build

```
make bootstrap   # installs XcodeGen if missing and generates IntervalTimer.xcodeproj
make generate    # regenerates the project after adding or moving files
open IntervalTimer.xcodeproj
```

The Xcode project is generated from `project.yml` and is not committed.
Run `make generate` whenever you add, remove, or rename a file.

## Test

```
make lint             # swift format lint, strict
make test-core        # IntervalCore unit tests with swift test, on the Mac, seconds
make test-app         # app unit tests on the simulator
make test-ui          # end-to-end UI tests on the simulator, slow
make test-ui-repeat   # UI tests 3 times, stops on the first failure
make test             # lint, then every test layer
```

Set `SIMULATOR` to use a different device, for example `make test-app SIMULATOR="iPhone 17e"`.
Only one `xcodebuild` run should use a simulator at a time.
Run `make format` to apply formatting before committing.

## Run on a device

1. Run `make bootstrap` and open `IntervalTimer.xcodeproj`.
2. Select the `IntervalTimer` target, open Signing & Capabilities, and choose your team.
3. Change the bundle identifier prefix if `com.tuga.intervaltimer` is not available to your team.
   Change the widget extension's identifier to the same prefix plus `.widgets`, and update `bundleIdPrefix` and both `PRODUCT_BUNDLE_IDENTIFIER` values in `project.yml` so a regenerate keeps them.
4. Select your iPhone as the run destination and press Run.
5. On the phone, trust the developer certificate if asked, and allow Live Activities in Settings for the app.
6. Follow `docs/device-checklist.md` to verify lock screen audio, ducking, the silent switch, and the Live Activity.

## Documentation map

| File | What it holds |
| --- | --- |
| `spec.md` | Product behavior and acceptance criteria. The source of truth. |
| `plan.md` | Architecture, testing strategy, and decisions where the spec is silent. |
| `tasks.md` | Work items, task status, and human follow-ups. |
| `AGENTS.md` | Working rules for contributors, human or automated, including commit messages. |
| `docs/CONVENTIONS.md` | File headers, doc comments, naming, accessibility identifiers, tests, and commit hygiene. |
| `docs/test-matrix.md` | Which automated tests cover each acceptance criterion. |
| `docs/device-checklist.md` | Manual device verification and the visual polish pass, to be filled in by a person. |
| `docs/audio-spike.md` | The device spike for ducking and background cues, with its outcome still to be recorded. |
| `docs/adr/` | Architecture decision records. |
| `scripts/generate_sounds.swift` | Synthesizes the bundled sounds. |

## Repository layout

- `Packages/IntervalCore`: pure Swift domain, schedule, engine, and persistence, tested on the Mac.
- `App/IntervalTimer`: the app target, with features, services, and test hooks.
- `App/IntervalTimerWidgets`: the Live Activity and Dynamic Island extension.
- `App/IntervalTimerTests` and `App/IntervalTimerUITests`: app unit tests and end-to-end tests.
