# Device verification checklist

This is the manual pass for behavior that the simulator and the automated suites cannot prove.
It covers task T15 in `tasks.md`, and the "Device" column of `docs/test-matrix.md`.
Fill in the result tables by hand; every result is blank until a person has run the step on a physical iPhone.
Do not mark an acceptance criterion as verified from anywhere else.

Before the checklist, run the audio spike in `docs/audio-spike.md` and record its outcome there.
Its result decides whether the ducking approach in `plan.md` section 4.6 holds, and items 2 and 3 below depend on it.

## Setup

1. A physical iPhone running iOS 17 or later (a Dynamic Island model is needed for the Dynamic Island checks).
2. Spotify or Apple Music installed, with a track ready to play.
3. A stopwatch (a second phone or a watch).
4. Live Activities enabled for the app in Settings.
5. Build and install from Xcode, see "Running on a device" in `README.md`.
6. Use the sample routine "Jump Rope HIIT" (11:00 total) unless an item says otherwise.
7. Before each run, force-quit the app and make sure Low Power Mode and Do Not Disturb are in the state you want to test.

How to record a result:

- Result: `pass` or `fail`.
- Device: model, for example "iPhone 16 Pro".
- iOS: full version, for example "26.1".
- Date: `YYYY-MM-DD`.
- Notes: anything unexpected, with the time into the run.

## Checklist

### 1. AC 8: locked phone for the whole routine

Procedure:

1. Start the sample routine.
2. Note which cues you expect: speak "Warmup", then Fast skip bell and Rest chime alternating, speak "Cooldown", then the finish sound.
3. Lock the phone within the 3-second get-ready countdown and leave it locked for the full 11:00.
4. Listen to every cue.
5. Unlock after the finish sound and confirm the Done screen shows.

Pass when every cue is heard within 250 ms of its scheduled time and the finish sound plays.

| Result | Device | iOS | Date | Notes |
| --- | --- | --- | --- | --- |
| | | | | |

### 2. AC 9: ducking over music

Procedure:

1. Start music in Spotify or Apple Music at a clearly audible volume.
2. Start the sample routine and lock the phone.
3. Listen across at least 6 cues, including one speak cue and the finish sound.
4. Watch the music app after the run.

Pass when the music volume dips during each cue, returns to full volume after it, and the music never pauses or stops.

| Result | Device | iOS | Date | Music app | Notes |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

### 3. AC 10: silent switch on

Procedure:

1. Flip the ring/silent switch to silent.
2. Start the sample routine, with the phone locked and then unlocked, for at least 3 cues including a speak cue.

Pass when every cue is audible.

| Result | Device | iOS | Date | Notes |
| --- | --- | --- | --- | --- |
| | | | | |

### 4. AC 11: Live Activity

Procedure:

1. Start the sample routine and lock the phone.
2. Check the lock screen card: the label, the counting-down timer, and the "Next" label match the run screen.
3. On a Dynamic Island model, leave the app and check the compact, minimal, and expanded presentations.
4. Pause from the app, lock again, and check the card shows "Paused" with a frozen time.
5. Resume and check the timer counts down from the frozen value.
6. Let the routine finish and check the card disappears.
7. Start another run, tap Stop, confirm, and check the card disappears.

Pass when every step above matches.
Record each sub-check separately.

| Sub-check | Result | Device | iOS | Date | Notes |
| --- | --- | --- | --- | --- | --- |
| Lock screen label, timer, next label | | | | | |
| Dynamic Island compact | | | | | |
| Dynamic Island minimal | | | | | |
| Dynamic Island expanded | | | | | |
| Paused shows "Paused" and frozen time | | | | | |
| Resume continues the timer | | | | | |
| Disappears on finish | | | | | |
| Disappears on stop | | | | | |

### 5. AC 12: drift under 1 second

Procedure:

1. Get the stopwatch ready.
2. Start the sample routine and start the stopwatch at the first cue (the spoken "Warmup", which is the end of get-ready).
3. Lock the phone and leave it for the full routine.
4. Stop the stopwatch at the start of the finish sound.
5. Compute drift as the stopwatch time minus 11:00.

