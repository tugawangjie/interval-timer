//
//  RunViewModel.swift
//  IntervalTimer
//
//  Purpose: Drives a workout run: polls the engine, fires cues, and mirrors state to the Live Activity.
//  Owner: T12 Run feature
//  Depends on: WorkoutSession, Schedule, CuePlaying, LiveActivityControlling, IdleTimerControlling
//  Must not import: SwiftUI, AVFoundation, ActivityKit
//

import Foundation
import IntervalCore
import Observation
import os

/// View model of the run and done screens.
///
/// Owns one ``WorkoutSession`` and polls it at 20 Hz (plan.md 4.4) while a workout is active.
/// All timing comes from the injected clock, so tests drive it with ``tick()``.
/// Spec: Running a workout, Audio and background behavior, Lock screen / Live Activity.
@MainActor
@Observable
final class RunViewModel {
  /// Where the screen is in its lifecycle.
  enum Phase: Equatable {
    /// Counting down, including get-ready.
    case running
    /// Frozen by the user or by an audio interruption.
    case paused
    /// Completed naturally; the Done screen is shown.
    case done
    /// Stopped by the user; the screen is closing.
    case stopped
  }

  /// Poll period, 20 Hz. Worst-case cue latency is about this long (AC 8).
  static let pollInterval: Duration = .milliseconds(50)
  /// How long the finish sound may play before audio is torn down. Sounds are under 2 seconds.
  static let finishTeardownDelay: Duration = .milliseconds(2500)

  /// The delayed audio teardown of the run that finished last, if it has not fired yet.
  ///
  /// The cue player is shared, so a new run cancels it; otherwise starting a workout within the
  /// delay would have its audio torn down underneath it.
  static var pendingFinishTeardown: Task<Void, Never>?

  /// Lifecycle phase.
  private(set) var phase: Phase = .running
  /// Label of the current interval, or "Get ready".
  private(set) var label: String = ""
  /// Remaining time of the current interval as `m:ss`.
  private(set) var countdownText: String = ""
  /// The "Next: ..." line.
  private(set) var nextText: String = ""
  /// Total active workout time as `m:ss`, set once the workout is done.
  private(set) var totalText: String = ""
  /// Whether the stop confirmation is showing.
  var isStopConfirmationPresented = false

  /// Whether the countdown is frozen.
  var isPaused: Bool { phase == .paused }

  private let routineName: String
  private let schedule: Schedule
  private let session: WorkoutSession
  private let clock: any WorkoutClock
  private let cuePlayer: any CuePlaying
  private let liveActivity: any LiveActivityControlling
  private let idleTimer: any IdleTimerControlling
  private let finishTeardownDelay: Duration
  private let pollInterval: Duration?

  @ObservationIgnored private var pollTask: Task<Void, Never>?
  private var hasStarted = false
  private var hasActivity = false
  private var hasCleanedUp = false

  /// Creates a view model for one run of a routine. Nothing happens until ``start()``.
  /// - Parameters:
  ///   - routine: A valid routine.
  ///   - clock: Time source for the session.
  ///   - cuePlayer: Plays cues.
  ///   - liveActivity: Lock screen and Dynamic Island.
  ///   - idleTimer: Keeps the screen awake while the run screen is visible.
  ///   - pollInterval: Period of the poll loop, or `nil` so the caller drives ``tick()`` (tests).
  ///   - finishTeardownDelay: Wait between the finish sound and audio teardown.
  init(
    routine: RoutineSpec, clock: any WorkoutClock, cuePlayer: any CuePlaying,
    liveActivity: any LiveActivityControlling, idleTimer: any IdleTimerControlling,
    pollInterval: Duration? = RunViewModel.pollInterval,
    finishTeardownDelay: Duration = RunViewModel.finishTeardownDelay
  ) {
    let schedule = Schedule(routine: routine)
    self.routineName = routine.name
    self.schedule = schedule
    self.session = WorkoutSession(schedule: schedule, clock: clock)
    self.clock = clock
    self.cuePlayer = cuePlayer
    self.liveActivity = liveActivity
    self.idleTimer = idleTimer
    self.pollInterval = pollInterval
    self.finishTeardownDelay = finishTeardownDelay
  }

