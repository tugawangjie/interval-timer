//
//  AppEnvironment.swift
//  IntervalTimer
//
//  Purpose: Dependency container handing services to features.
//  Owner: T09 UI test infrastructure (plan.md 4.9); real services swapped in at the end of Wave 1
//  Depends on: LaunchOptions, CuePlaying, LiveActivityControlling, IdleTimerControlling, RoutineStoring, WorkoutClock
//  Must not import: n/a
//

import Foundation
import IntervalCore
import SwiftData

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
  /// Recording fakes and log views, present only for the matching launch arguments.
  public let testHooks: TestHooks

  /// Creates an environment from explicit services.
  public init(
    launchOptions: LaunchOptions,
    clock: any WorkoutClock,
    routineStore: any RoutineStoring,
    cuePlayer: any CuePlaying,
    liveActivity: any LiveActivityControlling,
    idleTimer: any IdleTimerControlling,
    testHooks: TestHooks? = nil
  ) {
    self.launchOptions = launchOptions
    self.clock = clock
    self.routineStore = routineStore
    self.cuePlayer = cuePlayer
    self.liveActivity = liveActivity
    self.idleTimer = idleTimer
    self.testHooks = testHooks ?? TestHooks(options: LaunchOptions())
  }

  /// Builds the environment for the given launch options.
  ///
  /// Applies the test hooks of plan.md 4.9: deletes the store file on `-resetStore`, swaps in
  /// recording fakes for `-cueLog` and `-fakeLiveActivity`, disables animations under
  /// `-uiTesting`, and seeds the `-fixture` routine.
  /// The store lives at `-storeURL` when given, in memory under `-uiTesting` without one, and in the
  /// default on-disk location otherwise. The sample routine is seeded once unless `-skipSample`.
  public static func make(launchOptions: LaunchOptions) -> AppEnvironment {
    if launchOptions.isUITesting {
      TestHooks.disableAnimations()
    }
    if launchOptions.resetStore, let storeURL = launchOptions.storeURL {
      try? FileManager.default.removeItem(at: storeURL)
    }
    let hooks = TestHooks(options: launchOptions)
    let store = makeStore(for: launchOptions)
    if let name = launchOptions.fixture, let fixture = FixtureRoutines.routine(named: name) {
      try? store.save(fixture)
    }
    return AppEnvironment(
      launchOptions: launchOptions,
      clock: SystemClock(),
      routineStore: store,
      cuePlayer: hooks.cuePlayer ?? AudioCueService(),
      liveActivity: hooks.liveActivity ?? ActivityKitController(),
      idleTimer: UIKitIdleTimerController(),
      testHooks: hooks
    )
  }

  /// Builds the routine store for the launch options, falling back to memory if the file store fails.
  private static func makeStore(for options: LaunchOptions) -> RoutineStore {
    let mode: PersistenceMode =
      options.storeURL.map { .onDiskAt($0) } ?? (options.isUITesting ? .inMemory : .onDisk)
    // SwiftData does not create the parent directory, and a fresh install has no Application Support.
    switch mode {
    case .onDisk:
      _ = try? FileManager.default.url(
        for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
    case .onDiskAt(let url):
      try? FileManager.default.createDirectory(
        at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    case .inMemory:
      break
    }
    guard let container = try? ModelContainer.routines(mode: mode) else {
      // An unreadable store file must not stop the app from launching.
      return makeMemoryStore(skipSample: options.skipSample)
    }
    if !options.skipSample {
      try? SampleSeeder.seedIfNeeded(container: container)
    }
    return RoutineStore(container: container)
  }

  private static func makeMemoryStore(skipSample: Bool) -> RoutineStore {
    guard let container = try? ModelContainer.routines(mode: .inMemory) else {
      fatalError("In-memory SwiftData container could not be created")
    }
    if !skipSample {
      try? SampleSeeder.seedIfNeeded(container: container)
    }
    return RoutineStore(container: container)
  }
}
