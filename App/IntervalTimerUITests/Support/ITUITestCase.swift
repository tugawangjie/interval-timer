//
//  ITUITestCase.swift
//  IntervalTimerUITests
//
//  Purpose: Base class that launches the app with deterministic hooks and supports relaunch.
//  Owner: T09 UI test infrastructure
//  Depends on: ITLaunchOptions, AccessibilityID
//  Must not import: n/a
//

import XCTest

/// Base class for UI tests.
///
/// Each test gets its own store file, kept across ``relaunch()`` so persistence can be checked.
@MainActor
class ITUITestCase: XCTestCase {
  /// The running app. Valid after ``launch(_:)``.
  private(set) var app = XCUIApplication()
  /// Store file used for every launch within one test.
  private(set) var storeURL = URL(fileURLWithPath: NSTemporaryDirectory())
  private var lastOptions = ITLaunchOptions()

  override func setUp() async throws {
    try await super.setUp()
    continueAfterFailure = false
    storeURL = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("it-\(UUID().uuidString).store")
  }

  override func tearDown() async throws {
    try? FileManager.default.removeItem(at: storeURL)
    try await super.tearDown()
  }

  /// Terminates any running instance and launches a fresh one with the given hooks.
  @MainActor
  func launch(_ options: ITLaunchOptions = ITLaunchOptions()) {
    lastOptions = options
    // A cold simulator occasionally starts the app with an empty window; a second launch recovers.
    for _ in 0..<2 {
      if app.state != .notRunning { app.terminate() }
      app = XCUIApplication()
      app.launchArguments = options.arguments(storeURL: storeURL)
      app.launch()
      let library = app.descendants(matching: .any).matching(
        NSPredicate(
          format: "identifier IN %@",
          [AccessibilityID.libraryList.identifier, AccessibilityID.libraryEmptyState.identifier])
      ).firstMatch
      if library.waitForExistence(timeout: 15) { return }
    }
  }

  /// Force-quits and relaunches against the same store, without resetting it.
  ///
  /// - Parameter options: Hooks for the new launch; defaults to the previous ones minus
  ///   `-resetStore` and `-fixture`, so existing data is kept and not re-seeded.
  @MainActor
  func relaunch(_ options: ITLaunchOptions? = nil) {
    var next = options ?? lastOptions
    if options == nil {
      next.resetStore = false
      next.fixture = nil
    }
    launch(next)
  }

  /// The element with this identifier, of any type.
  func element(_ id: AccessibilityID) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: id.identifier).firstMatch
  }

  /// The recorded cue log, for example `sound:bell:A,speak:B,finish`. Needs `-cueLog`.
  var cueLog: String { element(.cueLog).label }

  /// The recorded Live Activity calls. Needs `-fakeLiveActivity`.
  var liveActivityLog: String { element(.liveActivityLog).label }
}
