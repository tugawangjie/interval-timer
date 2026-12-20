# Interval Timer - Implementation Plan

This document explains how to build the app described in `spec.md`.
`spec.md` is the source of truth for behavior; this file is the source of truth for architecture, conventions, and testing.
`tasks.md` breaks this plan into parallelizable work items.

If this plan and `spec.md` disagree, `spec.md` wins and this plan must be updated.

## 1. Goals

- Ship a native iPhone interval timer that satisfies every acceptance criterion (AC) in `spec.md`.
- Keep the code small, boring, and testable: pure logic in a Swift package, thin SwiftUI views, platform APIs behind protocols.
- Make work safe to parallelize: clear module boundaries, file ownership per task, and contracts defined before implementation.
- Prove quality with automated unit tests, UI tests, lint, and a short manual device checklist for things simulators cannot verify.

## 2. Toolchain

- Xcode 26.x, Swift 6 language mode with strict concurrency, warnings treated as errors.
- Deployment target iOS 17.0, iPhone only, portrait only.
- Project generation: **XcodeGen** (`brew install xcodegen`), a dev-only tool.
  `project.yml` is committed; `*.xcodeproj` is generated and git-ignored.
  This avoids `project.pbxproj` merge conflicts when several agents add files in parallel.
  The shipped app still has zero third-party dependencies.
- Formatting and lint: `swift format` bundled with the Xcode toolchain, configured by `.swift-format` at the repo root.
- Test frameworks: Swift Testing (`import Testing`) for unit tests, XCTest/XCUITest for UI tests.
- Default simulator: `iPhone 17 Pro` (latest iOS runtime installed with Xcode).

## 3. Repository layout

```
interval-timer/
  spec.md  plan.md  tasks.md  README.md
  project.yml                      # XcodeGen definition (app, widget, test targets)
  Makefile                         # single entry point for build/test/lint
  .swift-format
  Packages/
    IntervalCore/                  # pure Swift package, no UIKit/SwiftUI/AVFoundation
      Package.swift                # platforms: iOS 17, macOS 14 (so `swift test` runs on the Mac)
      Sources/IntervalCore/
        Domain/                    # Cue, SoundID, IntervalSpec, RoutineSpec, Validation, Duration formatting
        Schedule/                  # Schedule builder (routine -> ordered steps)
        Engine/                    # WorkoutClock protocol, WorkoutSession state machine, Snapshot
        Persistence/               # SwiftData @Model types, mapping to/from specs, sample seeding
        Activity/                  # WorkoutActivityAttributes (shared with widget extension)
      Tests/IntervalCoreTests/
  App/
    IntervalTimer/                 # iOS app target
      App/                         # @main, dependency container, launch-argument handling
      Features/Library/
      Features/Editor/
      Features/Run/
      Services/Audio/              # AVAudioSession, sound playback, speech
      Services/LiveActivity/       # ActivityKit controller
      Services/System/             # idle timer, other UIKit bridges
      Support/                     # AccessibilityID, test hooks, shared view styles
      Resources/Sounds/            # bundled .caf files
      Resources/Assets.xcassets
      Info.plist
    IntervalTimerWidgets/          # Widget extension: Live Activity + Dynamic Island UI
    IntervalTimerTests/            # app-level unit tests (view models, services with fakes)
    IntervalTimerUITests/          # XCUITest end-to-end tests
  scripts/
    generate_sounds.swift          # synthesizes the bundled sounds
  .github/workflows/ci.yml
```

## 4. Architecture

### 4.1 Layers

1. **IntervalCore (package)**: all business logic.
   Deterministic, no platform side effects, fully unit tested with `swift test` on macOS in seconds.
2. **Services (app)**: thin adapters over AVFoundation, ActivityKit, and UIKit.
   Each is exposed to the rest of the app through a protocol so view models can be tested with fakes.
3. **Features (app)**: SwiftUI views plus `@Observable` view models.
   Views contain layout only; decisions live in view models or IntervalCore.

Dependencies point downward only: Features -> Services protocols -> IntervalCore.
The widget extension depends only on `IntervalCore` (for `WorkoutActivityAttributes`).

### 4.2 Domain model (IntervalCore/Domain)

Value types used everywhere outside persistence:

