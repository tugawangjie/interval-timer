# Visual polish pass (T15, simulator part)

This records the simulator half of the T15 visual polish pass.
The device half is in `docs/device-checklist.md` and has not been run.
Nothing here counts as a device result.

## How it was done

Simulator: iOS 26.4.1, a private clone named it-polish (iPhone 17 Pro), plus the stock iPhone 17e (small) and iPhone 17 Pro Max (large), one at a time.
Appearance was set with `xcrun simctl ui <udid> appearance light|dark`.
Dynamic Type was set with `xcrun simctl ui <udid> content_size large` (default) and `accessibility-extra-extra-large`.
`simctl` cannot tap, so a throwaway XCUITest drove the app through every screen with the standard launch hooks and saved a screenshot per screen.
That capture test was not committed, because it adds minutes to the UI suite and asserts nothing.
Each screenshot was then opened and looked at.
The shared simulators were put back to light appearance and default text size afterwards.

The Live Activity views were rendered from a throwaway unit test that compiled the widget view files into the test target and drew them with `ImageRenderer`.
Island shapes (compact, minimal, expanded) were approximated with a black rounded rectangle, so they show content layout and truncation, not the real Island geometry.
The rendered countdown is a single frame of the timer text, so ticking was not observed.

## Coverage

Legend: checked means a screenshot was reviewed and nothing was wrong (or the issue is listed below and fixed).

| Device | Appearance | Text size | Screens |
| --- | --- | --- | --- |
| iPhone 17 Pro | light | default | all 13 |
| iPhone 17 Pro | light | AX XXL | all 13 |
| iPhone 17 Pro | dark | default | all 13 |
| iPhone 17 Pro | dark | AX XXL | library, detail, editor, cue picker, run get-ready and running (paused, stop, done did not capture because the throwaway test lost a timing race; they were checked in dark default and in light AX XXL) |
| iPhone 17e | light | default | all 13 |
| iPhone 17e | dark | AX XXL | all 13 before the editor fix; after the fix only the editor invalid-interval, editor middle and run-running screens were re-captured (the second pass lost the timing race at the stop step) |
| iPhone 17 Pro Max | light | AX XXL | all 13 |
| iPhone 17 Pro Max | dark | default | all 13 |

The 13 screens: library empty, library populated, routine detail sheet, editor top, editor middle sections (three scroll positions), editor invalid name, editor invalid interval (red captions), cue picker, run get-ready, run running, run paused, stop confirmation, done.

Combinations not run: iPhone 17e light AX XXL and dark default, iPhone 17 Pro Max light default and dark AX XXL.
The layout code does not branch on device or appearance, so these are expected to match their neighbours, but they were not looked at.

## Live Activity

| View | Light | Dark | Default text | AX3 text |
| --- | --- | --- | --- | --- |
| Lock screen, running | checked | checked | checked | checked (label truncates, see below) |
| Lock screen, paused | checked | checked | checked | checked |
| Compact, running and paused | checked | checked | n/a | n/a |
| Minimal, running and paused | checked | checked | n/a | n/a |
| Expanded, running and paused | checked | checked | n/a | n/a |

Long labels were also rendered: "Very long interval label here" truncates with an ellipsis on the compact leading view, the lock screen at AX3, and nothing clips on expanded.
Not checked: the real Live Activity on a lock screen or Dynamic Island, the live ticking of the countdown, the finish and stop states, and the remove-on-finish behavior.
The simulator cannot show a real Dynamic Island for a third-party activity here, so all of that stays on device checklist item 4.

## Issues found and fixed

1. Run screen, paused: the countdown dropped to 45% opacity (about 3.3:1 on white) and the "Paused" and "Next" lines used secondary gray (about 3.5:1).
   That is weak for a screen meant to be read from 2 meters.
   Fixed in `RunView.swift`: the paused countdown is 60% opacity, and "Paused" and "Next" use a darker supporting color (primary at 72%).
   "Total time" on the Done screen got the same color in `RunDoneView.swift`.
