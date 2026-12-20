//
//  DomainTests.swift
//  IntervalCoreTests
//
//  Purpose: Tests validation, total duration, and duration formatting.
//  Owner: T03 Domain model
//  Depends on: Validation, RoutineSpec, DurationFormatter
//  Must not import: n/a
//

import Testing

@testable import IntervalCore

@Suite("Domain")
struct DomainTests {
  private func fields(_ routine: RoutineSpec) -> [ValidationIssue] {
    Validation.issues(for: routine)
  }

  @Test("A valid routine has no issues")
  func validRoutineHasNoIssues() {
    #expect(fields(makeValidRoutine()).isEmpty)
    #expect(fields(makeSampleRoutine()).isEmpty)
  }

  @Test(
    "Duration boundaries",
    arguments: [
      (0, ValidationIssue.Reason.belowMinimum), (1, nil), (3599, nil),
      (3600, ValidationIssue.Reason.aboveMaximum),
      (-5, ValidationIssue.Reason.belowMinimum),
    ])
  func durationBoundaries(duration: Int, expected: ValidationIssue.Reason?) {
    var routine = makeValidRoutine()
    routine.cycle[0].duration = duration

    let issues = fields(routine)

    let field = ValidationIssue.Field.interval(.cycle(index: 0), .duration)
    #expect(issues == expected.map { [ValidationIssue(field: field, reason: $0)] } ?? [])
  }

  @Test(
    "Cycle count boundaries",
    arguments: [
      (0, ValidationIssue.Reason.belowMinimum), (1, nil), (99, nil),
      (100, ValidationIssue.Reason.aboveMaximum),
    ])
  func cycleCountBoundaries(count: Int, expected: ValidationIssue.Reason?) {
    var routine = makeValidRoutine()
    routine.cycleCount = count

    let issues = fields(routine)

    #expect(
      issues == expected.map { [ValidationIssue(field: .cycleCount(cycle: 0), reason: $0)] } ?? [])
  }

  @Test(
    "Label length boundaries after trimming",
    arguments: [
      ("", ValidationIssue.Reason.empty), ("   ", ValidationIssue.Reason.empty),
      (" \n ", ValidationIssue.Reason.empty), ("a", nil),
      (String(repeating: "a", count: 30), nil),
      ("  " + String(repeating: "a", count: 30) + "  ", nil),
      (String(repeating: "a", count: 31), ValidationIssue.Reason.tooLong),
    ])
  func labelBoundaries(label: String, expected: ValidationIssue.Reason?) {
    var routine = makeValidRoutine()
    routine.cycle[0].label = label
    routine.name = label

    let issues = fields(routine)

    let expectedIssues =
      expected.map {
        [
          ValidationIssue(field: .name, reason: $0),
          ValidationIssue(field: .interval(.cycle(index: 0), .label), reason: $0),
        ]
      } ?? []
    #expect(issues == expectedIssues)
  }

  @Test(
    "Interval count boundaries",
    arguments: [
      (0, ValidationIssue.Reason.belowMinimum), (1, nil), (20, nil),
      (21, ValidationIssue.Reason.aboveMaximum),
    ])
  func intervalCountBoundaries(count: Int, expected: ValidationIssue.Reason?) {
    var routine = makeValidRoutine()
    routine.cycle = (0..<count).map { _ in makeInterval() }

    let issues = fields(routine)

    #expect(
      issues == expected.map { [ValidationIssue(field: .cycleIntervals(cycle: 0), reason: $0)] }
        ?? [])
  }

  @Test("Warmup and cooldown are validated only when present")
  func optionalIntervalsValidatedWhenPresent() {
    var routine = makeValidRoutine()
    routine.warmup = makeInterval("", duration: 0)
    routine.cooldown = makeInterval("x", duration: 4000)

    let issues = fields(routine)

    #expect(
      issues == [
        ValidationIssue(field: .interval(.warmup, .label), reason: .empty),
        ValidationIssue(field: .interval(.warmup, .duration), reason: .belowMinimum),
        ValidationIssue(field: .interval(.cooldown, .duration), reason: .aboveMaximum),
      ])
  }

  @Test("Multiple issues are reported at once in editor order")
  func multipleIssuesReportedTogether() {
    let routine = RoutineSpec(
      name: " ",
      warmup: makeInterval("w", duration: 0),
      cycle: [makeInterval("ok"), makeInterval("", duration: 5000)],
      cycleCount: 100,
      cooldown: makeInterval(String(repeating: "c", count: 31)))

    let issues = fields(routine)

    #expect(
      issues == [
        ValidationIssue(field: .name, reason: .empty),
        ValidationIssue(field: .interval(.warmup, .duration), reason: .belowMinimum),
        ValidationIssue(field: .interval(.cycle(index: 1), .label), reason: .empty),
        ValidationIssue(field: .interval(.cycle(index: 1), .duration), reason: .aboveMaximum),
        ValidationIssue(field: .cycleCount(cycle: 0), reason: .aboveMaximum),
        ValidationIssue(field: .interval(.cooldown, .label), reason: .tooLong),
      ])
  }

  @Test("Sample routine totals 660 seconds (AC 1)")
  func sampleTotalIsSixHundredSixty() {
    #expect(makeSampleRoutine().totalDuration == 660)
  }

  @Test("Total excludes missing warmup and cooldown")
  func totalWithoutOptionalIntervals() {
    var routine = makeSampleRoutine()
    routine.warmup = nil
    routine.cooldown = nil

    #expect(routine.totalDuration == 480)
  }

  @Test("A negative cycle count never makes the total negative")
  func negativeCycleCountClamps() {
    var routine = makeValidRoutine()
    routine.cycleCount = -3

    #expect(routine.totalDuration == 0)
  }

  @Test(
    "Formatter output",
    arguments: [
      (0, "0:00"), (5, "0:05"), (59, "0:59"), (60, "1:00"), (600, "10:00"), (599, "9:59"),
      (3599, "59:59"), (3600, "1:00:00"), (7_000_000, "1944:26:40"), (-4, "0:00"),
    ])
  func formatterOutput(seconds: Int, expected: String) {
    #expect(DurationFormatter.string(from: seconds) == expected)
  }
}
