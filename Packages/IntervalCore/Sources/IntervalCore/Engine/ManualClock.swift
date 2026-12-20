//
//  ManualClock.swift
//  IntervalCore
//
//  Purpose: Test clock whose time only moves when told to.
//  Owner: T02 Contracts (plan.md 4.4)
//  Depends on: WorkoutClock
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// A clock for tests and previews that moves only through ``advance(by:)`` or ``set(_:)``.
///
/// Safe to share across threads; access is guarded by a lock.
public final class ManualClock: WorkoutClock, @unchecked Sendable {
  // @unchecked Sendable: `current` is only touched while `lock` is held.
  private let lock = NSLock()
  private var current: Date

  /// Creates a clock at the given time. Defaults to the Unix epoch plus one day so tests do
  /// not depend on the real date.
  public init(start: Date = Date(timeIntervalSince1970: 86_400)) {
    self.current = start
  }

  /// Returns the manually controlled time.
  public func now() -> Date {
    lock.lock()
    defer { lock.unlock() }
    return current
  }

  /// Moves time forward by `seconds`. A negative value moves time backwards; tests that do
  /// so are testing misuse.
  public func advance(by seconds: TimeInterval) {
    lock.lock()
    defer { lock.unlock() }
    current = current.addingTimeInterval(seconds)
  }

  /// Sets the time to an absolute date.
  public func set(_ date: Date) {
    lock.lock()
    defer { lock.unlock() }
    current = date
  }
}