2. Editor, interval row at AX XXL on iPhone 17e: the cue summary wrapped mid-word ("Whis-tle").
   Fixed in `IntervalEditorRow.swift`: the row falls back to a stacked layout (summary under the title) when the single line does not fit.
   Verified on the 17e at AX XXL dark after the fix.

Each fix is its own commit.
Neither has a dedicated automated test: both are pure presentation (a color and a layout fallback) that the existing UI suite exercises but cannot assert on.

## Checked and fine

- Countdown is the dominant element on Run at every size and in both appearances; label above it and Next below it keep a fixed position.
- No layout jump between running and paused: the "Paused" line reserves its space and only fades in.
- Pause and Stop buttons stay on screen at AX XXL on all three devices.
- Empty state, library row (wraps to two lines at AX XXL on the 17e instead of truncating), detail sheet, Done screen: no clipping.
- Red validation captions show for the name and for interval label and duration, with the min and sec labels turning red, in light and dark.
- Cue picker rows, checkmark, and segmented control render correctly.
- Stop confirmation alert text and both buttons are fully visible at default size on all devices and at AX XXL on the 17 Pro, 17e and 17 Pro Max.

## Observed, not changed

- The duration wheels and the Sound / Speak label segmented control do not grow with Dynamic Type at AX XXL (a system control limitation), while the "min" and "sec" labels do.
  The wheels stay usable but look small next to the large text.
  A custom picker would fix this; that is a design change, not a polish fix.
- The trailing edge of the Cue row in cycle intervals sits left of the one in warmup and cooldown, because cycle rows reserve room for the reorder handle.
  This is how SwiftUI lays out rows in edit mode.
- On the lock screen at AX3 the interval label truncates to one line by design (`lineLimit(1)`), because the activity height is capped.
- Toolbar buttons (Cancel, Save, Close) do not scale with Dynamic Type; this is system behavior.

## Not checked

- Everything that needs a physical iPhone: real Live Activity and Dynamic Island, lock-screen behavior, sunlight legibility, and the 2 meter readability claim (judged only by size and contrast in screenshots).
- Legibility with Reduce Motion, Increase Contrast, Bold Text, and Smart Invert.
- Landscape (the app is portrait only).
- VoiceOver output.

## Multiple cycles editor pass

This pass looked at the editor, library row, and detail sheet after the multiple cycles UI landed.
Fixture: `twocycle` (named cycle 1 with two intervals, repeat 2; unnamed cycle 2 with one interval).
Captured with a throwaway XCUITest (not committed) on a private iPhone 17 Pro and iPhone 17e, each in light default, light AX XXL, dark default and dark AX XXL.
Screens per combination: library, detail sheet, editor top, three scroll positions, cycle overflow menu, delete-cycle confirmation, and an invalid state (31 character cycle name plus empty interval label).
The light runs were captured before the fix below; the dark runs and the 17e dark runs were captured after it.
Light AX XXL was not re-captured after the fix, and the layout code does not branch on appearance.

Found and fixed:

1. Repeat stepper at AX XXL: the label broke mid-word ("Re-peat") and the value wrapped to three lines beside the stepper.
   At accessibility text sizes the label and value now take a full-width line and the stepper sits under it.
   This row was already like that for the single cycle, so the fix also covers older routines.
2. The editor now dismisses the keyboard when the form is scrolled, because the extra name row pushed the second interval row under the keyboard.

Checked and fine: cycle headers (name or "Cycle N") with the overflow menu, derived captions ("Repeats 2 times, 0:04 each, 0:08 total", "Runs once, 0:01") wrap to three lines at AX XXL without clipping, Add cycle and Add interval buttons, the delete-cycle confirmation (a popover on iPhone, so it has no visible Cancel; tapping outside cancels), red captions for the cycle name and interval label, and the library row and detail sheet "2 cycles" line (stacked under the name at AX XXL).

Observed, not changed: the system overflow menu at AX XXL on the 17e is taller than the space below the header, so its last item sits partly behind the pinned total bar until it scrolls.