Pass when the absolute drift is under 1 second.

| Result | Device | iOS | Date | Stopwatch time | Drift (s) |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

### 6. Phone call or Siri interruption

Procedure:

1. Start the sample routine.
2. During a Fast skip interval, trigger an interruption: call the phone, or invoke Siri.
3. Check the workout pauses, the run screen shows the paused state, and the Live Activity shows "Paused".
4. End the call or dismiss Siri.
5. Check the workout stays paused and does not resume by itself.
6. Lock the phone, wait 30 seconds, unlock, and tap Resume.
7. Check the countdown continues from the frozen time and the next cue plays on time, also with the phone locked again.

Pass when the workout pauses on interruption, stays paused after it, and resumes cleanly with cues still audible when locked.

| Result | Device | iOS | Date | Interruption type | Notes |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

### 7. AC 4: right cue per interval, by ear

Procedure:

1. Create a routine with one sound interval and one speak interval, 10 seconds each, 3 cycles.
2. Run it and listen to each interval start.

Pass when a sound interval plays only its sound and never speaks, and a speak interval only speaks its label and plays no sound.

| Result | Device | iOS | Date | Notes |
| --- | --- | --- | --- | --- |
| | | | | |

### 8. Listen to every bundled sound

Procedure:

1. In the editor, open the cue picker and tap each of the 8 sounds in turn.
2. Run any routine to the end to hear the finish sound.

Pass when each sound is clearly distinct, not clipped, not painfully loud, and the finish sound is recognizably different from the 8.

| Sound | Result | Notes |
| --- | --- | --- |
| bell | | |
| boxing bell | | |
| beep | | |
| double beep | | |
| whistle | | |
| gong | | |
| chime | | |
| clap | | |
| finish | | |

### 9. Long suspension and relaunch

Procedure:

1. Start a routine and lock the phone for the first 2 minutes, then unlock and check the run screen is on the right interval.
2. Start another run and switch to another app for 1 minute, then return.
3. Start a run and force-quit it from the app switcher, then relaunch.
4. Check the lock screen has no leftover Live Activity after the force-quit.

Pass when the run screen is always correct on return, and no stale cue plays in a burst.
Record any leftover Live Activity as a finding.

| Result | Device | iOS | Date | Notes |
| --- | --- | --- | --- | --- |
| | | | | |

## Visual polish pass

Use the simulator first, then repeat the spot checks on the device.
For each screen, record `ok` or a short issue description in the cell.

Screens: library (with routines and empty), routine detail sheet, editor (all sections, cue picker, duration picker), run, paused run, Done, stop confirmation.

Configurations:

- Light and dark mode.
- Default Dynamic Type and XXL (and the accessibility sizes if time allows).
- iPhone 17e (small) and iPhone 17 Pro Max (large).

Checks for every screen and configuration:

- Nothing is clipped, or truncated without intent.
- Everything is aligned, with consistent spacing and safe-area handling.
- Digits changing in the countdown do not shift the layout.
- Contrast is sufficient in both modes.
- Tap targets are at least 44 pt.
- VoiceOver reads sensible labels and every control is reachable.

Run screen specifically:

- The countdown is the dominant element and is readable from 2 meters away.
- The paused state is obvious without reading small text.

| Screen | Light, default, small | Light, XXL, small | Dark, default, large | Dark, XXL, large |
| --- | --- | --- | --- | --- |
| Library with routines | | | | |
| Library empty | | | | |
| Routine detail sheet | | | | |
| Editor top | | | | |
| Editor cycle and cooldown | | | | |
| Cue picker | | | | |
| Run | | | | |
| Run paused | | | | |
| Stop confirmation | | | | |
| Done | | | | |

Live Activity visuals:

| Surface | Light | Dark | Notes |
| --- | --- | --- | --- |
| Lock screen card, running | | | |
| Lock screen card, paused | | | |
| Dynamic Island compact | | | |
| Dynamic Island expanded | | | |
| Dynamic Island minimal | | | |

File each issue found, fix it in the owning feature files, and re-run `make test` after fixes.

## Sign-off

- All checklist items pass:
- No open visual issues:
- Signed off by, date:
