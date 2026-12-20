//
//  CycleSpec.swift
//  IntervalCore
//
//  Purpose: Value type for one repeated block of intervals inside a routine.
//  Owner: Multiple cycles (ADR 0002, plan.md 4.2)
//  Depends on: IntervalSpec, Limits
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// A block of intervals that repeats as a unit, for example "30s on, 30s off, five times".
///
/// A routine runs its cycles in order (Spec: Domain model). The running time of a cycle is
/// derived, never stored: see ``roundDuration`` and ``duration``. "Five minutes of a one minute
/// cycle" is therefore a ``repeatCount`` of 5. Values are drafts and may be invalid until checked
/// by ``Validation``.
public struct CycleSpec: Codable, Hashable, Sendable, Identifiable {
  /// Stable identity, used by the editor for list reordering. Not shown to the user.
  public var id: UUID
  /// Optional display name such as "Sprints". `nil` or blank means unnamed; the UI then shows
  /// a positional title like "Cycle 2". Length is limited by ``Limits/labelLength`` after trimming.
  public var name: String?
  /// Ordered intervals run once per round. Valid count is ``Limits/intervalsPerCycle``.
  public var intervals: [IntervalSpec]
  /// How many rounds the block repeats. Valid range is ``Limits/repeatCount``.
  public var repeatCount: Int

  /// Creates a cycle. A new random `id` is used when none is given.
  public init(
    id: UUID = UUID(), name: String? = nil, intervals: [IntervalSpec], repeatCount: Int
  ) {
    self.id = id
    self.name = name
    self.intervals = intervals
    self.repeatCount = repeatCount
  }

  /// Seconds of one round: the sum of the interval durations.
  public var roundDuration: Int {
    intervals.reduce(0) { $0 + $1.duration }
  }

  /// Seconds of the whole block: ``roundDuration`` times ``repeatCount``.
  ///
  /// A repeat count below 1 counts as zero rounds so drafts never produce a negative total.
  public var duration: Int {
    roundDuration * max(repeatCount, 0)
  }
}