  /// Starts the workout: prepares audio, keeps the screen awake, and begins get-ready.
  ///
  /// Does nothing when called twice. A failure to prepare audio does not stop the workout.
  func start() {
    guard !hasStarted else { return }
    hasStarted = true
    Self.pendingFinishTeardown?.cancel()
    Self.pendingFinishTeardown = nil
    AppLog.run.notice("start: phase=\(String(describing: self.phase), privacy: .public)")
    do {
      try cuePlayer.prepare()
    } catch {
      AppLog.audio.error("prepare failed: \(String(describing: error), privacy: .public)")
    }
    cuePlayer.onInterruption = { [weak self] in
      AppLog.audio.notice("interruption began, pausing")
      self?.pause()
    }
    idleTimer.setIdleTimerDisabled(true)
    session.start()
    tick()
    guard let pollInterval, phase == .running else { return }
    pollTask = Task { [weak self] in
      while !Task.isCancelled {
        try? await Task.sleep(for: pollInterval)
        guard !Task.isCancelled else { return }
        self?.tick()
      }
    }
  }

  /// Processes engine events and refreshes the displayed values. Called by the poll loop.
  func tick() {
    guard phase == .running || phase == .paused else { return }
    for event in session.poll() {
      switch event {
      case .stepStarted(let step):
        if let cue = step.cue { cuePlayer.play(cue, label: step.label) }
        pushLiveActivity()
      case .finished:
        finish()
        return
      }
    }
    refreshDisplay()
  }

  /// Freezes the countdown. Does nothing unless running.
  func pause() {
    guard phase == .running else { return }
    // Flush a boundary crossed since the last poll so its cue is not delayed until resume.
    tick()
    guard phase == .running else { return }
    session.pause()
    phase = .paused
    refreshDisplay()
    pushLiveActivity()
  }

  /// Continues from the exact remaining time. Does nothing unless paused.
  func resume() {
    guard phase == .paused else { return }
    session.resume()
    phase = .running
    refreshDisplay()
    pushLiveActivity()
  }

  /// Shows the stop confirmation. The timer keeps running underneath.
  func requestStop() {
    guard phase == .running || phase == .paused else { return }
    isStopConfirmationPresented = true
  }

  /// Dismisses the stop confirmation and leaves the workout untouched.
  func cancelStop() {
    isStopConfirmationPresented = false
  }

  /// Ends the workout immediately and releases audio, the Live Activity, and the idle timer.
  func confirmStop() {
    isStopConfirmationPresented = false
    guard phase == .running || phase == .paused else { return }
    AppLog.run.notice("confirmStop")
    session.stop()
    phase = .stopped
    cleanUp()
    cuePlayer.teardown()
  }

  /// Releases everything this run holds when its screen goes away.
  ///
  /// Safe to call at any point and more than once. A finish sound that is still playing is
  /// allowed to end; its delayed teardown is already scheduled.
  func viewDidDisappear() {
    AppLog.run.notice(
      "viewDidDisappear: phase=\(String(describing: self.phase), privacy: .public)")
    if phase == .running || phase == .paused {
      session.stop()
      phase = .stopped
      cleanUp()
      cuePlayer.teardown()
    } else {
      cleanUp()
    }
  }

  private func finish() {
    AppLog.run.notice("finish")
    refreshDisplay()
    totalText = DurationFormatter.string(from: Int(session.snapshot().activeElapsed.rounded()))
    phase = .done
    cuePlayer.playFinish()
    cleanUp()
    let player = cuePlayer
    if finishTeardownDelay == .zero {
      player.teardown()
    } else {
      let delay = finishTeardownDelay
      Self.pendingFinishTeardown?.cancel()
      Self.pendingFinishTeardown = Task { @MainActor in
        try? await Task.sleep(for: delay)
        guard !Task.isCancelled else { return }
        Self.pendingFinishTeardown = nil
        player.teardown()
      }
    }
  }

  /// Stops polling, ends the Live Activity, and re-enables auto-lock exactly once.
  private func cleanUp() {
    pollTask?.cancel()
    pollTask = nil
    guard !hasCleanedUp else { return }
    hasCleanedUp = true
    cuePlayer.onInterruption = nil
    liveActivity.end()
    idleTimer.setIdleTimerDisabled(false)
  }

  private func refreshDisplay() {
    let snapshot = session.snapshot()
    guard let step = snapshot.step else { return }
    let countdown = DurationFormatter.string(from: snapshot.displayedRemainingSeconds)
    let next = RunStrings.next(snapshot.nextLabel ?? Schedule.finishLabel)
    if label != step.label { label = step.label }
    if countdownText != countdown { countdownText = countdown }
    if nextText != next { nextText = next }
  }

  /// Starts the activity on first use, then updates it.
  private func pushLiveActivity() {
    let now = clock.now()
    guard
      let state = WorkoutActivityState.make(
        from: session.snapshot(), schedule: schedule, now: now)
    else { return }
    if hasActivity {
      liveActivity.update(state)
    } else {
      hasActivity = true
      liveActivity.start(name: routineName, state: state)
    }
  }
}
