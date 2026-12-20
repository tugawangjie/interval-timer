# Acceptance criteria test matrix

This file records, per acceptance criterion in `spec.md`, which automated tests cover it.
It realizes the traceability table in `plan.md` section 5.4 with the real test names.
Core tests are Swift Testing in `Packages/IntervalCore/Tests/IntervalCoreTests`.
App tests are Swift Testing in `App/IntervalTimerTests`.
UI tests are XCTest in `App/IntervalTimerUITests`.
Criteria marked "Device" are verified by a human with `docs/device-checklist.md`.

| AC | Core unit | App unit | UI test | Device |
| --- | --- | --- | --- | --- |
| 1 Create and persist sample | `DomainTests` "Sample routine totals 660 seconds (AC 1)"; `PersistenceTests` round trip and sample seeding | `EditorViewModelTests` "AC 1: the live total follows every relevant edit" | `EditorTests.test_createSampleRoutineAndPersistAcrossRelaunch`; `LibraryTests.testFirstLaunchShowsSampleRoutine` | |
| 2 Editor validation | `DomainTests` boundary tables for every limit | `EditorViewModelTests` "AC 2" tests (field issues, cycle count 0 and 100) | `EditorTests.test_invalidFields_disableSave`; `EditorTests.test_cycleCountStepper_stopsAtLimits` | |
| 3 Interval order | `ScheduleTests` order and offsets | `RunViewModelTests` "Each step fires exactly its own cue ... (AC 3, 4)" | `RunTests.test_run_playsStepsInOrderAndShowsDone`; `AcceptanceTests.test_duplicateRoutine_editCopy_runCopy` | |
| 4 Correct cue | `ScheduleTests` step cue mapping | `AudioCueServiceTests` sound-only and speak-only cues; `RunViewModelTests` cue tests | `RunTests.test_run_playsStepsInOrderAndShowsDone` (cue log, sound and speak) | Listen once |
| 5 Run screen labels | `ScheduleTests` next label cases; `EngineWorkoutSessionNextLabelTests` (real schedule of the sample routine through `WorkoutSession`) | `RunViewModelTests` "The next label crosses cycle boundaries and ends with Finish (AC 5)" | `RunTests.test_run_showsMatchingLabelAndNextAtEveryPausedSample`; `AcceptanceTests.test_createRoutine_runWithPause_finishAndReturnToLibrary` | |
| 6 Pause and resume | `EngineWorkoutSessionTests` pause math and active time | `RunViewModelTests` pause, resume, Done total tests | `RunTests.test_pause_freezesCountdownAndDoneTotalExcludesPause`; `AcceptanceTests.test_createRoutine_runWithPause_finishAndReturnToLibrary` | |
| 7 Stop confirmation | | `RunViewModelTests` stop confirmation tests | `RunTests.test_stop_cancelKeepsTimerRunning`; `RunTests.test_stop_confirmReturnsToLibrary` | |
| 8 Locked phone | | `AudioCueServiceTests` "Info.plist declares the audio background mode (AC 8)" | | Required |
| 9 Ducking over music | | `AudioCueServiceTests` duck, play, restore sequence | | Required |
| 10 Silent switch | | `AudioCueServiceTests` "prepare sets playback with mixWithOthers ..." | | Required |
| 11 Live Activity | `ContractsTests` attributes encoding | `LiveActivityTests`; `RunViewModelTests` Live Activity tests | `RunTests.test_liveActivity_logsStartUpdatesPauseAndEnd` | Required |
| 12 Drift under 1 s | `EngineWorkoutSessionTests` "Every step start is seen within 90 ms of schedule while polling at 20 Hz with jitter (AC 12)" | | | Stopwatch |

## Additional UI tests not tied to one criterion

| Behavior | Test |
| --- | --- |
| Empty state | `LibraryTests.testEmptyStateWhenNoRoutines` |
| Duplicate | `LibraryTests.testDuplicateRoutine` |
| Delete confirmation | `LibraryTests.testDeleteRequiresConfirmation`, `LibraryTests.testDeletedSampleStaysDeletedAfterRelaunch` |
| Detail sheet | `LibraryTests.testTappingRowOpensDetailWithStartAndEdit`, `LibraryTests.testDetailSheetStartIsHittableAtLargestTextSize` |
| Reorder intervals | `EditorTests.test_reorderIntervals_changesOrder` |
| Toggle warmup and cooldown | `EditorTests.test_toggleWarmupAndCooldown_updatesTotal` |
| Sound preview | `EditorTests.test_soundPreview_playsSelectedSound` |
| Discard unsaved changes | `EditorTests.test_cancelWithChanges_asksToDiscard`, `EditorTests.test_cancelWithoutChanges_closesWithoutAsking` |
| Done screen back to library | `RunTests.test_doneBack_returnsToLibrary` |
| Create, run with pause, finish, back to library | `AcceptanceTests.test_createRoutine_runWithPause_finishAndReturnToLibrary` |
| Duplicate, edit the copy, run the copy | `AcceptanceTests.test_duplicateRoutine_editCopy_runCopy` |

## Notes

- The UI test names differ from the placeholders in `plan.md` section 5.4; this file is the source of truth.
- Library row totals read "Total 11:00" because the row's VoiceOver label includes the prefix.
