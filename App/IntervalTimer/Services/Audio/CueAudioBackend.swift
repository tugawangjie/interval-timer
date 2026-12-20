//
//  CueAudioBackend.swift
//  IntervalTimer
//
//  Purpose: Factory seam for the players and synthesizer the cue service drives.
//  Owner: T05 Audio cue service
//  Depends on: CueSoundPlaying, CueSpeaking, KeepAlivePlaying
//  Must not import: SwiftUI
//

import IntervalCore

/// Creates the audio objects used by ``AudioCueService``.
@MainActor
protocol CueAudioBackend {
  /// Loads and prepares the sound whose file base name is `name`.
  /// - Returns: `nil` when the file is missing or cannot be decoded.
  func loadSound(named name: String) -> (any CueSoundPlaying)?

  /// Creates the silent keep-alive loop.
  func makeKeepAlive() -> any KeepAlivePlaying

  /// Creates the speech synthesizer wrapper.
  func makeSpeaker() -> any CueSpeaking
}
