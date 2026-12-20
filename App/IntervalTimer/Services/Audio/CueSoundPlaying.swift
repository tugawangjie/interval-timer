//
//  CueSoundPlaying.swift
//  IntervalTimer
//
//  Purpose: Seam over one preloaded cue sound so tests need no audio hardware.
//  Owner: T05 Audio cue service
//  Depends on: none
//  Must not import: SwiftUI
//

/// A preloaded sound that can be played to completion.
@MainActor
protocol CueSoundPlaying: AnyObject {
  /// Starts playback from the beginning and calls `onFinish` exactly once.
  ///
  /// If the sound is already playing, the earlier playback is stopped and its `onFinish`
  /// is called first, so callers can count active cues without drift.
  /// `onFinish` is also called when playback cannot start.
  func play(onFinish: @escaping @MainActor () -> Void)

  /// Stops playback without calling a pending `onFinish`.
  func stop()
}
