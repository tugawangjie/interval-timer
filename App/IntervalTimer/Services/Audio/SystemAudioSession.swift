//
//  SystemAudioSession.swift
//  IntervalTimer
//
//  Purpose: Real AudioSessionConfiguring backed by the shared AVAudioSession.
//  Owner: T05 Audio cue service
//  Depends on: AudioSessionConfiguring
//  Must not import: SwiftUI
//

import AVFoundation

/// Forwards session configuration to `AVAudioSession.sharedInstance()`.
struct SystemAudioSession: AudioSessionConfiguring {
  /// Sets the category and options on the shared session.
  func setCategory(_ category: AVAudioSession.Category, options: AVAudioSession.CategoryOptions)
    throws
  {
    try AVAudioSession.sharedInstance().setCategory(category, mode: .default, options: options)
  }

  /// Activates or deactivates the shared session.
  func setActive(_ active: Bool, options: AVAudioSession.SetActiveOptions) throws {
    try AVAudioSession.sharedInstance().setActive(active, options: options)
  }
}
