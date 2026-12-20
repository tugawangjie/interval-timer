You are implementing an interval timer for an iOS mobile application.

Use the following specification as your single source of truth for feature behavior.

Identify unspecified behavior and request clarification when it affects the feature's functionality or scope.

Items marked *(default)* were chosen without explicit product input and may be revised.

## OVERVIEW

Allow a user to create, save, and run interval timer routines on their iPhone.
The primary use case is jump rope interval workouts where the phone is locked, in a pocket or on the floor, and music may be playing.
Version 1 is intentionally simple.

## TECH CONSTRAINTS

- SwiftUI, SwiftData for persistence, iOS 17.0 minimum, iPhone only, portrait only *(default)*.
- ActivityKit for the Live Activity, AVFoundation for audio and speech.
- No third-party dependencies.

## DOMAIN MODEL

- **Routine**: name, optional warmup interval, ordered list of cycles (1 to 10), optional cooldown interval.
- **Cycle** *(owner-requested addition, see ADR 0002)*: optional name, ordered list of intervals (1 to 20), repeat count (1 to 99).
  A cycle's duration is derived: the sum of its interval durations times its repeat count.
  "Five minutes of a one-minute cycle" is a repeat count of 5.
- **Interval**: label (1-30 characters), duration, cue.
- **Cue**: exactly one of:
  - a built-in sound from the bundled library, or
  - a spoken announcement (text-to-speech of the interval label).
- Limits *(default)*: duration 1s to 59:59, repeat count 1 to 99 per cycle, up to 20 intervals per cycle, up to 10 cycles per routine *(cycle limit is owner-requested, ADR 0002)*.
- Execution order: warmup (once), then each cycle in order with its own repeat count (all rounds of one cycle before the next cycle starts), then cooldown (once).
  A routine with one cycle behaves exactly as routines did before multiple cycles existed.

## ROUTINE LIBRARY

- The home screen lists saved routines with name and total duration.
- The user can create, edit, duplicate, and delete routines.
  Delete requires confirmation.
- Routines persist across app launches.
- When no routines exist, an empty state prompts the user to create one.
- The app ships with one sample routine *(default)*: "Jump Rope HIIT" with warmup 2:00, 8 x [Fast skip 0:40, Rest 0:20], cooldown 1:00.

## ROUTINE EDITOR (CONFIGURE STAGE)

- Edit the routine name.
- Toggle warmup and cooldown on or off.
  When on, set label, duration, and cue.
- Add, remove, and reorder (drag) cycle intervals.
  Edit label, duration, and cue per interval.
- Set the repeat count of a cycle with a stepper.
- Add, remove, and reorder cycles, and optionally name them *(owner-requested, ADR 0002)*.
  Each cycle shows its derived duration.
- Show the live total duration.
- Cue picker: choose "Sound" (pick from the library, tap to preview) or "Speak label".
- New intervals default to the cue of the previous interval *(default)*.
- The editor shows the full structure (warmup, cycle blocks, cooldown).
  This structure is not shown during a run.
- Save is disabled while any field is invalid, and invalid fields are highlighted.

## SOUND LIBRARY

- 8 bundled sounds, each under 2 seconds *(default set: bell, boxing bell, beep, double beep, whistle, gong, chime, clap)*.
- Completing the whole routine plays a distinct finish sound *(default)*.

## RUNNING A WORKOUT

- Starting a routine shows a 3-second "Get ready" countdown before the first interval *(default)*.
- The run screen shows only:
  - the current interval label,
  - a large remaining-time countdown (mm:ss) for the current interval,
  - the label of the next interval ("Next: Rest"), or "Next: Finish" during the final interval.
- At the start of each interval, including the first, that interval's cue fires.
- Controls are **Pause/Resume** and **Stop**.
  - Pause freezes the countdown.
    Resume continues from the exact remaining time.
  - Stop asks for confirmation, then returns to the library.
- The screen stays awake while the run screen is in the foreground *(default)*.
- On completion, the finish sound plays and a "Done" screen shows total workout time with a button back to the library.

## AUDIO AND BACKGROUND BEHAVIOR

- The timer and cues keep working when the screen is locked or the app is backgrounded.
- Cues play with the silent switch on.
- Cues mix with other audio such as Spotify or Apple Music.
  Other audio is ducked while a cue plays and restored afterward, and is never stopped.
- Timing is derived from wall-clock timestamps, not tick counting, so backgrounding and pausing cannot desync it.
- If audio is interrupted (phone call, Siri), the workout auto-pauses and the user resumes manually *(default)*.

## LOCK SCREEN / LIVE ACTIVITY

- While running, a Live Activity on the lock screen and Dynamic Island shows the current label, countdown, and next label.
- The Live Activity countdown uses the system timer style so it updates without waking the app.
- When paused, the Live Activity shows "Paused" with the frozen remaining time.
- The Live Activity ends when the workout finishes or is stopped.

## OUT OF SCOPE (V1)

- iCloud sync
- Apple Watch app
- Workout history and Apple Health
- Countdown beeps before interval changes
- Haptics
- Custom sound import
- Skip and previous-interval controls
- iPad and landscape layouts

## ACCEPTANCE CRITERIA

1. Building the sample routine in the editor and saving it shows "Jump Rope HIIT" with total 11:00 in the library, and it survives an app force-quit.
2. The editor rejects a duration of 0s, a cycle count of 0 or 100, and an empty label, and Save stays disabled.
3. Running a routine plays intervals in order: warmup once, each cycle's intervals as many times as its repeat count in cycle order, cooldown once, then the Done screen.
4. Each interval's cue fires at its start: a sound interval plays only its sound, and a speak interval speaks only its label.
5. The run screen shows the correct current label, mm:ss countdown, and next label at every point, including across cycle boundaries and into cooldown.
6. Pausing for 30s and resuming continues from the same remaining time, and total workout time on the Done screen excludes the pause.
7. Tapping Stop shows a confirmation, and cancelling it keeps the timer running uninterrupted.
8. With the phone locked for an entire 11:00 routine, every cue is heard within 250ms of its scheduled time and the finish sound plays.
9. With Spotify playing, cues are audible, music volume dips during each cue and returns afterward, and music never stops.
10. With the silent switch on, cues are still audible.
11. The Live Activity shows the correct label, countdown, and next label on the lock screen and Dynamic Island, reflects pause, and disappears on finish or stop.
12. End-of-routine drift versus a reference stopwatch is under 1s over the 11:00 routine.
