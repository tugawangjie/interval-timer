//
//  StubIdleTimerController.swift
//  IntervalTimer
//
//  Purpose: Placeholder idle timer controller until the run feature lands.
//  Owner: T02 Contracts (plan.md 4.9); replaced by T12
//  Depends on: IdleTimerControlling
//  Must not import: n/a
//

/// An ``IdleTimerControlling`` that does nothing. Placeholder until T12.
@MainActor
final class StubIdleTimerController: IdleTimerControlling {
  /// Does nothing.
  func setIdleTimerDisabled(_ disabled: Bool) {}
}
