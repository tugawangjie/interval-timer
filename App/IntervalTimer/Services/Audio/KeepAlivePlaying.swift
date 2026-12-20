//
//  KeepAlivePlaying.swift
//  IntervalTimer
//
//  Purpose: Seam over the silent background keep-alive loop.
//  Owner: T05 Audio cue service
//  Depends on: none
//  Must not import: SwiftUI
//

/// A silent looping signal that keeps the app running while the screen is locked.
@MainActor
protocol KeepAlivePlaying: AnyObject {
  /// Starts looping silence. Does nothing if already running.
  func start()

  /// Stops the loop. Does nothing if not running.
  func stop()
}
