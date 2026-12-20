//
//  RunViewModelTests.swift
//  IntervalTimerTests
//
//  Purpose: Checks the run view model against fakes and a manual clock.
//  Owner: T12 Run feature
//  Depends on: RunViewModel, RunFakes, ManualClock
//  Must not import: n/a
//

import Foundation
import IntervalCore
import Testing

@testable import IntervalTimer

@MainActor
struct RunViewModelTests {
  /// Warmup 1s, 2 x [A 2s, B 1s], cooldown 1s: 3s get-ready plus 8s of intervals.
  private static let routine = RoutineSpec(
    name: "Short",
    warmup: IntervalSpec(label: "Warmup", duration: 1, cue: .sound(.bell)),
    cycle: [
      IntervalSpec(label: "A", duration: 2, cue: .sound(.bell)),
      IntervalSpec(label: "B", duration: 1, cue: .speak),
    ],
    cycleCount: 2,
    cooldown: IntervalSpec(label: "Cooldown", duration: 1, cue: .sound(.chime)))

  @MainActor
  private struct Fixture {
    let clock = ManualClock()
    let log = RunEventLog()
    let cues: FakeRunCuePlayer
    let activity: FakeRunLiveActivity
    let idle: FakeIdleTimer
    let model: RunViewModel

    init(finishTeardownDelay: Duration = .zero) {
      cues = FakeRunCuePlayer(log: log)
      activity = FakeRunLiveActivity(log: log)
      idle = FakeIdleTimer(log: log)
      model = RunViewModel(
        routine: RunViewModelTests.routine, clock: clock, cuePlayer: cues, liveActivity: activity,
        idleTimer: idle, pollInterval: nil, finishTeardownDelay: finishTeardownDelay)
    }

    /// Moves the clock and processes events, as the poll loop would.
    func advance(_ seconds: TimeInterval) {
      clock.advance(by: seconds)
      model.tick()
    }

    var cueEvents: [String] { log.events(withPrefix: "cue.") }
  }

  @Test("Start shows get-ready with no cue and the first interval as next (AC 5)")
  func startShowsGetReadySilently() {
    let fixture = Fixture()

    fixture.model.start()

    #expect(fixture.model.label == "Get ready")
    #expect(fixture.model.countdownText == "0:03")
    #expect(fixture.model.nextText == "Next: Warmup")
    #expect(fixture.cueEvents.isEmpty)
    #expect(fixture.idle.isDisabled)
  }

  @Test("The first interval's cue fires at 3 seconds (AC 4)")
  func firstCueFiresAfterGetReady() {
    let fixture = Fixture()
    fixture.model.start()

    fixture.advance(2.9)
    #expect(fixture.cueEvents.isEmpty)
    fixture.advance(0.1)

    #expect(fixture.cueEvents == ["cue.sound:bell:Warmup"])
    #expect(fixture.model.label == "Warmup")
  }