```swift
enum SoundID: String, CaseIterable, Codable, Sendable { case bell, boxingBell, beep, doubleBeep, whistle, gong, chime, clap }
enum Cue: Codable, Hashable, Sendable { case sound(SoundID), speak }
struct IntervalSpec: Codable, Hashable, Sendable, Identifiable { var id: UUID; var label: String; var duration: Int /* seconds */; var cue: Cue }
struct RoutineSpec: Codable, Hashable, Sendable, Identifiable {
  var id: UUID; var name: String
  var warmup: IntervalSpec?; var cycles: [CycleSpec]; var cooldown: IntervalSpec?
}
struct CycleSpec: Codable, Hashable, Sendable, Identifiable {
  var id: UUID; var name: String?; var intervals: [IntervalSpec]; var repeatCount: Int
  // roundDuration = sum of interval durations; duration = roundDuration * repeatCount
}
```

- Multiple cycles are an owner-requested addition (ADR 0002).
  `RoutineSpec` keeps a single-cycle convenience: `init(... cycle:cycleCount: ...)` and the `cycle` / `cycleCount` accessors read and write cycle 0.
- `Validation` returns a structured list of `ValidationIssue` (field path + reason), never a bool, so the editor can highlight specific fields.
  Field paths carry the cycle index: `.cycles` (cycle count), `.cycleName(cycle:)`, `.cycleIntervals(cycle:)`, `.cycleCount(cycle:)`, and `.interval(.cycle(cycle:index:), .label | .duration)`.
  `Slot.cycle(index:)` is shorthand for cycle 0.
  Issues come in editor order: name, warmup, cycles, then per cycle name, intervals, interval count, repeat count, then cooldown.
- Limits live in one place (`Limits.duration = 1...3599`, `Limits.repeatCount = 1...99` (alias `cycleCount`), `Limits.intervalsPerCycle = 1...20`, `Limits.cyclesPerRoutine = 1...10`, `Limits.labelLength = 1...30`).
- Cycle names are optional; a blank name means unnamed and only a name over 30 characters is invalid.
- Labels are trimmed before validation; an all-whitespace label is empty.
- Routine name follows the same 1-30 character rule *(plan default, spec is silent)*.
- `RoutineSpec.totalDuration` excludes the get-ready countdown and sums the warmup, every cycle's `duration`, and the cooldown.
- `DurationFormatter` produces `m:ss` / `mm:ss` strings used by every screen.

### 4.3 Schedule (IntervalCore/Schedule)

`Schedule(routine:)` flattens a routine into `[Step]`:

```swift
struct Step: Equatable, Sendable { let index: Int; let kind: Kind /* getReady, warmup, cycle(cycle: Int, round: Int, position: Int), cooldown */
  let label: String; let cue: Cue?; let start: TimeInterval; let duration: TimeInterval }
```

- Step 0 is always the 3-second get-ready step with `cue == nil`.
- Then warmup (if any), then each cycle in order with `repeatCount` rounds (all rounds of a cycle before the next cycle), then cooldown (if any).
- `start` offsets are cumulative from the beginning of the get-ready step.
- `nextLabel(after:)` returns the next step's label, or `"Finish"` after the last step.
  It is unaware of cycles, so the label after the last interval of one cycle is the first interval of the next.

### 4.4 Workout engine (IntervalCore/Engine)

The engine is a pure function of time, so backgrounding and suspension cannot desync it.

```swift
protocol WorkoutClock: Sendable { func now() -> Date }   // SystemClock in app, ManualClock in tests

struct Snapshot: Equatable, Sendable {
  enum Phase { case running, paused, finished }
  let phase: Phase; let step: Step?; let remaining: TimeInterval; let nextLabel: String?
  let activeElapsed: TimeInterval                           // excludes pauses and get-ready
}

@MainActor final class WorkoutSession {
  init(schedule: Schedule, clock: WorkoutClock)
  func start(); func pause(); func resume(); func stop()
  func snapshot() -> Snapshot
  func poll() -> [WorkoutEvent]                             // events since the last poll
}
enum WorkoutEvent: Equatable { case stepStarted(Step), finished }
```

- State is `startDate` plus accumulated paused duration plus optional `pausedAt`.
  Elapsed = `now - startDate - pausedTotal` (frozen at `pausedAt` while paused).
- `poll()` compares the current step index with the last reported index.
  If several steps were crossed at once (for example after a long suspension), only the latest `stepStarted` is emitted so stale cues never pile up.
- The app drives `poll()` from a single `@MainActor` loop at 20 Hz while a session is active.
  20 Hz keeps worst-case cue latency at ~50 ms, well inside the 250 ms requirement of AC 8.
- Remaining time on screen is displayed with `ceil` so the display reads `0:01` until the step truly ends and never shows `0:00` mid-interval.

### 4.5 Persistence (IntervalCore/Persistence)

