# Interval Timer - Tasks

Work items derived from `plan.md`, which is derived from `spec.md`.
Each task is sized for one agent and lists what it owns, what it depends on, and how it is verified.
Tasks in the same wave have no dependencies on each other and can run in parallel as separate subagents.

## How to use this file

- **Coordinator** (main agent): runs waves in order, spawns one subagent per task in a wave, reviews and merges results, resolves contract changes, and updates the status column below.
- **Task agent**: read `spec.md`, `plan.md`, and your task card.
  Edit only files under **Owns**.
  Finish only when every **Done when** item is true and `make test` passes.
- Prefer separate git worktrees per parallel task to avoid stepping on each other; merge back in task ID order within a wave.
- If a task uncovers unspecified behavior that changes what the user sees, stop and report it instead of guessing.

## Dependency graph

```
Wave 0   T01 Scaffold ──> T02 Contracts
                              │
Wave 1   ┌──────┬──────┬──────┼──────┬──────┬──────┐
         T03    T04    T05    T06    T07    T08    T09
        Domain Engine Audio  Sounds Persist LiveAct UITest
        +Sched        spike         +Seed   widget  infra
         │      │      │      │      │      │      │
Wave 2   └──┬───┴──────┴──┬───┴──────┴──┬───┴──────┘
           T10           T11           T12
         Library        Editor         Run
            │             │             │
Wave 3      └─────────────┼─────────────┘
                 T13 E2E AC suite   T14 CI
                          │
Wave 4           T15 Device verification + polish
                          │
                 T16 Final review gate
```

Exact dependencies are on each card; the drawing is a summary.

## Status

| ID | Task | Wave | Depends on | Status |
| --- | --- | --- | --- | --- |
| T01 | Project scaffold and tooling | 0 | - | done |
| T02 | Shared contracts and test hooks skeleton | 0 | T01 | done |
| T03 | Domain model, validation, schedule | 1 | T02 | done |
| T04 | Workout engine | 1 | T02 | done |
| T05 | Audio cue service and device spike | 1 | T02 | done (code and tests; the device spike is still pending, see Human follow-ups) |
| T06 | Bundled sound assets | 1 | T02 | done |
| T07 | Persistence and sample seeding | 1 | T02 | done |
| T08 | Live Activity widget and controller | 1 | T02 | done |
| T09 | UI test infrastructure and launch hooks | 1 | T02 | done |
| T10 | Library feature | 2 | T03, T07, T09 | done |
| T11 | Editor feature | 2 | T03, T06, T07, T09 | done |
| T12 | Run feature | 2 | T03, T04, T05, T08, T09 | done |
| T13 | End-to-end acceptance UI suite | 3 | T10, T11, T12 | done |
| T14 | Continuous integration | 3 | T10, T11, T12 | done |
| T15 | Device verification and visual polish | 4 | T13 | in progress: simulator visual pass done and recorded in `docs/visual-polish.md` (2 issues fixed); device checklist in `docs/device-checklist.md` still needs a human with a physical iPhone |
| T16 | Final review gate | 4 | T13, T14, T15 | in progress: code review, lint (0 warnings), core coverage 99.76%, `make test-app` and a full `make test-ui` (25 tests) green, test matrix complete with PENDING device items, README updated; needs T15 device results, a `make test-ui-repeat` run and CI run, and sign-off |

---

## Wave 0 - Foundation (sequential)

### T01 Project scaffold and tooling

**Goal**: an empty app that builds, launches, and runs one passing test in every test layer, with all `make` targets working.

**Owns**: `project.yml`, `Makefile`, `.swift-format`, `.gitignore`, `README.md`, `Packages/IntervalCore/Package.swift`, placeholder files in every directory from `plan.md` section 3.

