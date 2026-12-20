//
//  EngineWorkoutSessionTests.swift
//  IntervalCoreTests
//
//  Purpose: Verifies the workout state machine against a manual clock.
//  Owner: T04 Workout engine
//  Depends on: WorkoutSession, ManualClock, EngineFixtures
//  Must not import: n/a
//

import Foundation
import Testing

@testable import IntervalCore

@MainActor
private func makeSession(_ schedule: Schedule = EngineFixtures.threeSteps()) -> (
  WorkoutSession, ManualClock
) {
  let clock = ManualClock()
  return (WorkoutSession(schedule: schedule, clock: clock), clock)
}

@MainActor
@Suite("WorkoutSession")
struct EngineWorkoutSessionTests {
  @Test("Before start the snapshot is idle and polling is empty")
  func beforeStartIsIdle() {
    let (session, clock) = makeSession()
    clock.advance(by: 10)

    #expect(session.snapshot().phase == .idle)
    #expect(session.snapshot().step == nil)
    #expect(session.poll().isEmpty)
  }

  @Test("After start the get-ready step is running with 3 seconds left")
  func afterStartShowsGetReady() {
    let (session, _) = makeSession()
    session.start()
    let snapshot = session.snapshot()

    #expect(snapshot.phase == .running)
    #expect(snapshot.step?.kind == .getReady)
    #expect(snapshot.remaining == 3)
    #expect(snapshot.activeElapsed == 0)
  }

  @Test("Mid-step snapshot reports remaining, next label and active time")
  func midStepSnapshot() {
    let schedule = EngineFixtures.threeSteps()
    let (session, clock) = makeSession(schedule)
    session.start()
    clock.advance(by: 5.5)
    let snapshot = session.snapshot()

    #expect(snapshot.step?.label == "A")
    #expect(snapshot.remaining == 2.5)
    #expect(snapshot.nextLabel == schedule.nextLabel(after: schedule.steps[1]))
    #expect(snapshot.activeElapsed == 2.5)
  }

