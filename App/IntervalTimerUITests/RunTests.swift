//
//  RunTests.swift
//  IntervalTimerUITests
//
//  Purpose: End-to-end tests of the run screen against the short fixture (AC 3, 4, 5, 6, 7, 11).
//  Owner: T12 Run feature
//  Depends on: ITUITestCase, LibraryScreen, RunScreen, DoneScreen
//  Must not import: n/a
//

import XCTest

/// The short fixture runs for 3 s of get-ready plus 8 s of intervals.
final class RunTests: ITUITestCase {
  private static let expectedCues =
    "sound:bell:Warmup,sound:bell:A,speak:B,sound:bell:A,speak:B,sound:chime:Cooldown,finish"

  private var run: RunScreen { RunScreen(app: app) }
  private var done: DoneScreen { DoneScreen(app: app) }

  @MainActor
  private func launchAndStart(
    cueLog: Bool = false, fakeLiveActivity: Bool = false, animated: Bool = false
  ) {
    launch(
      ITLaunchOptions(
        fixture: "short", cueLog: cueLog, fakeLiveActivity: fakeLiveActivity,
        animated: animated))
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.row(0).waitForExistence(timeout: 20))
    library.openDetail(row: 0)
    XCTAssertTrue(element(.libraryDetailStart).waitForExistence(timeout: 10))
    library.tapDetailStart()
    XCTAssertTrue(run.isShowing(timeout: 20))
  }

  /// Waits until the element's label equals the value.
  @MainActor
  private func waitForLabel(_ element: XCUIElement, _ value: String, timeout: TimeInterval = 8)
    -> Bool
  {
    let predicate = NSPredicate(format: "label == %@", value)
    return XCTWaiter().wait(
      for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout)
      == .completed
  }

  /// Whether the element's label stays equal to the value for the whole duration.
  @MainActor
  private func labelStays(_ element: XCUIElement, _ value: String, for duration: TimeInterval)
    -> Bool
  {
    let predicate = NSPredicate(format: "label != %@", value)
    return XCTWaiter().wait(
      for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: duration)
      == .timedOut
  }

  /// With animations on, as on a device, the run screen must stay up after Start (device bug).
  @MainActor
  func test_run_staysOpenAfterStartWithAnimations() {
    launchAndStart(animated: true)
    Thread.sleep(forTimeInterval: 4)
    XCTAssertTrue(run.isShowing(timeout: 1))
  }

  @MainActor
  func test_run_playsStepsInOrderAndShowsDone() {
    launchAndStart(cueLog: true)

    XCTAssertTrue(done.isShowing())

    XCTAssertEqual(cueLog, Self.expectedCues)
  }

  @MainActor
  func test_run_showsMatchingLabelAndNextAtEveryPausedSample() {
    launchAndStart()
    let expectedNext: [String: Set<String>] = [
      "Get ready": ["Next: Warmup"], "Warmup": ["Next: A"], "A": ["Next: B"],
      "B": ["Next: A", "Next: Cooldown"], "Cooldown": ["Next: Finish"],
    ]
    var samples = 0

    // Pausing freezes the screen, so label and next are read at one consistent instant.
    while run.pauseButton.exists && samples < 4 {
      run.tapPause()
      guard run.resumeButton.waitForExistence(timeout: 2) else { break }
      let label = run.label.label
      XCTAssertTrue(
        expectedNext[label]?.contains(run.next.label) == true,
        "\(label) was followed by \(run.next.label)")
      samples += 1
      run.tapResume()
    }

    XCTAssertGreaterThan(samples, 0)
  }

  @MainActor
  func test_pause_freezesCountdownAndDoneTotalExcludesPause() {
    launchAndStart()

    run.tapPause()
    XCTAssertTrue(run.resumeButton.waitForExistence(timeout: 2))
    let frozen = run.countdown.label
    XCTAssertTrue(labelStays(run.countdown, frozen, for: 3))
    run.tapResume()
    XCTAssertTrue(run.pauseButton.waitForExistence(timeout: 2))

    XCTAssertTrue(done.isShowing())
    XCTAssertEqual(done.total.label, "0:08")
  }

  @MainActor
  func test_stop_cancelKeepsTimerRunning() {
    launchAndStart()

    run.stopAndCancel()

    XCTAssertTrue(run.countdown.waitForExistence(timeout: 2))
    XCTAssertFalse(labelStays(run.countdown, run.countdown.label, for: 2))
    XCTAssertTrue(done.isShowing())
  }

  @MainActor
  func test_stop_confirmReturnsToLibrary() {
    launchAndStart(cueLog: true)

    run.stopAndConfirm()

    XCTAssertTrue(LibraryScreen(app: app).row(0).waitForExistence(timeout: 5))
    XCTAssertFalse(run.countdown.exists)
    XCTAssertFalse(cueLog.contains("finish"))
  }

  @MainActor
  func test_doneBack_returnsToLibrary() {
    launchAndStart()
    XCTAssertTrue(done.isShowing())

    done.tapBack()

    XCTAssertTrue(LibraryScreen(app: app).row(0).waitForExistence(timeout: 5))
  }

  @MainActor
  func test_liveActivity_logsStartUpdatesPauseAndEnd() {
    launchAndStart(fakeLiveActivity: true)

    run.tapPause()
    XCTAssertTrue(run.resumeButton.waitForExistence(timeout: 2))
    run.tapResume()
    XCTAssertTrue(done.isShowing())

    // A starved poll loop may skip a one-second step by design, so only the ends are exact.
    let log = liveActivityLog
    XCTAssertTrue(
      log.hasPrefix(
        "start:Short:Get ready,update:Get ready:paused,update:Get ready:running,"
          + "update:Warmup:running,"), log)
    XCTAssertTrue(log.hasSuffix("update:Cooldown:running,end"), log)
  }
}
