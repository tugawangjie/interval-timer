//
//  WorkoutSession.swift
//  IntervalCore
//
//  Purpose: State machine that turns a schedule and a clock into snapshots and events.
//  Owner: T02 Contracts (plan.md 4.4); logic lands in T04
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

  /// Creates an idle session. Nothing runs until ``start()``.
  public init(schedule: Schedule, clock: any WorkoutClock) {
    self.schedule = schedule
    self.clock = clock
  }

  /// Begins the get-ready step at the clock's current time.
  ///
  /// Only valid while idle; calling it in any other phase does nothing.
  public func start() {
    // TODO(T04): implement per plan.md 4.4.
  }

  /// Freezes the countdown at the current instant.
  ///
  /// Valid while running, including during get-ready and exactly on a step boundary. Does
  /// nothing when idle, already paused, or finished (double pause is a no-op).
  public func pause() {
    // TODO(T04): implement per plan.md 4.4.
  }

  /// Continues from the exact remaining time at pause.
  ///
  /// Does nothing unless paused (double resume is a no-op).
  public func resume() {
    // TODO(T04): implement per plan.md 4.4.
  }

  /// Ends the session without completing it.
  ///
  /// Terminal from running or paused: the phase becomes `finished` and no `finished` event is
  /// emitted. Does nothing when idle or already finished.
  public func stop() {
    // TODO(T04): implement per plan.md 4.4.
  }

  /// Returns the state at the clock's current time. Never mutates the session.
  ///
  /// - Note: Stub returns an idle snapshot until task T04.
  public func snapshot() -> Snapshot {
    // TODO(T04): compute from the clock.
    Snapshot(phase: .idle, step: nil, remaining: 0, nextLabel: nil, activeElapsed: 0)
  }

  /// Returns events that happened since the previous call, advancing the reported position.
  ///
  /// Each `stepStarted` and the `finished` event are reported exactly once. If several steps
  /// were crossed since the last poll (for example after a long suspension), only the latest
  /// `stepStarted` is returned so stale cues never pile up. Returns `[]` while idle, while
  /// paused, and after a stop.
  public func poll() -> [WorkoutEvent] {
    // TODO(T04): implement per plan.md 4.4.
    []
  }
}
