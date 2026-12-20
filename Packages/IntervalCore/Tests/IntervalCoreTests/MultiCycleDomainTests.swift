//
//  MultiCycleDomainTests.swift
//  IntervalCoreTests
//
//  Purpose: Verifies cycle limits, validation paths, totals, and the schedule for several cycles.
//  Owner: Multiple cycles (ADR 0002)
//  Depends on: RoutineSpec, CycleSpec, Validation, Schedule
//  Must not import: n/a
//

import Foundation
import Testing

@testable import IntervalCore

@Suite("Multiple cycles")
struct MultiCycleDomainTests {
  private func issues(_ routine: RoutineSpec) -> [ValidationIssue] {
    Validation.issues(for: routine)
  }

  @Test(
    "Cycle count boundaries 0, 1, 10, 11",
    arguments: [
      (0, ValidationIssue.Reason.belowMinimum), (1, nil), (10, nil), (11, .aboveMaximum),
    ] as [(Int, ValidationIssue.Reason?)])
  func cycleCountBoundaries(count: Int, expected: ValidationIssue.Reason?) {
    let routine = RoutineSpec(name: "R", cycles: (0..<count).map { _ in makeCycle() })

    #expect(issues(routine) == expected.map { [ValidationIssue(field: .cycles, reason: $0)] } ?? [])
  }