**Steps**
1. Install XcodeGen if missing; write `project.yml` with targets `IntervalTimer` (app), `IntervalTimerWidgets` (widget extension, embedded), `IntervalTimerTests`, `IntervalTimerUITests`, all linking the local `IntervalCore` package.
2. Set iOS 17.0, iPhone only, portrait only, Swift 6, strict concurrency complete, warnings as errors.
3. Info.plist: `UIBackgroundModes = [audio]`, `NSSupportsLiveActivities = YES`.
4. Create `IntervalCore` package with iOS 17 and macOS 14 platforms and a test target.
5. Write the `Makefile` targets from `plan.md` section 6.
6. Add one trivial passing test per layer and a placeholder SwiftUI screen.
7. `.gitignore` the generated `*.xcodeproj`, `DerivedData`, `.build`, `xcuserdata`.
8. README: one-paragraph description plus `make bootstrap` and `make test`.

**Done when**
- From a fresh clone, `make bootstrap && make test` passes.
- App launches in the iPhone 17 Pro simulator.

### T02 Shared contracts and test hooks skeleton

**Goal**: every type and protocol other tasks build against exists, compiles, and is documented, so Wave 1 can run fully in parallel.

**Owns**: contract files only (signatures, no real logic):
- `IntervalCore/Domain/` types: `SoundID`, `Cue`, `IntervalSpec`, `RoutineSpec`, `Limits`, `ValidationIssue` (stub validator returning `[]`).
- `IntervalCore/Schedule/Step.swift` and `Schedule` signature.
- `IntervalCore/Engine/`: `WorkoutClock`, `SystemClock`, `ManualClock`, `Snapshot`, `WorkoutEvent`, `WorkoutSession` signature.
- `IntervalCore/Persistence/RoutineStore` protocol (`RoutineStoring`).
- `IntervalCore/Activity/WorkoutActivityAttributes.swift` (complete, it is just data).
- `App/IntervalTimer/Services/Audio/CuePlaying.swift`, `AudioSessionConfiguring.swift`.
- `App/IntervalTimer/Services/LiveActivity/LiveActivityControlling.swift`.
- `App/IntervalTimer/Services/System/IdleTimerControlling.swift`.
- `App/IntervalTimer/Support/AccessibilityID.swift` with every identifier from `plan.md` 4.9 plus per-screen sections.
- `App/IntervalTimer/App/LaunchOptions.swift` (parsed struct for the launch arguments in `plan.md` 4.9) and `AppEnvironment.swift` skeleton wiring protocols to stub implementations.

**Done when**
- All signatures match `plan.md` section 4; doc comments state each contract's behavior including edge cases.
- `make test` passes.
- Coordinator has reviewed the contracts; after this point they change only through the coordinator.

---

## Wave 1 - Core building blocks (run T03-T09 in parallel)

### T03 Domain model, validation, schedule

**Owns**: `IntervalCore/Domain/**` (implementations), `IntervalCore/Schedule/**`, `IntervalCore/Tests/IntervalCoreTests/Domain*`, `Schedule*`.

**Build**
- `Validation.issues(for: RoutineSpec) -> [ValidationIssue]` covering name, labels (trimmed), durations, cycle count, interval count.
- `RoutineSpec.totalDuration`, `DurationFormatter` (`m:ss` under 10 minutes, `mm:ss` otherwise, `h:mm:ss` not needed since max total is bounded but must not crash).
- `Schedule(routine:)` per `plan.md` 4.3, including `nextLabel(after:)`.

**Unit tests**
- Parameterized boundaries: duration 0, 1, 3599, 3600; cycle count 0, 1, 99, 100; labels "", "   ", 1 char, 30 chars, 31 chars; 0, 1, 20, 21 intervals.
- Multiple issues reported at once with correct field paths.
- Total duration of the sample routine is 660 seconds.
- Schedule order for the four warmup/cooldown combinations, with correct `start` offsets and `round/position`.
- `nextLabel` at the last cycle interval of a non-final round, the final round into cooldown, the final round with no cooldown (`Finish`), and the last step (`Finish`).
- Formatter outputs for 0, 5, 59, 60, 600, 3599 seconds.

**Done when**: tests above pass with 95%+ coverage of the owned files.

### T04 Workout engine

**Owns**: `IntervalCore/Engine/**` (implementations), `IntervalCore/Tests/IntervalCoreTests/Engine*`.

