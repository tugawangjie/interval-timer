//
//  AppLog.swift
//  IntervalTimer
//
//  Purpose: Shared os.Logger instances for run, audio, and Live Activity diagnostics.
//  Owner: T12 Run feature
//  Depends on: none
//  Must not import: SwiftUI
//

import os

/// Loggers for field diagnostics, readable with Console.app or `devicectl --console`.
///
/// Never log routine names, labels, or other user content; counts and states only.
enum AppLog {
  private static let subsystem = "com.tuga.intervaltimer"

  /// Run screen and view model lifecycle, and cover presentation.
  static let run = Logger(subsystem: subsystem, category: "run")
  /// Audio session, sounds, and interruptions.
  static let audio = Logger(subsystem: subsystem, category: "audio")
  /// ActivityKit requests and updates.
  static let liveActivity = Logger(subsystem: subsystem, category: "liveactivity")
}
