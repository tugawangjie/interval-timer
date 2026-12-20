//
//  ScheduleTests.swift
//  IntervalCoreTests
//
//  Purpose: Tests schedule order, timing offsets, and next-label lookup.
//  Owner: T03 Schedule
//  Depends on: Schedule, Step
//  Must not import: n/a
//

import Testing

@testable import IntervalCore

@Suite("Schedule")
struct ScheduleTests {
  private func routine(warmup: Bool, cooldown: Bool) -> RoutineSpec {
    RoutineSpec(
      name: "R",
      warmup: warmup ? makeInterval("W", duration: 5, cue: .sound(.bell)) : nil,
      cycle: [makeInterval("A", duration: 3), makeInterval("B", duration: 2)],
      cycleCount: 2,
      cooldown: cooldown ? makeInterval("C", duration: 4) : nil)
  }

  @Test(
    "Step order for every warmup and cooldown combination (AC 3)",
    arguments: [(false, false), (true, false), (false, true), (true, true)])
  func stepOrder(hasWarmup: Bool, hasCooldown: Bool) {
    let schedule = Schedule(routine: routine(warmup: hasWarmup, cooldown: hasCooldown))

    var expectedLabels = ["Get ready"]
    if hasWarmup { expectedLabels.append("W") }
    expectedLabels += ["A", "B", "A", "B"]
    if hasCooldown { expectedLabels.append("C") }
    #expect(schedule.steps.map(\.label) == expectedLabels)
    #expect(schedule.steps.map(\.index) == Array(0..<expectedLabels.count))
  }

  @Test("Offsets are cumulative from the start of get-ready")
  func cumulativeStarts() {
    let schedule = Schedule(routine: routine(warmup: true, cooldown: true))

    #expect(schedule.steps.map(\.start) == [0, 3, 8, 11, 13, 16, 18])
    #expect(schedule.steps.map(\.duration) == [3, 5, 3, 2, 3, 2, 4])
  }

  @Test("Get-ready is silent and cycle steps carry round and position")
  func kindsAndCues() {
    let schedule = Schedule(routine: routine(warmup: true, cooldown: true))

    #expect(
      schedule.steps.map(\.kind) == [
        .getReady, .warmup, .cycle(cycle: 0, round: 0, position: 0),
        .cycle(cycle: 0, round: 0, position: 1),
        .cycle(cycle: 0, round: 1, position: 0), .cycle(cycle: 0, round: 1, position: 1), .cooldown,
      ])
    #expect(schedule.steps[0].cue == nil)
    #expect(schedule.steps[1].cue == .sound(.bell))
    #expect(schedule.steps[2].cue == .speak)
  }

  @Test("The sample routine ends at 663 seconds including get-ready")
  func sampleEnd() throws {
    let schedule = Schedule(routine: makeSampleRoutine())

    let last = try #require(schedule.steps.last)
    #expect(last.start + last.duration == 663)
    #expect(schedule.steps.count == 1 + 1 + 16 + 1)
  }

  @Test("Next label across a round boundary is the next round's first interval")
  func nextLabelAtRoundBoundary() {
    let schedule = Schedule(routine: routine(warmup: false, cooldown: true))

    #expect(schedule.nextLabel(after: schedule.steps[1]) == "B")
    #expect(schedule.nextLabel(after: schedule.steps[2]) == "A")
  }

  @Test("Next label from the final round goes to cooldown (AC 5)")
  func nextLabelIntoCooldown() {
    let schedule = Schedule(routine: routine(warmup: false, cooldown: true))

    #expect(schedule.nextLabel(after: schedule.steps[4]) == "C")
  }

  @Test("Next label from the final cycle interval without cooldown is Finish")
  func nextLabelWithoutCooldown() {
    let schedule = Schedule(routine: routine(warmup: false, cooldown: false))

    #expect(schedule.nextLabel(after: schedule.steps[4]) == "Finish")
  }

  @Test("Next label after the last step is Finish")
  func nextLabelAfterLastStep() throws {
    let schedule = Schedule(routine: routine(warmup: true, cooldown: true))

    #expect(schedule.nextLabel(after: try #require(schedule.steps.last)) == "Finish")
  }

  @Test("Next label for get-ready is the first interval")
  func nextLabelAfterGetReady() {
    let schedule = Schedule(routine: routine(warmup: true, cooldown: false))

    #expect(schedule.nextLabel(after: schedule.steps[0]) == "W")
  }

  @Test("Next label for an unknown step is Finish")
  func nextLabelForUnknownStep() {
    let schedule = Schedule(routine: routine(warmup: false, cooldown: false))
    let stranger = Step(
      index: 99, kind: .cooldown, label: "X", cue: nil, start: 0, duration: 1)

    #expect(schedule.nextLabel(after: stranger) == "Finish")
  }

  @Test("Hand-made steps are kept as given")
  func handMadeSteps() {
    let step = Step(index: 0, kind: .getReady, label: "g", cue: nil, start: 0, duration: 3)

    #expect(Schedule(steps: [step]).steps == [step])
  }

  @Test("A non-positive cycle count yields no cycle steps instead of crashing")
  func nonPositiveCycleCount() {
    var draft = routine(warmup: false, cooldown: false)
    draft.cycleCount = -1

    #expect(Schedule(routine: draft).steps.map(\.label) == ["Get ready"])
  }
}
