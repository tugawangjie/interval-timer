//
//  AudioSessionConfiguring.swift
//  IntervalTimer
//
//  Purpose: Thin seam over AVAudioSession so tests can assert the category and option sequence.
//  Owner: T02 Contracts (plan.md 4.6)
//  Depends on: AVFoundation
//  Must not import: SwiftUI
//

import AVFoundation

/// The subset of `AVAudioSession` that the cue service uses.
///
/// Tests substitute a recording fake and assert the exact sequence for AC 9 and AC 10:
/// `.playback` with `[.mixWithOthers]`, then `[.mixWithOthers, .duckOthers]` during a cue,
/// then `[.mixWithOthers]` again.
public protocol AudioSessionConfiguring: Sendable {
  /// Sets the category and options. Takes effect for the next activation.
  /// - Throws: When the system rejects the combination.
  func setCategory(_ category: AVAudioSession.Category, options: AVAudioSession.CategoryOptions)
    throws

  /// Activates or deactivates the session.
  ///
  /// Deactivating with `.notifyOthersOnDeactivation` tells other apps to restore their volume.
  /// - Throws: When activation fails, for example during a phone call.
  func setActive(_ active: Bool, options: AVAudioSession.SetActiveOptions) throws
}
