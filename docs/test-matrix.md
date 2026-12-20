# Acceptance criteria test matrix

This file records, per acceptance criterion in `spec.md`, which automated tests cover it.
It realizes the traceability table in `plan.md` section 5.4 with the real test names.
Core tests are Swift Testing in `Packages/IntervalCore/Tests/IntervalCoreTests`.
App tests are Swift Testing in `App/IntervalTimerTests`.
UI tests are XCTest in `App/IntervalTimerUITests`.
Criteria with a PENDING device item are verified by a human with `docs/device-checklist.md`.
A PENDING cell means the automated layers cover what a simulator can prove and the rest needs a physical iPhone.
No device item has been run; this file never records a device result, the checklist tables do.

| AC | Core unit | App unit | UI test | Device |
| --- | --- | --- | --- | --- |
| 1 Create and persist sample | `DomainTests` "Sample routine totals 660 seconds (AC 1)"; `PersistenceTests` round trip and sample seeding | `EditorViewModelTests` "AC 1: the live total follows every relevant edit" | `EditorTests.test_createSampleRoutineAndPersistAcrossRelaunch`; `LibraryTests.testFirstLaunchShowsSampleRoutine`; `MultiCycleTests.test_createSecondCycleThroughTheUI_totalsAndPersists` (a second cycle built in the editor, total and "2 cycles" persist across relaunch) | |
| 2 Editor validation | `DomainTests` boundary tables for every limit | `EditorViewModelTests` "AC 2" tests (field issues, repeat count 0 and 100, per-cycle issue mapping) | `EditorTests.test_invalidFields_disableSave`; `EditorTests.test_cycleCountStepper_stopsAtLimits` | |
| 3 Interval order | `ScheduleTests` order and offsets | `RunViewModelTests` "Each step fires exactly its own cue ... (AC 3, 4)" | `RunTests.test_run_playsStepsInOrderAndShowsDone`; `AcceptanceTests.test_duplicateRoutine_editCopy_runCopy`; `MultiCycleTests.test_run_playsEveryRoundOfEachCycleInOrder` (A1 A2 A1 A2 B1 across two cycles) | |
| 4 Correct cue | `ScheduleTests` step cue mapping | `AudioCueServiceTests` sound-only and speak-only cues; `RunViewModelTests` cue tests | `RunTests.test_run_playsStepsInOrderAndShowsDone` (cue log, sound and speak) | PENDING device checklist item 7 (by ear) |
| 5 Run screen labels | `ScheduleTests` next label cases; `EngineWorkoutSessionNextLabelTests` (real schedule of the sample routine through `WorkoutSession`) | `RunViewModelTests` "The next label crosses cycle boundaries and ends with Finish (AC 5)" | `RunTests.test_run_showsMatchingLabelAndNextAtEveryPausedSample`; `AcceptanceTests.test_createRoutine_runWithPause_finishAndReturnToLibrary` | |
| 6 Pause and resume | `EngineWorkoutSessionTests` pause math and active time | `RunViewModelTests` pause, resume, Done total tests | `RunTests.test_pause_freezesCountdownAndDoneTotalExcludesPause`; `AcceptanceTests.test_createRoutine_runWithPause_finishAndReturnToLibrary` | |
| 7 Stop confirmation | | `RunViewModelTests` stop confirmation tests | `RunTests.test_stop_cancelKeepsTimerRunning`; `RunTests.test_stop_confirmReturnsToLibrary` | |
| 8 Locked phone | | `AudioCueServiceTests` "Info.plist declares the audio background mode (AC 8)" | | PENDING device checklist item 1 |
| 9 Ducking over music | | `AudioCueServiceTests` duck, play, restore sequence | | PENDING device checklist item 2 (and the audio spike) |
| 10 Silent switch | | `AudioCueServiceTests` "prepare sets playback with mixWithOthers ..." | | PENDING device checklist item 3 |
| 11 Live Activity | `ContractsTests` attributes encoding | `LiveActivityTests`; `RunViewModelTests` Live Activity tests | `RunTests.test_liveActivity_logsStartUpdatesPauseAndEnd` | PENDING device checklist item 4 |
| 12 Drift under 1 s | `EngineWorkoutSessionTests` "Every step start is seen within 90 ms of schedule while polling at 20 Hz with jitter (AC 12)" | | | PENDING device checklist item 5 (stopwatch) |

## Additional UI tests not tied to one criterion

| Behavior | Test |
| --- | --- |
| Empty state | `LibraryTests.testEmptyStateWhenNoRoutines` |
| Duplicate | `LibraryTests.testDuplicateRoutine` |
| Delete confirmation | `LibraryTests.testDeleteRequiresConfirmation`, `LibraryTests.testDeletedSampleStaysDeletedAfterRelaunch` |
| Detail sheet | `LibraryTests.testTappingRowOpensDetailWithStartAndEdit`, `LibraryTests.testDetailSheetStartIsHittableAtLargestTextSize` |
| Multiple cycles: library row total and "2 cycles" line | `MultiCycleTests.test_libraryRow_showsTotalAndCycleCount` |
| Multiple cycles: editor derived captions and total | `MultiCycleTests.test_editor_showsEveryCycleWithDerivedTimes` |
| Multiple cycles: repeat and delete cycle update the total | `MultiCycleTests.test_editor_repeatAndDeleteCycleUpdateTheTotal` |
| Multiple cycles: add, remove, move, duplicate, limits, validation, totals | `EditorViewModelTests` "Multiple cycles" tests |
| Reorder intervals | `EditorTests.test_reorderIntervals_changesOrder` |
| Toggle warmup and cooldown | `EditorTests.test_toggleWarmupAndCooldown_updatesTotal` |
| Sound preview | `EditorTests.test_soundPreview_playsSelectedSound` |
| Discard unsaved changes | `EditorTests.test_cancelWithChanges_asksToDiscard`, `EditorTests.test_cancelWithoutChanges_closesWithoutAsking` |
| Done screen back to library | `RunTests.test_doneBack_returnsToLibrary` |
| Create, run with pause, finish, back to library | `AcceptanceTests.test_createRoutine_runWithPause_finishAndReturnToLibrary` |
| Duplicate, edit the copy, run the copy | `AcceptanceTests.test_duplicateRoutine_editCopy_runCopy` |

## Status

AC 1, 2, 3, 5, 6 and 7 map to passing automated tests only.
AC 4, 8, 9, 10, 11 and 12 have passing automated tests for the parts a simulator can prove, plus one PENDING device item each.
The device-checklist items not tied to an AC (phone call pauses the run) are PENDING too.

## Notes

- The UI test names differ from the placeholders in `plan.md` section 5.4; this file is the source of truth.
- Library row totals read "Total 11:00" because the row's VoiceOver label includes the prefix.
