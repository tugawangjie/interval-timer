//
//  ValidationIssue.swift
//  IntervalCore
//
//  Purpose: Structured description of one invalid field.
//  Owner: T02 Contracts (plan.md 4.2)
//  Depends on: none
//  Must not import: UIKit, SwiftUI, AVFoundation
//

/// One problem found in a routine draft.
///
/// Issues are data, not a boolean, so the editor can highlight the exact field and show a
/// reason next to it (Spec: Routine editor, invalid fields are highlighted).
public struct ValidationIssue: Hashable, Sendable {
  /// Which interval an issue refers to.
  public enum Slot: Hashable, Sendable {
    /// The optional warmup interval.
    case warmup
    /// The interval at zero-based `index` inside the cycle at zero-based position `cycle`
    /// in ``RoutineSpec/cycles``.
    case cycle(cycle: Int, index: Int)
    /// The optional cooldown interval.
    case cooldown

    /// An interval of the first cycle. Shorthand for `.cycle(cycle: 0, index: index)`, kept so
    /// single-cycle code reads as it did before multiple cycles.
    public static func cycle(index: Int) -> Slot { .cycle(cycle: 0, index: index) }
  }

  /// Which part of an interval an issue refers to.
  public enum IntervalField: Hashable, Sendable {
    /// The interval label.
    case label
    /// The interval duration.
    case duration
  }

  /// The routine field an issue refers to (the "field path").
  public enum Field: Hashable, Sendable {
    /// The routine name.
    case name
    /// The number of cycles in the routine (zero or too many). See ``Limits/cyclesPerRoutine``.
    case cycles
    /// The optional name of the cycle at this zero-based position. Only ``Reason/tooLong``
    /// is reported; a blank name means unnamed.
    case cycleName(cycle: Int)
    /// The repeat count of the cycle at this zero-based position.
    case cycleCount(cycle: Int)
    /// The number of intervals in the cycle at this zero-based position (zero or too many).
    case cycleIntervals(cycle: Int)
    /// A field of one interval.
    case interval(Slot, IntervalField)
  }

  /// Why a field is invalid.
  public enum Reason: Hashable, Sendable {
    /// Text is empty, or only whitespace after trimming.
    case empty
    /// Text is longer than the maximum after trimming.
    case tooLong
    /// A number is below the minimum of its range.
    case belowMinimum
    /// A number is above the maximum of its range.
    case aboveMaximum
  }

  /// The invalid field.
  public let field: Field
  /// Why it is invalid.
  public let reason: Reason

  /// Creates an issue.
  public init(field: Field, reason: Reason) {
    self.field = field
    self.reason = reason
  }
}
