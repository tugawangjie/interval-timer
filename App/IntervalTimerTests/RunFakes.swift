//
//  RunFakes.swift
//  IntervalTimerTests
//
//  Purpose: Recording fakes for the services a run uses, sharing one ordered event log.
//  Owner: T12 Run feature
//  Depends on: CuePlaying, LiveActivityControlling, IdleTimerControlling
//  Must not import: n/a
//

import IntervalCore

@testable import IntervalTimer

/// An ordered record of every service call made during a run.
@MainActor
final class RunEventLog {
  private(set) var events: [String] = []

  func record(_ event: String) { events.append(event) }

  /// Events whose text starts with the prefix.
  func events(withPrefix prefix: String) -> [String] { events.filter { $0.hasPrefix(prefix) } }
}

@MainActor
final class FakeRunCuePlayer: CuePlaying {
  let log: RunEventLog
  var onInterruption: (@MainActor @Sendable () -> Void)?

  init(log: RunEventLog) { self.log = log }

  func prepare() throws { log.record("audio.prepare") }

  func play(_ cue: Cue, label: String) {
    switch cue {
    case .sound(let sound): log.record("cue.sound:\(sound.rawValue):\(label)")
    case .speak: log.record("cue.speak:\(label)")
    }
  }

  func playFinish() { log.record("cue.finish") }

  func teardown() { log.record("audio.teardown") }
}

@MainActor
final class FakeRunLiveActivity: LiveActivityControlling {
  let log: RunEventLog
  private(set) var states: [WorkoutActivityState] = []

  init(log: RunEventLog) { self.log = log }

  func start(name: String, state: WorkoutActivityState) {
    states.append(state)
    log.record("activity.start:\(name)")
  }

  func update(_ state: WorkoutActivityState) {
    states.append(state)
    log.record("activity.update")
  }

  func end() { log.record("activity.end") }
}

@MainActor
final class FakeIdleTimer: IdleTimerControlling {
  let log: RunEventLog
  private(set) var isDisabled = false

  init(log: RunEventLog) { self.log = log }

  func setIdleTimerDisabled(_ disabled: Bool) {
    isDisabled = disabled
    log.record("idle.\(disabled ? "off" : "on")")
  }
}
