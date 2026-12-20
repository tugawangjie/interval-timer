//
//  RecordingCuePlayer.swift
//  IntervalTimer
//
//  Purpose: Cue player that records fired cues instead of playing audio, for `-cueLog`.
//  Owner: T09 UI test infrastructure (plan.md 4.9)
//  Depends on: CuePlaying, Cue
//  Must not import: SwiftUI, AVFoundation
//

import IntervalCore
import Observation

/// A ``CuePlaying`` that appends one entry per cue to ``entries`` and makes no sound.
///
/// Entry formats: `sound:<soundID>:<label>`, `speak:<label>`, `finish`.
@MainActor
@Observable
public final class RecordingCuePlayer: CuePlaying {
  /// Fired cues in order.
  public private(set) var entries: [String] = []
  /// Stored but never called, because nothing interrupts a recorder.
  @ObservationIgnored public var onInterruption: (@MainActor @Sendable () -> Void)?

  /// Creates an empty recorder.
  public init() {}

  /// The entries joined with commas, as shown in the hidden `cue.log` element.
  public var log: String { entries.joined(separator: ",") }

  /// Does nothing.
  public func prepare() throws {}

  /// Records the cue.
  public func play(_ cue: Cue, label: String) {
    switch cue {
    case .sound(let sound): entries.append("sound:\(sound.rawValue):\(label)")
    case .speak: entries.append("speak:\(label)")
    }
  }

  /// Records `finish`.
  public func playFinish() {
    entries.append("finish")
  }

  /// Does nothing.
  public func teardown() {}
}
