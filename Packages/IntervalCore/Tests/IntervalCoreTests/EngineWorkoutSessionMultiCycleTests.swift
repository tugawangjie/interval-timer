//
//  EngineWorkoutSessionMultiCycleTests.swift
//  IntervalCoreTests
//
//  Purpose: Verifies a running session walks a two-cycle routine in order and reports next labels.
//  Owner: Multiple cycles (ADR 0002)
//  Depends on: WorkoutSession, Schedule, ManualClock, makeTwoCycleRoutine
//  Must not import: n/a
//

import Foundation
import Testing

@testable import IntervalCore

@MainActor
@Suite("WorkoutSession with multiple cycles")
struct EngineWorkoutSessionMultiCycleTests {
  @Test("A two-cycle routine runs cycle A fully, then cycle B, with correct next labels")
  func twoCycleRoutineRunsInOrder() {
    let routine = makeTwoCycleRoutine()
    let schedule = Schedule(routine: routine)
    let clock = ManualClock()
    let session = WorkoutSession(schedule: schedule, clock: clock)
    var labels: [String] = []
    var nexts: [String] = []
    var cycles: [Int] = []
    var elapsed: TimeInterval = 0

    session.start()
    for step in schedule.steps {
      let target = step.start + step.duration / 2
      clock.advance(by: target - elapsed)
      elapsed = target
      let snapshot = session.snapshot()
      labels.append(snapshot.step?.label ?? "")
      nexts.append(snapshot.nextLabel ?? "")
      if case .cycle(let cycle, _, _)? = snapshot.step?.kind { cycles.append(cycle) }
    }

    #expect(labels == schedule.steps.map(\.label))
    #expect(nexts == Array(labels.dropFirst()) + [Schedule.finishLabel])
    #expect(cycles == Array(repeating: 0, count: 10) + Array(repeating: 1, count: 6))
    let boundary = labels.firstIndex(of: "B1") ?? 0
    #expect(labels[boundary - 1] == "A2")
    #expect(nexts[boundary - 1] == "B1")
  }

  @Test("Polling reports every step once and then finishes after the whole routine")
  func pollingReportsEveryStep() {
    let routine = makeTwoCycleRoutine()
    let schedule = Schedule(routine: routine)
    let clock = ManualClock()
    let session = WorkoutSession(schedule: schedule, clock: clock)

    session.start()
    var events = session.poll()
    var elapsed: TimeInterval = 0
    for step in schedule.steps.dropFirst() {
      clock.advance(by: step.start + 1 - elapsed)
      elapsed = step.start + 1
      events += session.poll()
    }
    clock.advance(by: Double(routine.totalDuration) + Schedule.getReadyDuration - elapsed)
    events += session.poll()

    let started = events.compactMap { event -> Step? in
      if case .stepStarted(let step) = event { return step }
      return nil
    }
    #expect(started == schedule.steps)
    #expect(events.last == .finished)
    #expect(session.snapshot().phase == .finished)
  }
}