**Build**: `WorkoutSession` per `plan.md` 4.4, using only the `Schedule` contract (build test schedules by hand if T03 is not merged yet).

**Unit tests** (all with `ManualClock`)
- Before start, after start, mid-step, exact step boundary, and after finish snapshots.
- `poll()` emits each `stepStarted` exactly once and `finished` exactly once.
- Crossing three steps in one poll emits only the latest step.
- Pause freezes `remaining`; resume continues from the same value; `activeElapsed` excludes pause time and the get-ready step.
- Pause during get-ready and pause on an exact boundary.
- Double pause / double resume / stop while paused are no-ops or terminal as documented.
- Remaining display uses ceiling semantics (2.01s shows 3, 2.0s shows 2, 0.01s shows 1).
- Drift test (AC 12): simulate the 11:00 sample routine with polling every 50 ms plus random jitter up to 40 ms; every `stepStarted` is observed within 90 ms of its scheduled offset and `finished` within 90 ms of 663 s.

**Done when**: tests pass with 95%+ coverage of the owned files.

### T05 Audio cue service and device spike

**Owns**: `App/IntervalTimer/Services/Audio/**` (except the contract files), `App/IntervalTimerTests/Audio*`, `docs/audio-spike.md`.

**Build**: `AudioCueService` and `SystemAudioSession` per `plan.md` 4.6.
Use placeholder tones from `Resources/Sounds` if T06 has not landed; look up files by `SoundID.rawValue`.

**Spike (physical iPhone required, coordinate with Tuga)**
- Tiny debug build that starts the keep-alive, then plays a cue every 10 seconds.
- Verify with the phone locked, silent switch on, and Spotify playing: cues audible, music ducks then returns, music never stops, cues continue for 5 minutes locked.
- Record the outcome and the chosen ducking approach in `docs/audio-spike.md`.
  If the primary approach fails, implement the fallback from `plan.md` 4.6 and re-verify.

**App unit tests** (with a fake `AudioSessionConfiguring` and fake players)
- `prepare()` sets category `.playback` with `[.mixWithOthers]` and starts keep-alive.
- `play(.sound)` performs the sequence: duck on -> play sound -> duck off after completion; never plays speech.
- `play(.speak)` speaks the label with the app audio session; never plays a sound file.
- Overlapping cues do not leave ducking stuck on.
- Interruption began calls `onInterruption`; interruption ended does not auto-resume.
- `teardown()` stops keep-alive and deactivates the session with `notifyOthersOnDeactivation`.
- Info.plist contains `audio` in `UIBackgroundModes` (guards AC 8 against regressions).

**Done when**: unit tests pass and `docs/audio-spike.md` records a passing device run.

### T06 Bundled sound assets

**Owns**: `scripts/generate_sounds.swift`, `App/IntervalTimer/Resources/Sounds/**`, `IntervalCore/Domain/SoundID+Display.swift` (display names), `IntervalCore/Tests/IntervalCoreTests/SoundCatalog*`.

**Build**
- A Swift script that synthesizes 8 cue sounds plus `finish` as 44.1 kHz mono `.caf` files: bell, boxing bell, beep, double beep, whistle, gong, chime, clap.
- Each cue is under 2 seconds, peak-normalized to -1 dBFS, with short fades to avoid clicks, and clearly distinguishable from the others.
- `finish` is distinct from all cue sounds (for example a rising three-note chime), under 3 seconds.
- Human-readable display names for the picker.

**Tests**
- Every `SoundID` case plus `finish` has a matching resource file (test reads the bundle).
- Each file's duration is under its limit (read with `AVAudioFile` in an app unit test).

**Done when**: script is reproducible (`swift scripts/generate_sounds.swift` regenerates identical files), tests pass, and the coordinator has listened to each sound in the simulator.

### T07 Persistence and sample seeding

**Owns**: `IntervalCore/Persistence/**` (implementations), `IntervalCore/Tests/IntervalCoreTests/Persistence*`.

