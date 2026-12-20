//
//  CueSpeaking.swift
//  IntervalTimer
//
//  Purpose: Seam over text-to-speech so tests need no synthesizer.
//  Owner: T05 Audio cue service
//  Depends on: none
//  Must not import: SwiftUI
//

/// Speaks short phrases through the app audio session.
@MainActor
protocol CueSpeaking: AnyObject {
  /// Speaks `text` and calls `onFinish` exactly once, also when speech is cancelled.
  func speak(_ text: String, onFinish: @escaping @MainActor () -> Void)

  /// Stops any speech immediately.
  func stop()
}
