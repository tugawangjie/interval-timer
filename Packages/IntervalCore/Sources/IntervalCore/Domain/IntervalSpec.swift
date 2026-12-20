//
//  IntervalSpec.swift
//  IntervalCore
//
//  Purpose: Value type for one interval (warmup, cycle member, or cooldown).
//  Owner: T02 Contracts (plan.md 4.2)
//  Depends on: Cue
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// One timed interval with a label and a cue.
///
/// This is a plain draft value; it may be invalid until ``Validation`` says otherwise.
public struct IntervalSpec: Codable, Hashable, Sendable, Identifiable {
  /// Stable identity, used by the editor for list reordering. Not shown to the user.
  public var id: UUID
  /// Text shown on the run screen and spoken by ``Cue/speak``.
  ///
  /// Validation trims surrounding whitespace before checking length (see ``Limits/labelLength``),
  /// but the stored value is left exactly as typed.
  public var label: String
  /// Length of the interval in whole seconds. Valid range is ``Limits/duration``.
  public var duration: Int
  /// What fires when the interval starts.
  public var cue: Cue

  /// Creates an interval. A new random `id` is used when none is given.
  public init(id: UUID = UUID(), label: String, duration: Int, cue: Cue) {
    self.id = id
    self.label = label
    self.duration = duration
    self.cue = cue
  }
}
