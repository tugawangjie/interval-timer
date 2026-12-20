//
//  CuePlaying.swift
//  IntervalTimer
//
//  Purpose: Contract for firing interval cues so view models can use fakes.
//  Owner: T02 Contracts (plan.md 4.6)
//  Depends on: Cue
//  Must not import: SwiftUI
//

import IntervalCore

/// Plays the audible cues of a workout.
///
/// The real implementation (`AudioCueService`, task T05) is the only type that touches
/// `AVAudioSession`, `AVAudioPlayer`, and `AVSpeechSynthesizer`. Spec: Audio and background behavior.
@MainActor
public protocol CuePlaying: AnyObject {
  /// Called when the system interrupts audio (phone call, Siri) so the workout can auto-pause.
  ///
  /// Invoked on the main actor. When the interruption ends nothing is invoked and the
  /// workout is not resumed; the user resumes manually.
  var onInterruption: (@MainActor @Sendable () -> Void)? { get set }

  /// Configures the audio session, preloads sounds, and starts background keep-alive.
  ///
  /// Safe to call more than once; later calls do nothing while prepared.
  /// - Throws: When the audio session cannot be configured. The workout should still run.
  func prepare() throws

  /// Fires the cue of an interval that just started.
  ///
  /// `.sound` plays only that sound and ignores `label`. `.speak` speaks only `label` and
  /// plays no sound file. Other audio is ducked while the cue plays and restored afterwards;
  /// it is never stopped. Does nothing before ``prepare()`` or after ``teardown()``.
  func play(_ cue: Cue, label: String)

  /// Plays the distinct finish sound for a completed routine. Same ducking rules as ``play(_:label:)``.
  func playFinish()

  /// Stops keep-alive and deactivates the session, telling other apps to resume full volume.
  ///
  /// Safe to call without a prior ``prepare()`` and safe to call twice.
  func teardown()
}