- SwiftData `@Model` classes: `RoutineRecord` with ordered `IntervalRecord` children (explicit `cycleIndex` and `sortIndex`, since SwiftData relationships are unordered), plus optional warmup/cooldown records.
  Per-cycle data that is not an interval (id, name, repeat count) is stored as JSON in `RoutineRecord.cycleMetaData`.
  `RoutineRecord.cycleCount` is kept and always equals cycle 0's repeat count.
- Migration (ADR 0002): `IntervalRecord.cycleIndex` (default 0) and `RoutineRecord.cycleMetaData` (optional) are additive, so SwiftData migrates an existing store lightweight with no data loss.
  A record without `cycleMetaData` reads back as one cycle using `cycleCount`.
  A test opens a fixture written by the previous schema (`scripts/make_legacy_store_fixture.sh`).
- `RoutineRecord.spec` / `RoutineRecord.apply(_ spec:)` convert between records and `RoutineSpec`.
  Views and the editor work on `RoutineSpec` drafts; only the library store touches records.
- `RoutineStore` (`@MainActor`) offers `all()`, `save(_:)`, `duplicate(id:)`, `delete(id:)`.
  Duplicating copies every cycle with fresh ids.
  Duplicates get the name `"<name> copy"`, truncated to 30 characters.
- `SampleSeeder` inserts "Jump Rope HIIT" once, on first launch only, tracked with a flag so deleting it does not resurrect it.
  Sample cues *(plan default)*: warmup and cooldown speak their label, Fast skip uses `boxingBell`, Rest uses `chime`.
- `ModelContainer` factory supports three modes: on-disk default, on-disk at a custom URL (UI tests that relaunch), and in-memory (unit tests).

### 4.6 Audio (App/Services/Audio)

```swift
@MainActor protocol CuePlaying { func prepare() throws; func play(_ cue: Cue, label: String); func playFinish(); func teardown() }
```

`AudioCueService` is the only type that touches `AVAudioSession`, `AVAudioPlayer`, and `AVSpeechSynthesizer`.

- Info.plist `UIBackgroundModes = [audio]` so the run loop and cues keep working while locked (AC 8).
- Category `.playback` so cues play with the silent switch on (AC 10).
- Staying alive in the background: while a workout runs, the service plays a silent looping buffer with options `[.mixWithOthers]`, which does not affect other audio.
- Ducking (AC 9): immediately before a cue the service sets options `[.mixWithOthers, .duckOthers]` and reactivates the session; when the sound or utterance finishes it restores `[.mixWithOthers]` and reactivates so other audio returns to full volume.
  Music is never stopped because `.mixWithOthers` is always present.
- Speech uses `AVSpeechSynthesizer` with `usesApplicationAudioSession = true`, the device's current language voice, default rate.
- All sound files are preloaded at `prepare()` to avoid first-play latency.
- `AVAudioSession.interruptionNotification` (began) -> calls the injected `onInterruption` handler, which pauses the workout.
  On interruption ended the workout stays paused; the user resumes manually.
- The service depends on a small `AudioSessionConfiguring` protocol so unit tests can assert the exact category/option sequence without real hardware.

The ducking toggle is the main technical risk.
Task T05 is a device spike that must confirm it on a physical iPhone with Spotify or Apple Music before UI integration relies on it.
If toggling options while active does not release ducking, the fallback is to deactivate with `.notifyOthersOnDeactivation` after each cue and keep the process alive with a short reactivation; the spike records which approach works.

### 4.7 Live Activity (App/Services/LiveActivity + App/IntervalTimerWidgets)

```swift
struct WorkoutActivityAttributes: ActivityAttributes {
  let routineName: String
  struct ContentState: Codable, Hashable {
    let label: String; let nextLabel: String
    let stepEnd: Date?            // set while running -> drives Text(timerInterval:)
    let pausedRemaining: Int?     // set while paused -> static text + "Paused"
  }
}
@MainActor protocol LiveActivityControlling { func start(name: String, state: ContentState); func update(_ state: ContentState); func end() }
```

- Info.plist `NSSupportsLiveActivities = YES`.
- The app updates the activity only on step changes, pause, and resume; the system timer style renders the countdown without app wakeups.
- The widget shows lock screen, Dynamic Island compact, minimal, and expanded presentations.
- If Live Activities are disabled by the user, the controller no-ops; the workout must still work.
- `end()` uses `.immediate` dismissal on stop and finish.

### 4.8 Features

- **Library**: `NavigationStack` list of routines (name + formatted total), swipe actions for Duplicate and Delete (Delete confirms), toolbar "+" to create, tap row to open a detail sheet with Start and Edit *(plan default for navigation; spec only requires the actions to exist)*.
  Empty state uses `ContentUnavailableView` with a "Create Routine" button.