  @Test(
    "Intervals per cycle boundaries 0, 1, 20, 21 are reported on the right cycle",
    arguments: [
      (0, ValidationIssue.Reason.belowMinimum), (1, nil), (20, nil), (21, .aboveMaximum),
    ] as [(Int, ValidationIssue.Reason?)])
  func intervalCountBoundaries(count: Int, expected: ValidationIssue.Reason?) {
    var routine = RoutineSpec(name: "R", cycles: [makeCycle(), makeCycle()])
    routine.cycles[1].intervals = (0..<count).map { _ in makeInterval() }

    #expect(
      issues(routine)
        == expected.map { [ValidationIssue(field: .cycleIntervals(cycle: 1), reason: $0)] } ?? [])
  }

  @Test(
    "Repeat count boundaries 0, 1, 99, 100 are reported on the right cycle",
    arguments: [
      (0, ValidationIssue.Reason.belowMinimum), (1, nil), (99, nil), (100, .aboveMaximum),
    ] as [(Int, ValidationIssue.Reason?)])
  func repeatBoundaries(count: Int, expected: ValidationIssue.Reason?) {
    var routine = RoutineSpec(name: "R", cycles: [makeCycle(), makeCycle()])
    routine.cycles[1].repeatCount = count

    #expect(
      issues(routine)
        == expected.map { [ValidationIssue(field: .cycleCount(cycle: 1), reason: $0)] } ?? [])
  }

  @Test("Cycle names: blank is allowed, over 30 characters is too long")
  func cycleNames() {
    var routine = RoutineSpec(name: "R", cycles: [makeCycle(), makeCycle(), makeCycle()])
    routine.cycles[0].name = "   "
    routine.cycles[1].name = String(repeating: "n", count: 30)
    routine.cycles[2].name = String(repeating: "n", count: 31)

    #expect(issues(routine) == [ValidationIssue(field: .cycleName(cycle: 2), reason: .tooLong)])
  }

  @Test("Every problem is reported at once, in editor order, with per-cycle paths")
  func allIssuesInOrder() {
    var routine = makeTwoCycleRoutine()
    routine.cycles[0].intervals[1].duration = 0
    routine.cycles[0].repeatCount = 100
    routine.cycles[1].intervals[2].label = " "
    routine.cycles[1].intervals = []
    routine.cycles[1].repeatCount = 0

    #expect(
      issues(routine) == [
        ValidationIssue(
          field: .interval(.cycle(cycle: 0, index: 1), .duration), reason: .belowMinimum),
        ValidationIssue(field: .cycleCount(cycle: 0), reason: .aboveMaximum),
        ValidationIssue(field: .cycleIntervals(cycle: 1), reason: .belowMinimum),
        ValidationIssue(field: .cycleCount(cycle: 1), reason: .belowMinimum),
      ])
  }

  @Test("The single-cycle slot shorthand addresses cycle 0")
  func slotShorthand() {
    #expect(ValidationIssue.Slot.cycle(index: 2) == .cycle(cycle: 0, index: 2))
  }

  @Test("Durations are derived: five rounds of a one minute cycle are five minutes")
  func derivedDuration() {
    let cycle = makeCycle(durations: [30, 30], repeatCount: 5)

    #expect(cycle.roundDuration == 60)
    #expect(cycle.duration == 300)
    #expect(makeCycle(repeatCount: -2).duration == 0)
  }

  @Test("Total duration sums warmup, every cycle, and cooldown")
  func totalDuration() {
    // 60 + 5 x 60 + 2 x 40 + 30
    #expect(makeTwoCycleRoutine().totalDuration == 470)
    #expect(makeTwoCycleRoutine(warmup: false, cooldown: false).totalDuration == 380)
  }

  @Test("Single-cycle accessors read and write cycle 0")
  func singleCycleAccessors() {
    var routine = RoutineSpec(name: "R", cycles: [])
    #expect(routine.cycle.isEmpty)
    #expect(routine.cycleCount == 0)
    routine.cycle = [makeInterval()]
    #expect(routine.cycles.count == 1)
    #expect(routine.cycleCount == 1)
    routine.cycleCount = 4
    routine.cycles.append(makeCycle())
    routine.cycle.append(makeInterval("B"))
    #expect(routine.cycles[0].repeatCount == 4)
    #expect(routine.cycles[0].intervals.count == 2)
    #expect(routine.cycles[1].intervals.count == 2)

    var empty = RoutineSpec(name: "R", cycles: [])
    empty.cycleCount = 7
    #expect(empty.cycles == [CycleSpec(id: empty.cycles[0].id, intervals: [], repeatCount: 7)])
  }

  @Test("Schedule order for two cycles across every warmup and cooldown combination")
  func twoCycleOrder() {
    for (warmup, cooldown) in [(false, false), (true, false), (false, true), (true, true)] {
      let schedule = Schedule(routine: makeTwoCycleRoutine(warmup: warmup, cooldown: cooldown))

      var labels = ["Get ready"]
      if warmup { labels.append("Warmup") }
      labels += Array(repeating: ["A1", "A2"], count: 5).flatMap { $0 }
      labels += Array(repeating: ["B1", "B2", "B3"], count: 2).flatMap { $0 }
      if cooldown { labels.append("Cooldown") }
      #expect(schedule.steps.map(\.label) == labels)
      #expect(schedule.steps.map(\.index) == Array(0..<labels.count))
      #expect(
        schedule.steps.last.map { $0.start + $0.duration }
          == Double(3 + makeTwoCycleRoutine(warmup: warmup, cooldown: cooldown).totalDuration))
    }
  }

  @Test("Schedule order for three cycles identifies cycle, round, and position")
  func threeCycleKinds() {
    let routine = RoutineSpec(
      name: "R",
      cycles: [
        makeCycle("X", durations: [1, 2], repeatCount: 2),
        makeCycle("Y", durations: [3], repeatCount: 1),
        makeCycle("Z", durations: [4, 5], repeatCount: 2),
      ])

    let kinds = Schedule(routine: routine).steps.map(\.kind)

    #expect(
      kinds == [
        .getReady,
        .cycle(cycle: 0, round: 0, position: 0), .cycle(cycle: 0, round: 0, position: 1),
        .cycle(cycle: 0, round: 1, position: 0), .cycle(cycle: 0, round: 1, position: 1),
        .cycle(cycle: 1, round: 0, position: 0),
        .cycle(cycle: 2, round: 0, position: 0), .cycle(cycle: 2, round: 0, position: 1),
        .cycle(cycle: 2, round: 1, position: 0), .cycle(cycle: 2, round: 1, position: 1),
      ])
  }

  @Test("nextLabel crosses the cycle boundary and finishes at the end")
  func nextLabelAcrossCycles() {
    let schedule = Schedule(routine: makeTwoCycleRoutine())
    let steps = schedule.steps
    let lastOfA = steps[1 + 10]
    let firstOfB = steps[1 + 11]

    #expect(lastOfA.label == "A2")
    #expect(schedule.nextLabel(after: lastOfA) == "B1")
    #expect(schedule.nextLabel(after: firstOfB) == "B2")
    #expect(schedule.nextLabel(after: steps[steps.count - 2]) == "Cooldown")
    #expect(schedule.nextLabel(after: steps[steps.count - 1]) == Schedule.finishLabel)
  }

  @Test("A one-cycle routine schedules exactly as before, with cycle index 0")
  func singleCycleUnchanged() {
    let schedule = Schedule(routine: makeSampleRoutine())

    #expect(schedule.steps.count == 1 + 1 + 16 + 1)
    #expect(schedule.steps[2].kind == .cycle(cycle: 0, round: 0, position: 0))
    #expect(schedule.steps[17].kind == .cycle(cycle: 0, round: 7, position: 1))
    #expect(makeSampleRoutine().totalDuration == 660)
  }

  @Test("Routine encodes and decodes with its cycles")
  func codableRoundTrip() throws {
    let routine = makeTwoCycleRoutine()
    let data = try JSONEncoder().encode(routine)

    #expect(try JSONDecoder().decode(RoutineSpec.self, from: data) == routine)
  }
}
