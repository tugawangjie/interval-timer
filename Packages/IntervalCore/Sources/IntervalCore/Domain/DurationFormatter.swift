//
//  DurationFormatter.swift
//  IntervalCore
//
//  Purpose: Formats whole seconds as the clock strings shown on every screen.
//  Owner: T03 Domain model
//  Depends on: none
//  Must not import: UIKit, SwiftUI, AVFoundation
//

/// Formats durations for display.
public enum DurationFormatter {
  /// Returns a clock string for a number of seconds.
  ///
  /// Under 10 minutes the form is `m:ss` ("0:05", "9:59"), from 10 minutes it is `mm:ss`
  /// ("10:00", "59:59"). One hour or more, reachable only by routine totals, uses `h:mm:ss`.
  /// Negative input is treated as zero, so the result is always well formed.
  /// - Parameter seconds: Whole seconds.
  /// - Returns: The formatted string.
  public static func string(from seconds: Int) -> String {
    let total = max(seconds, 0)
    let hours = total / 3600
    let minutes = (total % 3600) / 60
    let remainder = total % 60
    let secondsText = remainder < 10 ? "0\(remainder)" : "\(remainder)"
    if hours > 0 {
      let minutesText = minutes < 10 ? "0\(minutes)" : "\(minutes)"
      return "\(hours):\(minutesText):\(secondsText)"
    }
    return "\(minutes):\(secondsText)"
  }
}
