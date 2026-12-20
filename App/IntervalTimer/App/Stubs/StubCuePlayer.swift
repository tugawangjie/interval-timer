//
//  StubCuePlayer.swift
//  IntervalTimer
//
//  Purpose: Silent placeholder cue player until AudioCueService lands.
//  Owner: T02 Contracts (plan.md 4.9); replaced by T05
//  Depends on: CuePlaying
//  Must not import: n/a
//

import IntervalCore

/// A ``CuePlaying`` that does nothing. Placeholder until `AudioCueService` (T05) is wired in.
@MainActor
final class StubCuePlayer: CuePlaying {
  /// Stored but never called, because a stub is never interrupted.
  var onInterruption: (@MainActor @Sendable () -> Void)?

  /// Does nothing.
  func prepare() throws {}
  /// Does nothing.
  func play(_ cue: Cue, label: String) {}
  /// Does nothing.
  func playFinish() {}
  /// Does nothing.
  func teardown() {}
}
