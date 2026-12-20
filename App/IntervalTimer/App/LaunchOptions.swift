//
//  LaunchOptions.swift
//  IntervalTimer
//
//  Purpose: Parsed launch arguments that switch on deterministic test hooks.
//  Owner: T02 Contracts (plan.md 4.9); parsing lands in T09
//  Depends on: none
//  Must not import: SwiftUI
//

import Foundation

/// Launch arguments read once at startup (plan.md 4.9).
///
/// These exist only to make tests deterministic; they never change product behavior.
public struct LaunchOptions: Equatable, Sendable {
  /// `-uiTesting`: disables animations and enables the other hooks.
  public var isUITesting: Bool
  /// `-storeURL <path>`: on-disk store at this file URL so a test can relaunch and check persistence.
  public var storeURL: URL?
  /// `-resetStore`: deletes the store and the "sample seeded" flag before launch.
  public var resetStore: Bool
  /// `-skipSample`: does not seed the sample routine.
  public var skipSample: Bool
  /// `-fixture <name>`: seeds a named routine fixture, for example `short`.
  public var fixture: String?
  /// `-cueLog`: uses a recording cue player and shows the hidden cue log element.
  public var cueLog: Bool
  /// `-fakeLiveActivity`: uses a recording Live Activity controller.
  public var fakeLiveActivity: Bool

  /// Creates options directly, mainly for tests. Every flag defaults to off.
  public init(
    isUITesting: Bool = false, storeURL: URL? = nil, resetStore: Bool = false,
    skipSample: Bool = false, fixture: String? = nil, cueLog: Bool = false,
    fakeLiveActivity: Bool = false
  ) {
    self.isUITesting = isUITesting
    self.storeURL = storeURL
    self.resetStore = resetStore
    self.skipSample = skipSample
    self.fixture = fixture
    self.cueLog = cueLog
    self.fakeLiveActivity = fakeLiveActivity
  }

  /// Parses a process argument list such as `ProcessInfo.processInfo.arguments`.
  ///
  /// Final behavior (task T09): unknown arguments are ignored, and a value flag with no value
  /// (`-storeURL` as the last argument) is treated as absent.
  /// - Note: This is a stub that returns all defaults until task T09.
  public init(arguments: [String]) {
    // TODO(T09): parse the arguments in plan.md 4.9.
    self.init()
  }
}