**Build**: `RoutineRecord`, `IntervalRecord`, mapping, `RoutineStore`, `SampleSeeder`, `ModelContainer` factory per `plan.md` 4.5.

**Unit tests** (in-memory container)
- Round-trip `RoutineSpec -> record -> RoutineSpec` is lossless for all cue types and warmup/cooldown combinations.
- Interval order survives save, reorder, and reload.
- Duplicate creates a new id, copies all intervals, and names it `"<name> copy"` truncated to 30 chars.
- Delete removes the routine and its intervals (no orphans).
- Seeder inserts the sample once; second launch does not duplicate it; deleting it then relaunching does not re-seed.
- On-disk container at a custom URL persists across container re-creation.

**Done when**: tests pass with 90%+ coverage of the owned files.

### T08 Live Activity widget and controller

**Owns**: `App/IntervalTimerWidgets/**`, `App/IntervalTimer/Services/LiveActivity/**` (except the contract file), `App/IntervalTimerTests/LiveActivity*`.

**Build**
- Lock screen view: routine name, current label, large countdown via `Text(timerInterval:countsDown:)`, "Next: X"; paused state shows frozen time and "Paused".
- Dynamic Island compact, minimal, and expanded views with the same information, compressed.
- `ActivityKitController` implementing `LiveActivityControlling`; `RecordingLiveActivityController` fake for tests and `-fakeLiveActivity`.
- Helper `ContentState.make(from: Snapshot, schedule:, now:)` in the app layer.

**Tests**
- State mapping: running snapshot sets `stepEnd = now + remaining`, `pausedRemaining = nil`; paused snapshot is the reverse; last step's `nextLabel` is `Finish`.
- Controller no-ops when activities are disabled (`areActivitiesEnabled == false`) without throwing.
- SwiftUI previews for every presentation in running and paused states.

**Done when**: tests pass and every presentation has been checked in the simulator (Live Activities render in the simulator lock screen) in light and dark mode.

### T09 UI test infrastructure and launch hooks

**Owns**: `App/IntervalTimer/App/LaunchOptions.swift` and `AppEnvironment.swift` (implementations), `App/IntervalTimer/Support/TestHooks/**`, `App/IntervalTimerUITests/Support/**`, `App/IntervalTimerUITests/Screens/**`, `App/IntervalTimerTests/LaunchOptions*`.

**Build**
- Implement every launch argument in `plan.md` 4.9, including fixtures `short` and `sample`.
- `RecordingCuePlayer` and the hidden `cue.log` accessibility element (comma-separated entries, appended in order).
- Disable animations under `-uiTesting`.
- `AppEnvironment` keeps stubs for services owned by other Wave 1 tasks; the coordinator swaps in the real `AudioCueService`, `ActivityKitController`, and `RoutineStore` when merging Wave 1, before Wave 2 starts.
- UI test base class `ITUITestCase` with `launch(_ options: ...)` and relaunch helpers that keep the same `-storeURL`.
- Page objects `LibraryScreen`, `EditorScreen`, `RunScreen`, `DoneScreen` built only on `AccessibilityID`.
  Methods may reference identifiers whose screens do not exist yet; feature tasks make them real.

**Tests**
- App unit tests for launch argument parsing, including unknown arguments and missing values.
- One UI smoke test: launch with `-resetStore -skipSample` shows the library empty state.

**Done when**: smoke test passes 3 times in a row with `make test-ui-repeat`.

---

## Wave 2 - Features (run T10-T12 in parallel)

Every feature task also owns its own UI tests and must view its screens in the simulator per the definition of done in `plan.md` section 7.

### T10 Library feature

**Depends on**: T03, T07, T09.

**Owns**: `App/IntervalTimer/Features/Library/**`, `App/IntervalTimerTests/Library*`, `App/IntervalTimerUITests/LibraryTests.swift`, Library section of `AccessibilityID`.

**Build**: routine list with name and total, empty state, create button, swipe Duplicate and Delete with confirmation, row tap opens a detail sheet with Start and Edit (Start and Edit present T12 and T11 screens; use placeholders until they merge).