- **Editor**: `Form` with sections Name, Warmup (toggle + fields), one section per cycle (reorderable list + Add Interval + repeat stepper + derived duration; cycles can be added, removed, and reordered, ADR 0002), Cooldown (toggle + fields), and a footer showing live total.
  Duration input is a minutes/seconds wheel picker.
  Cue picker is a segmented control (Sound / Speak label) plus a sound list with tap-to-preview.
  Save is disabled while `Validation` reports issues; offending fields show a red caption.
  Cancel with unsaved changes asks to discard *(plan default)*.
- **Run**: full-screen cover with current label, huge monospaced-digit countdown, "Next: X", Pause/Resume and Stop.
  Stop shows a confirmation dialog.
  Idle timer is disabled while the run screen is visible.
  Finish shows the Done screen with total active time and a "Back to Library" button.
  Run screen ignores the device auto-lock only in the foreground; background behavior is handled by audio.

### 4.9 Dependency container and test hooks

`AppEnvironment` builds real or fake services based on launch arguments, read once at startup:

| Launch argument | Effect |
| --- | --- |
| `-uiTesting` | Disables animations and enables the other test hooks. |
| `-storeURL <path>` | Uses an on-disk store at this path, so a test can relaunch and check persistence. |
| `-resetStore` | Deletes the store and the "sample seeded" flag before launch. |
| `-skipSample` | Does not seed the sample routine. |
| `-fixture <name>` | Seeds a named routine fixture (for example `short`: warmup 1s, 2 x [A 2s, B 1s], cooldown 1s). |
| `-cueLog` | Replaces `AudioCueService` with a recording fake and shows a hidden accessibility element listing fired cues, for example `sound:bell:A`, `speak:B`, `finish`. |
| `-fakeLiveActivity` | Uses a recording fake for Live Activities. |

These hooks exist only to make tests deterministic; they do not change product behavior.
Every interactive and asserted element has an identifier from the `AccessibilityID` enum in `Support/`, for example `library.row.<name>`, `editor.save`, `run.countdown`, `run.next`, `run.pause`, `run.stop`, `done.total`.

## 5. Testing strategy

Quality gate: a task is not done until its tests exist and pass, lint is clean, and no test is flaky.

### 5.1 Test layers

| Layer | Where | Runs with | Purpose |
| --- | --- | --- | --- |
| Core unit tests | `Packages/IntervalCore/Tests` | `make test-core` (`swift test`, macOS) | Domain, validation, schedule, engine timing, persistence mapping. Fast, exhaustive, fake clock. |
| App unit tests | `App/IntervalTimerTests` | `make test-app` (simulator) | View models, audio session sequencing, interruption handling, Live Activity state mapping, launch-argument parsing. All with fakes. |
| UI tests | `App/IntervalTimerUITests` | `make test-ui` (simulator) | End-to-end user flows through the real UI, mapped to ACs. |
| Device checklist | `docs/device-checklist.md` | Human on a physical iPhone | Lock screen audio, silent switch, ducking over music, Live Activity, stopwatch drift. |

### 5.2 Unit test rules

- Use Swift Testing with `@Test` and parameterized arguments for boundary tables.
- Time-dependent code uses `ManualClock`; no unit test calls `sleep` or depends on wall-clock time.
- Every bug fix starts with a failing test that reproduces it.
- Coverage target: 90%+ line coverage for `IntervalCore`, measured with `swift test --enable-code-coverage`.

### 5.3 UI test rules

- Every test launches with `-uiTesting -resetStore` plus the hooks it needs, so tests are independent and order does not matter.
- Use the `short` fixture (or build a short routine through the UI) so a full run finishes in about 10 seconds.
- Wait with `waitForExistence(timeout:)` or predicate expectations; never fixed sleeps.
- Query elements only by `AccessibilityID`, never by visible text, except when asserting the text itself.
- Use page-object helpers (`LibraryScreen`, `EditorScreen`, `RunScreen`) under `App/IntervalTimerUITests/Screens/` to keep tests readable and to give parallel agents stable APIs.
- Flakiness check: `make test-ui-repeat` runs the suite 3 times with `-test-iterations 3 -run-tests-until-failure`; any failure blocks merge.

### 5.4 AC traceability

