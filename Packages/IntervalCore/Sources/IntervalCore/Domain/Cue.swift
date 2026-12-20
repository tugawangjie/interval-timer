//
//  Cue.swift
//  IntervalCore
//
//  Purpose: Describes what plays when an interval starts.
//  Owner: T02 Contracts (plan.md 4.2)
//  Depends on: SoundID
//  Must not import: UIKit, SwiftUI, AVFoundation
//

/// What fires at the start of an interval.
///
/// Spec: Domain model. Exactly one of the two cases applies per interval, so an interval
/// never plays a sound and speaks at the same time.
public enum Cue: Codable, Hashable, Sendable {
  /// Plays the given bundled sound. The interval label is not spoken.
  case sound(SoundID)
  /// Speaks the interval label with text-to-speech. No sound file is played.
  case speak
}
