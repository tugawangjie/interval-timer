//
//  SoundID.swift
//  IntervalCore
//
//  Purpose: Names the bundled cue sounds.
//  Owner: T02 Contracts (plan.md 4.2)
//  Depends on: none
//  Must not import: UIKit, SwiftUI, AVFoundation
//

/// A built-in cue sound from the bundled library.
///
/// Spec: Sound library. The raw value is also the base name of the audio file in
/// `Resources/Sounds`, so renaming a case means renaming its file.
/// The finish sound is not a case; it is not selectable by the user.
public enum SoundID: String, CaseIterable, Codable, Sendable {
  /// A single bell strike.
  case bell
  /// A boxing round bell.
  case boxingBell
  /// A single short beep.
  case beep
  /// Two short beeps.
  case doubleBeep
  /// A referee whistle.
  case whistle
  /// A deep gong.
  case gong
  /// A soft chime.
  case chime
  /// A hand clap.
  case clap
}
