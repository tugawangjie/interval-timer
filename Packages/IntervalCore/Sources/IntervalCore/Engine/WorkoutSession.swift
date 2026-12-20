//
//  WorkoutSession.swift
//  IntervalCore
//
//  Purpose: State machine that turns a schedule and a clock into snapshots and events.
//  Owner: T04 Workout engine (contract from T02, plan.md 4.4)
//  Depends on: Schedule, WorkoutClock, Snapshot, WorkoutEvent
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// One run of a schedule, driven by wall-clock time.
///
/// Elapsed time is `now - startDate - pausedTotal`, frozen at the pause instant while paused,
/// so suspension and backgrounding cannot desync it (Spec: Audio and background behavior).
/// The app polls it at 20 Hz from the main actor.
@MainActor
public final class WorkoutSession {
  private let schedule: Schedule
  private let clock: any WorkoutClock

  private var startDate: Date?
  private var pausedAt: Date?
  private var pausedTotal: TimeInterval = 0
  /// Elapsed schedule time frozen at the instant of `stop()`, or `nil` if not stopped.
  private var stoppedElapsed: TimeInterval?
  private var lastReportedIndex: Int?
  private var hasReportedFinish = false

  /// Creates an idle session. Nothing runs until ``start()``.
  public init(schedule: Schedule, clock: any WorkoutClock) {
    self.schedule = schedule
    self.clock = clock
  }

  /// Begins the get-ready step at the clock's current time.
  ///
  /// Only valid while idle; calling it in any other phase does nothing.
  public func start() {
    guard startDate == nil else { return }
    startDate = clock.now()
  }

  /// Freezes the countdown at the current instant.
  ///
  /// Valid while running, including during get-ready and exactly on a step boundary. Does
  /// nothing when idle, already paused, or finished (double pause is a no-op).
  public func pause() {
    guard snapshot().phase == .running else { return }
    pausedAt = clock.now()
  }

  /// Continues from the exact remaining time at pause.
  ///
  /// Does nothing unless paused (double resume is a no-op).
  public func resume() {
    guard let pausedAt, stoppedElapsed == nil else { return }
    pausedTotal += max(0, clock.now().timeIntervalSince(pausedAt))
    self.pausedAt = nil
  }

  /// Ends the session without completing it.
  ///
  /// Terminal from running or paused: the phase becomes `finished` and no `finished` event is
  /// emitted. Does nothing when idle or already finished.
  public func stop() {
    let current = snapshot()
    guard current.phase == .running || current.phase == .paused else { return }
    stoppedElapsed = elapsed(at: clock.now())
  }

  /// Returns the state at the clock's current time. Never mutates the session.
  ///
  /// The first step is the get-ready step; `activeElapsed` excludes it and all paused time.
  public func snapshot() -> Snapshot {
    guard startDate != nil else {
      return Snapshot(phase: .idle, step: nil, remaining: 0, nextLabel: nil, activeElapsed: 0)
    }
    if let stoppedElapsed {
      return finishedSnapshot(elapsed: stoppedElapsed)
    }
    let elapsed = elapsed(at: clock.now())
    guard elapsed < totalDuration, let step = step(at: elapsed) else {
      return finishedSnapshot(elapsed: elapsed)
    }
    return Snapshot(
      phase: pausedAt == nil ? .running : .paused,
      step: step,
      remaining: max(0, step.start + step.duration - elapsed),
      nextLabel: schedule.nextLabel(after: step),
      activeElapsed: activeElapsed(forElapsed: elapsed))
  }

  /// Returns events that happened since the previous call, advancing the reported position.
  ///
  /// Each `stepStarted` and the `finished` event are reported exactly once. If several steps
  /// were crossed since the last poll (for example after a long suspension), only the latest
  /// `stepStarted` is returned so stale cues never pile up. Returns `[]` while idle, while
  /// paused, and after a stop.
  public func poll() -> [WorkoutEvent] {
    guard startDate != nil, stoppedElapsed == nil, pausedAt == nil else { return [] }
    let elapsed = elapsed(at: clock.now())
    guard elapsed < totalDuration, let step = step(at: elapsed) else {
      guard !hasReportedFinish else { return [] }
      hasReportedFinish = true
      return [.finished]
    }
    guard step.index != lastReportedIndex else { return [] }
    lastReportedIndex = step.index
    return [.stepStarted(step)]
  }

  private var totalDuration: TimeInterval {
    guard let last = schedule.steps.last else { return 0 }
    return last.start + last.duration
  }

  private var getReadyDuration: TimeInterval {
    guard let first = schedule.steps.first, first.kind == .getReady else { return 0 }
    return first.duration
  }

  /// Seconds since the start of get-ready, excluding paused time and frozen while paused.
  private func elapsed(at now: Date) -> TimeInterval {
    guard let startDate else { return 0 }
    let reference = pausedAt ?? now
    return max(0, reference.timeIntervalSince(startDate) - pausedTotal)
  }

  /// The step containing `elapsed`; a step boundary belongs to the step that starts there.
  private func step(at elapsed: TimeInterval) -> Step? {
    schedule.steps.last { $0.start <= elapsed }
  }

  private func activeElapsed(forElapsed elapsed: TimeInterval) -> TimeInterval {
    max(0, min(elapsed, totalDuration) - getReadyDuration)
  }

  private func finishedSnapshot(elapsed: TimeInterval) -> Snapshot {
    Snapshot(
      phase: .finished, step: nil, remaining: 0, nextLabel: nil,
      activeElapsed: activeElapsed(forElapsed: elapsed))
  }
}