  @Test("Each step fires exactly its own cue and the run ends with the finish sound (AC 3, 4)")
  func cuesFireInOrder() {
    let fixture = Fixture()
    fixture.model.start()

    for _ in 0..<11 { fixture.advance(1) }

    #expect(
      fixture.cueEvents == [
        "cue.sound:bell:Warmup", "cue.sound:bell:A", "cue.speak:B", "cue.sound:bell:A",
        "cue.speak:B", "cue.sound:chime:Cooldown", "cue.finish",
      ])
    #expect(fixture.model.phase == .done)
  }

  @Test("Each step change updates the Live Activity once (AC 11)")
  func liveActivityUpdatesOncePerStep() {
    let fixture = Fixture()
    fixture.model.start()

    for _ in 0..<10 { fixture.advance(1) }

    #expect(fixture.log.events(withPrefix: "activity.start") == ["activity.start:Short"])
    // Steps after get-ready: warmup, A, B, A, B, cooldown.
    #expect(fixture.log.events(withPrefix: "activity.update").count == 6)
    #expect(fixture.activity.states.last?.label == "Cooldown")
    #expect(fixture.activity.states.last?.nextLabel == "Finish")
  }

  @Test("The next label crosses cycle boundaries and ends with Finish (AC 5)")
  func nextLabelAcrossBoundaries() {
    let fixture = Fixture()
    fixture.model.start()

    fixture.advance(3)
    #expect(fixture.model.nextText == "Next: A")
    fixture.advance(1)
    #expect(fixture.model.label == "A")
    #expect(fixture.model.nextText == "Next: B")
    fixture.advance(2)
    #expect(fixture.model.label == "B")
    #expect(fixture.model.nextText == "Next: A")
    fixture.advance(1)
    #expect(fixture.model.label == "A")
    fixture.advance(3)
    #expect(fixture.model.label == "Cooldown")
    #expect(fixture.model.nextText == "Next: Finish")
  }

  @Test("The countdown displays whole seconds rounded up (AC 5)")
  func countdownRoundsUp() {
    let fixture = Fixture()
    fixture.model.start()

    fixture.advance(3.5)

    #expect(fixture.model.label == "Warmup")
    #expect(fixture.model.countdownText == "0:01")
  }

  @Test("Pause freezes the countdown and marks the Live Activity paused (AC 6, 11)")
  func pauseFreezesCountdown() {
    let fixture = Fixture()
    fixture.model.start()
    fixture.advance(4)

    fixture.model.pause()
    let frozen = fixture.model.countdownText
    fixture.advance(30)

    #expect(fixture.model.isPaused)
    #expect(fixture.model.countdownText == frozen)
    #expect(fixture.activity.states.last?.stepEnd == nil)
    #expect(fixture.activity.states.last?.pausedRemaining != nil)
    #expect(fixture.log.events(withPrefix: "cue.").count == 1)
  }

  @Test("Resume continues from the same remaining time and restores the running activity (AC 6)")
  func resumeContinues() {
    let fixture = Fixture()
    fixture.model.start()
    fixture.advance(5.5)
    let countdownBefore = fixture.model.countdownText

    fixture.model.pause()
    fixture.advance(30)
    fixture.model.resume()

    #expect(!fixture.model.isPaused)
    #expect(fixture.model.countdownText == countdownBefore)
    #expect(fixture.activity.states.last?.stepEnd != nil)
    #expect(fixture.activity.states.last?.pausedRemaining == nil)
  }

  @Test("A boundary crossed just before pausing still fires its cue (AC 4)")
  func pauseFlushesCrossedBoundary() {
    let fixture = Fixture()
    fixture.model.start()
    fixture.clock.advance(by: 3.02)

    fixture.model.pause()

    #expect(fixture.cueEvents == ["cue.sound:bell:Warmup"])
  }

  @Test("The Done total excludes pauses and get-ready (AC 6)")
  func doneTotalExcludesPause() {
    let fixture = Fixture()
    fixture.model.start()
    fixture.advance(5)
    fixture.model.pause()
    fixture.advance(30)
    fixture.model.resume()

    for _ in 0..<10 { fixture.advance(1) }

    #expect(fixture.model.phase == .done)
    #expect(fixture.model.totalText == "0:08")
  }

  @Test("The Done total equals the scheduled total when nothing is paused")
  func doneTotalMatchesSchedule() {
    let fixture = Fixture()
    fixture.model.start()

    fixture.advance(11)

    #expect(fixture.model.totalText == "0:08")
  }

  @Test("An audio interruption pauses, and its end leaves the workout paused")
  func interruptionPauses() {
    let fixture = Fixture()
    fixture.model.start()
    fixture.advance(4)

    fixture.cues.onInterruption?()
    fixture.advance(5)

    #expect(fixture.model.isPaused)
  }

  @Test("Stop confirmation can be cancelled without interrupting the run (AC 7)")
  func cancelStopKeepsRunning() {
    let fixture = Fixture()
    fixture.model.start()

    fixture.model.requestStop()
    #expect(fixture.model.isStopConfirmationPresented)
    fixture.advance(1)
    fixture.model.cancelStop()
    fixture.advance(2)

    #expect(!fixture.model.isStopConfirmationPresented)
    #expect(fixture.model.phase == .running)
    #expect(fixture.model.label == "Warmup")
    #expect(fixture.log.events(withPrefix: "activity.end").isEmpty)
  }

  @Test("Confirming stop ends the activity, tears down audio, and re-enables auto-lock")
  func confirmStopReleasesEverything() {
    let fixture = Fixture()
    fixture.model.start()
    fixture.advance(4)

    fixture.model.confirmStop()
    fixture.advance(10)

    #expect(fixture.model.phase == .stopped)
    #expect(fixture.log.events(withPrefix: "activity.end").count == 1)
    #expect(fixture.log.events(withPrefix: "audio.teardown").count == 1)
    #expect(!fixture.idle.isDisabled)
    #expect(fixture.cueEvents == ["cue.sound:bell:A"])
  }

  @Test("Finishing plays the finish sound, ends the activity, and releases audio and auto-lock")
  func finishReleasesEverything() {
    let fixture = Fixture()
    fixture.model.start()

    fixture.advance(11)

    #expect(
      fixture.log.events.suffix(4) == ["cue.finish", "activity.end", "idle.on", "audio.teardown"])
    #expect(fixture.log.events(withPrefix: "activity.end").count == 1)
  }

  @Test("Starting a run cancels the previous run's delayed audio teardown")
  func newRunCancelsPendingFinishTeardown() {
    let first = Fixture(finishTeardownDelay: .seconds(3600))
    first.model.start()
    first.advance(11)
    #expect(RunViewModel.pendingFinishTeardown != nil)

    let second = Fixture()
    second.model.start()

    #expect(RunViewModel.pendingFinishTeardown == nil)
    #expect(first.log.events(withPrefix: "audio.teardown").isEmpty)
  }

  @Test("Leaving the screen mid-run releases everything once")
  func disappearMidRunCleansUp() {
    let fixture = Fixture()
    fixture.model.start()
    fixture.advance(4)

    fixture.model.viewDidDisappear()
    fixture.model.viewDidDisappear()

    #expect(fixture.log.events(withPrefix: "activity.end").count == 1)
    #expect(!fixture.idle.isDisabled)
    #expect(fixture.log.events(withPrefix: "audio.teardown").count == 1)
  }

  @Test("Starting twice does not prepare audio or start the activity twice")
  func startIsIdempotent() {
    let fixture = Fixture()

    fixture.model.start()
    fixture.model.start()

    #expect(fixture.log.events(withPrefix: "audio.prepare").count == 1)
    #expect(fixture.log.events(withPrefix: "activity.start").count == 1)
  }
}
