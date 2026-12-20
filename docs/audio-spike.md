# Audio spike: ducking and background cues

Status: PENDING.
This is a procedure, not a result.
No physical device run has happened yet.
Do not treat the expected results below as verified until the outcome section is filled in by whoever performs the run.

## Question

Does toggling the session options between `[.mixWithOthers]` and `[.mixWithOthers, .duckOthers]` while the session stays active duck other audio during a cue and release it afterwards, without ever stopping the other audio?
This is the primary approach in `plan.md` 4.6 and is what `AudioCueService` implements.

## Setup

1. A physical iPhone running iOS 17 or later, with Spotify or Apple Music installed and a track available.
2. Build a tiny debug harness (not shipped) that creates an `AudioCueService`, calls `prepare()`, then calls `play(.sound(.bell), label: "Spike")` every 10 seconds for at least 5 minutes, alternating with `play(.speak, label: "Spike")` on a second run.
3. Install on the device from Xcode.

## Procedure

1. Start music in the other app.
2. Start the harness.
   Confirm the first cue is audible and the music is ducked while it plays.
3. Lock the phone and flip the silent switch on.
4. Leave it for 5 minutes.
5. Repeat steps 1 to 4 with the speak cue.
6. Trigger an interruption (a phone call or Siri) during the run.
7. Call `teardown()` (a stop button in the harness).

## Expected results

| Check | Expected |
| --- | --- |
| Cue audible with silent switch on | Yes (AC 10) |
| Cue audible with the phone locked | Yes, for the full 5 minutes (AC 8) |
| Music while a cue plays | Ducked, not paused |
| Music after the cue ends | Returns to full volume within about a second (AC 9) |
| Music playback state across the run | Never stops |
| Interruption begins | `onInterruption` fires, no automatic resume |
| After `teardown()` | Music at full volume, keep-alive stopped |

## Outcome (to be filled in)

- Date and device:
- iOS version:
- Other app used:
- Primary approach (toggle options while active) result: PENDING
- Cues continued for 5 minutes locked: PENDING
- Chosen ducking approach: PENDING

## Fallback

If music stays ducked after a cue, switch to the fallback from `plan.md` 4.6.
After each cue, deactivate the session with `.notifyOthersOnDeactivation`, then reactivate it shortly after so the keep-alive continues.
Re-run the whole procedure and record which approach passed.