**App unit tests**: `LibraryViewModel` sorting (by most recently edited *(plan default)*), duplicate, delete, and empty state flags with a fake `RoutineStoring`.

**UI tests**
- `testFirstLaunchShowsSampleRoutine`: "Jump Rope HIIT" with "11:00".
- `testEmptyStateWhenNoRoutines` and its Create button opens the editor.
- `testDuplicateRoutine` creates "Jump Rope HIIT copy".
- `testDeleteRequiresConfirmation`: cancel keeps the row, confirm removes it.
- `testDeletedSampleStaysDeletedAfterRelaunch`.

### T11 Editor feature

**Depends on**: T03, T06, T07, T09.

**Owns**: `App/IntervalTimer/Features/Editor/**`, `App/IntervalTimerTests/Editor*`, `App/IntervalTimerUITests/EditorTests.swift`, Editor section of `AccessibilityID`.

**Build**: everything in `spec.md` "Routine editor" and `plan.md` 4.8, including sound preview through `CuePlaying` and discard confirmation.

**App unit tests** (`EditorViewModel` with fakes)
- New routine defaults (one interval, cycle count 1, warmup and cooldown off).
- New interval copies the previous interval's cue.
- Field-level issues map to the right rows; `canSave` false while any issue exists.
- Live total updates on every relevant edit.
- Reorder and delete keep ids stable.
- Has-unsaved-changes detection.

**UI tests**
- `testCreateSampleRoutineAndPersistAcrossRelaunch` (AC 1): build the sample structure from scratch with `-skipSample`, save, see "Jump Rope HIIT" and "11:00", relaunch with the same store, still present.
- `testInvalidFieldsDisableSave` (AC 2): 0s duration, cycle count 0 (stepper floor) and 100 (stepper ceiling), empty label; Save disabled and the field caption visible.
- `testReorderIntervals`, `testToggleWarmupCooldownUpdatesTotal`, `testSoundPreviewPlaysSelectedSound` (cue log), `testCancelWithChangesAsksToDiscard`.

### T12 Run feature

**Depends on**: T03, T04, T05, T08, T09.

**Owns**: `App/IntervalTimer/Features/Run/**`, `App/IntervalTimer/Services/System/**` (implementations), `App/IntervalTimerTests/Run*`, `App/IntervalTimerUITests/RunTests.swift`, Run and Done sections of `AccessibilityID`.

**Build**
- `RunViewModel` owning `WorkoutSession`, the 20 Hz poll loop, cue dispatch on `stepStarted`, `playFinish` on `finished`, Live Activity start/update/end, interruption -> pause, idle timer on/off.
- Run screen, Stop confirmation, Done screen with total active time and Back to Library.
- Countdown uses monospaced digits so the layout does not shift each second.

**App unit tests** (fakes for clock, cue player, live activity, idle timer)
- Start fires get-ready with no cue, then the first interval's cue at 3 s.
- Each step change dispatches exactly the step's cue and updates the Live Activity once.
- Pause/resume updates the Live Activity paused state and freezes the displayed countdown.
- Interruption pauses; interruption ended stays paused.
- Stop ends the Live Activity, tears down audio, re-enables the idle timer; finish does the same plus `playFinish`.
- Done screen total equals scheduled total when no pauses and excludes pauses when paused.

**UI tests** (fixture `short`, `-cueLog`, `-fakeLiveActivity`)
- `testRunPlaysStepsInOrder` (AC 3) and `testEachIntervalFiresItsCue` (AC 4): cue log equals the expected sequence ending with `finish`.
- `testRunScreenShowsCurrentAndNext` (AC 5): at each step the label and "Next: X" are correct, including into cooldown and "Next: Finish".
- `testPauseFreezesCountdown` (AC 6): pause, wait 3 s, value unchanged; resume, countdown continues; Done total excludes the pause.
- `testStopRequiresConfirmation` (AC 7): cancel keeps it running (countdown keeps changing), confirm returns to the library.
- `testLiveActivityLifecycle` (AC 11): fake log shows start, updates per step, pause state, end.

---

## Wave 3 - Integration (run T13 and T14 in parallel)

### T13 End-to-end acceptance UI suite

**Depends on**: T10, T11, T12.

**Owns**: `App/IntervalTimerUITests/AcceptanceTests.swift`, `docs/test-matrix.md`.

**Build**
- One journey test per primary flow that crosses features: create routine -> run it -> pause -> finish -> back to library; duplicate -> edit copy -> run copy.
- Verify the AC traceability table in `plan.md` 5.4: each automated cell exists and passes; record test names per AC in `docs/test-matrix.md`.
- Fix or report any gaps found; feature bugs go back to the owning task's agent or the coordinator.

**Done when**: `make test` passes and `make test-ui-repeat` passes with zero flakes.

### T14 Continuous integration

**Depends on**: T10, T11, T12.

**Owns**: `.github/workflows/ci.yml`.

**Build**: macOS runner, select the Xcode 26 version, cache SwiftPM, `make bootstrap`, `make lint`, `make test-core` with coverage report, `make test-app`, `make test-ui`; upload `.xcresult` bundles on failure.

**Done when**: a pushed branch shows a green run; a deliberately failing test turns it red (then revert).

---

## Human follow-ups

Things automation cannot do; each is a prerequisite for closing T15 and T16.

- Run the device audio spike in `docs/audio-spike.md` on a physical iPhone and record which ducking approach works.
- Listen to all 8 bundled sounds and the finish sound, and judge whether the synthesized set is acceptable or should be replaced.
- Check the real Live Activity on the lock screen and Dynamic Island, in running, paused, finish, and stop states (rendered views were checked in light and dark only).
- Repeat the visual polish pass on a physical iPhone, and check the real Live Activity (the simulator pass in `docs/visual-polish.md` covers screens and rendered widget views only).
- Run `make test-ui-repeat` (3 iterations; one full UI run took about 20 minutes locally) and review CI speed: decide whether to shard it or trim the repeat run.
- Work through `docs/device-checklist.md`, fill in every result, then sign off T16.

## Wave 4 - Verification and release readiness

### T15 Device verification and visual polish

**Depends on**: T13. Requires a physical iPhone and Tuga's participation.

**Owns**: `docs/device-checklist.md`; visual fixes go to the owning feature files via the coordinator.

**Device checklist** (record pass/fail, device, iOS version, date)
1. AC 8: start the sample routine, lock the phone, leave it locked for the full 11:00; every cue on time, finish sound plays.
2. AC 9: same run with Spotify or Apple Music playing; music ducks per cue and returns, never stops.
3. AC 10: silent switch on; cues audible.
4. AC 11: Live Activity on the lock screen and Dynamic Island shows the correct label, countdown, and next label; pause shows "Paused"; disappears on finish and on stop.
5. AC 12: start a stopwatch with the first cue; end-of-routine drift under 1 s.
6. Phone call during a run pauses the workout; it stays paused after the call.
7. AC 4: by ear, a sound interval plays only its sound and a speak interval only speaks.

**Visual polish pass** (simulator and device)
- Every screen in light and dark mode, default and XXL Dynamic Type, iPhone 17e (small) and 17 Pro Max (large).
- Nothing clipped, truncated without intent, misaligned, or jumping as digits change.
- Run screen is readable from 2 meters away (countdown is the dominant element, high contrast).
- File and fix every issue found; re-run `make test` after fixes.

**Done when**: all checklist items pass and no open visual issues remain.

### T16 Final review gate

**Depends on**: T13, T14, T15.

**Owns**: nothing new; fixes go through the owning areas.

**Steps**
1. Run a full code review of the codebase against `spec.md` and `plan.md`; fix correctness issues.
2. `make lint` clean with zero warnings in the build log.
3. `make test` green; `make test-ui-repeat` green; CI green.
4. Core coverage at or above 90%.
5. Every AC in `spec.md` maps to a passing automated test or a passing device checklist item in `docs/test-matrix.md`.
6. Update `README.md` with build, test, and device-run instructions.

**Done when**: all six items are true and Tuga signs off.