| AC | Core unit | App unit | UI test | Device |
| --- | --- | --- | --- | --- |
| 1 Create + persist sample | total duration = 660s, record round-trip | | `testCreateSampleRoutineAndPersistAcrossRelaunch` | |
| 2 Editor validation | boundary tables for every limit | editor VM `canSave` and field issues | `testInvalidFieldsDisableSave` | |
| 3 Interval order | schedule order for all warmup/cooldown combos | | `testRunPlaysStepsInOrder` (cue log) | |
| 4 Correct cue | step cue mapping | `AudioCueService` routes sound vs speech | `testEachIntervalFiresItsCue` (cue log) | Listen once |
| 5 Run screen labels | `nextLabel` across cycle and cooldown boundaries, `Finish` | run VM snapshot mapping | `testRunScreenShowsCurrentAndNext` | |
| 6 Pause/resume | pause math, active time excludes pause | run VM pause | `testPauseFreezesCountdown` | |
| 7 Stop confirmation | | run VM stop flow | `testStopRequiresConfirmation` | |
| 8 Locked phone | | background mode in Info.plist, session sequence | | Required |
| 9 Ducking over music | | option sequence: mix -> mix+duck -> mix | | Required |
| 10 Silent switch | | category is `.playback` | | Required |
| 11 Live Activity | attributes encoding | controller start/update/end mapping | `testLiveActivityLifecycle` (`-fakeLiveActivity`) | Required |
| 12 Drift < 1s | 11-minute simulated run with jittered polling: every step starts within 50 ms of schedule | | | Stopwatch |

Additional UI tests not tied to a single AC: empty state, duplicate, delete confirmation, reorder intervals, toggle warmup/cooldown, discard unsaved changes, Done screen back to library.

## 6. Quality gates and commands

| Command | Does |
| --- | --- |
| `make bootstrap` | Installs XcodeGen if missing and generates the project. |
| `make generate` | Regenerates `IntervalTimer.xcodeproj` from `project.yml`. |
| `make lint` | `swift format lint --strict --recursive` on all Swift sources. |
| `make format` | Applies `swift format` in place. |
| `make test-core` | `swift test` in `Packages/IntervalCore`. |
| `make test-app` | `xcodebuild test` for `IntervalTimerTests` on the default simulator. |
| `make test-ui` | `xcodebuild test` for `IntervalTimerUITests` on the default simulator. |
| `make test-ui-repeat` | UI tests 3 iterations, stop on first failure. |
| `make test` | lint + all test layers. Must pass before any task is marked done. |

CI (`.github/workflows/ci.yml`) runs `make test` on a macOS runner for every push and pull request.

## 7. Conventions for agents

- Read `spec.md`, this file, and your task card in `tasks.md` before starting.
- Only edit files listed under your task's **Owns**.
  If you need a change elsewhere, note it in your task's hand-off notes instead of editing; the coordinator applies it.
  Exception: adding new files under directories you own.
- Contracts (protocols and shared types created in T02) change only through the coordinator.
- Run `make generate` after adding files; never commit the generated project.
- Add accessibility identifiers to `AccessibilityID` through T02's file; feature tasks may append cases for their own screen only.
- Commit messages follow the repo conventions in `~/AGENTS.md` (imperative subject, why in the body, no agent attribution).
- Report unspecified behavior back to the coordinator instead of guessing when it affects user-visible behavior; small internal decisions are yours.
- Definition of done for every task:
  1. Behavior matches `spec.md`.
  2. Tests listed in the task card exist and pass.
  3. `make lint` and `make test` pass locally.
  4. UI work has been viewed in the simulator in light and dark mode, Dynamic Type default and XXL, and looks right: aligned, no clipped text, no layout jumps when digits change.
  5. Hand-off notes recorded in the task card section of the PR or commit body.

## 8. Risks

| Risk | Mitigation |
| --- | --- |
| Ducking does not release after a cue | T05 device spike before integration; documented fallback in 4.6. |
| App suspended while locked, cues missed | Silent keep-alive audio + background audio mode; verified in device checklist. |
| Live Activity countdown lags app state | Activity updated on every step change; countdown rendered by system timer from absolute `stepEnd`. |
| UI tests slow or flaky due to real time | 1-2 second fixture intervals, existence waits, repeat runs in CI. |
| Synthesized sounds sound cheap | T06 generates distinct, normalized sounds; replace later with CC0 recordings without code changes because sounds are addressed by `SoundID` file name. |
| SwiftData ordering bugs | Explicit `sortIndex`, round-trip tests including reorder. |

## 9. Decisions made in this plan (spec is silent)

- Routine name must be 1-30 characters.
- Get-ready countdown is silent and excluded from total and active time.
- After a long suspension only the latest crossed step's cue plays.
- Sample routine cues: warmup/cooldown speak, Fast skip `boxingBell`, Rest `chime`.
- Deleting the sample routine is permanent; it is not re-seeded.
- Editor asks to discard unsaved changes on Cancel.
- Library rows open a detail sheet with Start and Edit.
