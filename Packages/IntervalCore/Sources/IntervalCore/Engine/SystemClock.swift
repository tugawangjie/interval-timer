//
//  SystemClock.swift
//  IntervalCore
//
//  Purpose: Production clock backed by the system date.
//  Owner: T02 Contracts (plan.md 4.4)
//  Depends on: WorkoutClock
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// The real clock used by the app.
public struct SystemClock: WorkoutClock {
  /// Creates the system clock.
  public init() {}

  /// Returns `Date()`.
  public func now() -> Date { Date() }
}
