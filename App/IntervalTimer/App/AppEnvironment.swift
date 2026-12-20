//
//  AppEnvironment.swift
//  IntervalTimer
//
//  Purpose: Dependency container handing services to features.
//  Owner: T02 Contracts (plan.md 4.9); real services swapped in at the end of Wave 1
//  Depends on: LaunchOptions, CuePlaying, LiveActivityControlling, IdleTimerControlling, RoutineStoring, WorkoutClock
//  Must not import: n/a
//

import IntervalCore

/// The services a feature may use, chosen once at launch.
///
/// Dependencies point downward only: features use these protocols, never concrete services.
@MainActor
public struct AppEnvironment {
  /// Options the environment was built from.
  public let launchOptions: LaunchOptions
  /// Time source for workout sessions.
  public let clock: any WorkoutClock
  /// Routine persistence.
  public let routineStore: any RoutineStoring
  /// Audible cues.
  public let cuePlayer: any CuePlaying
  /// Lock screen and Dynamic Island.
  public let liveActivity: any LiveActivityControlling
  /// Screen auto-lock control.
  public let idleTimer: any IdleTimerControlling

  /// Creates an environment from explicit services.
  public init(
    launchOptions: LaunchOptions,
    clock: any WorkoutClock,
    routineStore: any RoutineStoring,
    cuePlayer: any CuePlaying,
    liveActivity: any LiveActivityControlling,
    idleTimer: any IdleTimerControlling
  ) {
    self.launchOptions = launchOptions
    self.clock = clock
    self.routineStore = routineStore
    self.cuePlayer = cuePlayer
    self.liveActivity = liveActivity
    self.idleTimer = idleTimer
  }

  /// Builds the environment for the given launch options.
  ///
  /// - Note: Every service is a no-op stub until the owning task lands; the coordinator
  ///   swaps in the real ones (`AudioCueService`, `ActivityKitController`, `RoutineStore`).
  public static func make(launchOptions: LaunchOptions) -> AppEnvironment {
    // TODO(T09): choose fakes from launch options; coordinator swaps in real services.
    AppEnvironment(
      launchOptions: launchOptions,
      clock: SystemClock(),
      routineStore: StubRoutineStore(),
      cuePlayer: StubCuePlayer(),
      liveActivity: StubLiveActivityController(),
      idleTimer: StubIdleTimerController()
    )
  }
}
