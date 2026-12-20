//
//  LiveActivityTests.swift
//  IntervalTimerTests
//
//  Purpose: Checks Live Activity state mapping, the recording fake (T09), and the disabled no-op path.
//  Owner: T08 Live Activity
//  Depends on: WorkoutActivityState+Snapshot, RecordingLiveActivityController, ActivityKitController
//  Must not import: n/a
//

import Foundation
import IntervalCore
import Testing

@testable import IntervalTimer

@MainActor
struct LiveActivityTests {
  private let now = Date(timeIntervalSince1970: 1_000)

  private let fastStep = Step(
    index: 1, kind: .warmup, label: "Fast skip", cue: nil, start: 3, duration: 40)
  private let restStep = Step(
    index: 2, kind: .cooldown, label: "Rest", cue: nil, start: 43, duration: 20)

  private func snapshot(
    _ phase: Snapshot.Phase, step: Step?, remaining: TimeInterval, next: String?
  ) -> Snapshot {
    Snapshot(phase: phase, step: step, remaining: remaining, nextLabel: next, activeElapsed: 0)
  }

  private var schedule: Schedule { Schedule(steps: [fastStep, restStep]) }

  @Test("A running snapshot ends the step at now plus remaining and has no frozen time")
  func runningSnapshotSetsStepEnd() throws {
    let snap = snapshot(.running, step: fastStep, remaining: 12.5, next: "Rest")

    let state = try #require(WorkoutActivityState.make(from: snap, schedule: schedule, now: now))

    #expect(state.stepEnd == now.addingTimeInterval(12.5))
    #expect(state.pausedRemaining == nil)
    #expect(state.label == "Fast skip")
    #expect(state.nextLabel == "Rest")
  }

  @Test("A paused snapshot freezes the rounded-up seconds and has no step end")
  func pausedSnapshotFreezesRemaining() throws {
    let snap = snapshot(.paused, step: fastStep, remaining: 12.2, next: "Rest")

    let state = try #require(WorkoutActivityState.make(from: snap, schedule: schedule, now: now))

    #expect(state.stepEnd == nil)
    #expect(state.pausedRemaining == 13)
  }

  @Test("The last step shows Finish as the next label")
  func lastStepNextLabelIsFinish() throws {
    let snap = snapshot(.running, step: restStep, remaining: 5, next: Schedule.finishLabel)

    let state = try #require(WorkoutActivityState.make(from: snap, schedule: schedule, now: now))

    #expect(state.nextLabel == "Finish")
  }

  @Test("A missing snapshot next label falls back to the schedule")
  func missingNextLabelUsesSchedule() throws {
    let snap = snapshot(.running, step: restStep, remaining: 5, next: nil)

    let state = try #require(WorkoutActivityState.make(from: snap, schedule: schedule, now: now))

    #expect(!state.nextLabel.isEmpty)
  }

  @Test("Idle and finished snapshots have no Live Activity content")
  func stepLessSnapshotsMapToNil() {
    let idle = snapshot(.idle, step: nil, remaining: 0, next: nil)
    let finished = snapshot(.finished, step: nil, remaining: 0, next: nil)

    #expect(WorkoutActivityState.make(from: idle, schedule: schedule, now: now) == nil)
    #expect(WorkoutActivityState.make(from: finished, schedule: schedule, now: now) == nil)
  }

  @Test("The recording fake logs start, update, and end in order")
  func recordingControllerLogsLifecycle() {
    let controller = RecordingLiveActivityController()
    let first = WorkoutActivityState(
      label: "A", nextLabel: "B", stepEnd: now, pausedRemaining: nil)
    let second = WorkoutActivityState(
      label: "B", nextLabel: "Finish", stepEnd: nil, pausedRemaining: 4)

    controller.start(name: "Run", state: first)
    controller.update(second)
    controller.end()

    #expect(controller.entries == ["start:Run:A", "update:B:paused", "end"])
    #expect(controller.log == "start:Run:A,update:B:paused,end")
  }

  @Test("The ActivityKit controller does nothing when Live Activities are disabled")
  func disabledActivitiesNoOp() {
    let controller = ActivityKitController(areActivitiesEnabled: { false })
    let state = WorkoutActivityState(label: "A", nextLabel: "B", stepEnd: now, pausedRemaining: nil)

    controller.start(name: "Run", state: state)
    controller.update(state)
    controller.end()

    #expect(!controller.hasActivity)
  }
}