  @Test("An exact step boundary belongs to the step that starts there")
  func exactBoundaryStartsNextStep() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 3)

    #expect(session.snapshot().step?.label == "A")
    #expect(session.snapshot().remaining == 5)
  }

  @Test("At the exact end the session is finished")
  func exactEndIsFinished() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 18)
    let snapshot = session.snapshot()

    #expect(snapshot.phase == .finished)
    #expect(snapshot.step == nil)
    #expect(snapshot.activeElapsed == 15)
  }

  @Test("Active time stays capped long after the end")
  func activeElapsedCapsAfterFinish() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 1_000)

    #expect(session.snapshot().activeElapsed == 15)
  }

  @Test("Each stepStarted and finished is emitted exactly once")
  func eventsAreEmittedOnce() {
    let (session, clock) = makeSession()
    session.start()
    var events: [WorkoutEvent] = []
    for _ in 0..<400 {
      events += session.poll()
      clock.advance(by: 0.05)
    }
    let started = events.compactMap { event -> String? in
      if case .stepStarted(let step) = event { return step.label }
      return nil
    }

    #expect(started == ["Get ready", "A", "B", "C"])
    #expect(events.filter { $0 == .finished }.count == 1)
    #expect(events.last == .finished)
  }

  @Test("Polling twice at the same instant reports nothing the second time")
  func repeatedPollIsEmpty() {
    let (session, _) = makeSession()
    session.start()

    #expect(session.poll().count == 1)
    #expect(session.poll().isEmpty)
  }

  @Test("Crossing three steps in one poll emits only the latest step")
  func crossingStepsEmitsLatest() {
    let (session, clock) = makeSession()
    session.start()
    _ = session.poll()
    clock.advance(by: 14)
    let events = session.poll()

    guard case .stepStarted(let step)? = events.first else {
      Issue.record("Expected a stepStarted event")
      return
    }
    #expect(events.count == 1)
    #expect(step.label == "C")
  }

  @Test("Jumping past the end emits only finished")
  func jumpingPastEndEmitsFinishedOnly() {
    let (session, clock) = makeSession()
    session.start()
    _ = session.poll()
    clock.advance(by: 500)

    #expect(session.poll() == [.finished])
    #expect(session.poll().isEmpty)
  }

  @Test("Pause freezes remaining and resume continues from the same value")
  func pauseFreezesAndResumeContinues() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 5)
    session.pause()
    let frozen = session.snapshot()
    clock.advance(by: 30)

    #expect(session.snapshot() == frozen)
    #expect(frozen.phase == .paused)
    #expect(frozen.remaining == 3)

    session.resume()

    #expect(session.snapshot().remaining == 3)
    #expect(session.snapshot().phase == .running)
    clock.advance(by: 1)
    #expect(session.snapshot().remaining == 2)
  }

  @Test("Active elapsed excludes pause time and the get-ready step")
  func activeElapsedExcludesPauseAndGetReady() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 6)
    session.pause()
    clock.advance(by: 30)
    session.resume()
    clock.advance(by: 4)

    #expect(session.snapshot().activeElapsed == 7)
  }

  @Test("Total active time after a finished run with a pause excludes the pause")
  func totalActiveTimeExcludesPause() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 8)
    session.pause()
    clock.advance(by: 30)
    session.resume()
    clock.advance(by: 10)

    #expect(session.snapshot().phase == .finished)
    #expect(session.snapshot().activeElapsed == 15)
  }

  @Test("Pausing during get-ready keeps active time at zero")
  func pauseDuringGetReady() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 1)
    session.pause()
    clock.advance(by: 20)
    let paused = session.snapshot()
    session.resume()

    #expect(paused.step?.kind == .getReady)
    #expect(paused.remaining == 2)
    #expect(paused.activeElapsed == 0)
    #expect(session.snapshot().remaining == 2)
  }

  @Test("Pausing on an exact boundary stays on the new step")
  func pauseOnBoundary() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 8)
    session.pause()
    let paused = session.snapshot()

    #expect(paused.step?.label == "B")
    #expect(paused.remaining == 5)
  }

  @Test("Polling while paused returns nothing and the step is reported after resume")
  func pollWhilePaused() {
    let (session, clock) = makeSession()
    session.start()
    _ = session.poll()
    clock.advance(by: 3)
    session.pause()

    #expect(session.poll().isEmpty)

    session.resume()
    guard case .stepStarted(let step)? = session.poll().first else {
      Issue.record("Expected a stepStarted event")
      return
    }
    #expect(step.label == "A")
  }

  @Test("Double pause keeps the first pause instant")
  func doublePauseIsNoOp() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 4)
    session.pause()
    clock.advance(by: 5)
    session.pause()
    session.resume()

    #expect(session.snapshot().remaining == 4)
  }

  @Test("Double resume does not shift time")
  func doubleResumeIsNoOp() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 4)
    session.pause()
    clock.advance(by: 5)
    session.resume()
    clock.advance(by: 1)
    session.resume()

    #expect(session.snapshot().remaining == 3)
  }

  @Test("Resume while running and pause while idle do nothing")
  func invalidTransitionsAreNoOps() {
    let (session, clock) = makeSession()
    session.pause()
    session.resume()

    #expect(session.snapshot().phase == .idle)

    session.start()
    session.resume()
    clock.advance(by: 1)

    #expect(session.snapshot().remaining == 2)
  }

  @Test("Start twice does not restart the session")
  func doubleStartIsNoOp() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 2)
    session.start()

    #expect(session.snapshot().remaining == 1)
  }

  @Test("Pause after the end does nothing")
  func pauseAfterEndIsNoOp() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 20)
    session.pause()

    #expect(session.snapshot().phase == .finished)
    #expect(session.poll() == [.finished])
  }

  @Test("Stop while paused is terminal and emits no finished event")
  func stopWhilePaused() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 8)
    session.pause()
    session.stop()
    session.resume()
    clock.advance(by: 100)

    #expect(session.snapshot().phase == .finished)
    #expect(session.snapshot().activeElapsed == 5)
    #expect(session.poll().isEmpty)
  }

  @Test("Stop while running freezes active time and silences events")
  func stopWhileRunning() {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 6)
    session.stop()
    clock.advance(by: 100)

    #expect(session.snapshot().phase == .finished)
    #expect(session.snapshot().activeElapsed == 3)
    #expect(session.poll().isEmpty)
  }

  @Test("Stop while idle does nothing")
  func stopWhileIdle() {
    let (session, _) = makeSession()
    session.stop()
    session.start()

    #expect(session.snapshot().phase == .running)
  }

  @Test(
    "Remaining display rounds up",
    arguments: [(2.01, 3), (2.0, 2), (0.01, 1)])
  func displayedRemainingCeils(remaining: Double, shown: Int) {
    let (session, clock) = makeSession()
    session.start()
    clock.advance(by: 8 - remaining)

    #expect(session.snapshot().step?.label == "A")
    #expect(session.snapshot().displayedRemainingSeconds == shown)
  }

  @Test("An empty schedule finishes immediately")
  func emptyScheduleFinishes() {
    let (session, _) = makeSession(Schedule(steps: []))
    session.start()

    #expect(session.snapshot().phase == .finished)
    #expect(session.poll() == [.finished])
  }

  @Test(
    "Every step start is seen within 90 ms of schedule while polling at 20 Hz with jitter (AC 12)"
  )
  func driftStaysUnderBudget() {
    let schedule = EngineFixtures.sampleSchedule()
    let (session, clock) = makeSession(schedule)
    let origin = clock.now()
    session.start()
    var generator = SeededGenerator(seed: 12)
    var observed: [Int: TimeInterval] = [:]
    var finishedAt: TimeInterval?

    while finishedAt == nil {
      for event in session.poll() {
        let at = clock.now().timeIntervalSince(origin)
        switch event {
        case .stepStarted(let step): observed[step.index] = at
        case .finished: finishedAt = at
        }
      }
      clock.advance(by: 0.05 + Double.random(in: 0...0.04, using: &generator))
    }

    #expect(schedule.steps.count == 19)
    for step in schedule.steps {
      let at = observed[step.index]
      #expect(at != nil)
      #expect((at ?? .infinity) - step.start >= 0)
      #expect((at ?? .infinity) - step.start < 0.09)
    }
    #expect((finishedAt ?? 0) - 663 >= 0)
    #expect((finishedAt ?? 0) - 663 < 0.09)
  }
}

private struct SeededGenerator: RandomNumberGenerator {
  private var state: UInt64

  init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z >> 31)
  }
}
