//
//  RoutineSpec.swift
//  IntervalCore
//
//  Purpose: Value type for a whole routine, used by the editor, library, and engine.
//  Owner: T02 Contracts (plan.md 4.2), multiple cycles (ADR 0002)
//  Depends on: IntervalSpec, CycleSpec
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// A saved or in-progress workout routine.
///
/// Execution order (Spec: Domain model): warmup once, then each entry of ``cycles`` in order
/// with its own repeat count, then cooldown once. Values are drafts and may be invalid until
/// checked by ``Validation``.
/// - Note: `totalDuration` excludes the get-ready countdown.
public struct RoutineSpec: Codable, Hashable, Sendable, Identifiable {
  /// Stable identity used to find the routine in the store.
  public var id: UUID
  /// Display name. Same 1-30 character rule as labels (see ``Limits/labelLength``).
  public var name: String
  /// Optional interval run once before the first cycle. `nil` means no warmup.
  public var warmup: IntervalSpec?
  /// Ordered cycles. Valid count is ``Limits/cyclesPerRoutine``.
  public var cycles: [CycleSpec]
  /// Optional interval run once after the last cycle. `nil` means no cooldown.
  public var cooldown: IntervalSpec?

  /// Creates a routine from a list of cycles. A new random `id` is used when none is given.
  public init(
    id: UUID = UUID(),
    name: String,
    warmup: IntervalSpec? = nil,
    cycles: [CycleSpec],
    cooldown: IntervalSpec? = nil
  ) {
    self.id = id
    self.name = name
    self.warmup = warmup
    self.cycles = cycles
    self.cooldown = cooldown
  }

  /// Creates a single-cycle routine, the shape every routine had before multiple cycles.
  ///
  /// Equivalent to passing one unnamed ``CycleSpec`` holding `cycle` and `cycleCount`.
  public init(
    id: UUID = UUID(),
    name: String,
    warmup: IntervalSpec? = nil,
    cycle: [IntervalSpec],
    cycleCount: Int,
    cooldown: IntervalSpec? = nil
  ) {
    self.init(
      id: id, name: name, warmup: warmup,
      cycles: [CycleSpec(intervals: cycle, repeatCount: cycleCount)], cooldown: cooldown)
  }

  /// The intervals of the first cycle; empty when there are no cycles.
  ///
  /// Convenience for single-cycle code. Setting it creates a first cycle (repeat count 1)
  /// when none exists. Multi-cycle code should use ``cycles`` directly.
  public var cycle: [IntervalSpec] {
    get { cycles.first?.intervals ?? [] }
    set {
      if cycles.isEmpty {
        cycles = [CycleSpec(intervals: newValue, repeatCount: 1)]
      } else {
        cycles[0].intervals = newValue
      }
    }
  }

  /// The repeat count of the first cycle; 0 when there are no cycles.
  ///
  /// Convenience for single-cycle code. Setting it creates a first cycle with no intervals
  /// when none exists.
  public var cycleCount: Int {
    get { cycles.first?.repeatCount ?? 0 }
    set {
      if cycles.isEmpty {
        cycles = [CycleSpec(intervals: [], repeatCount: newValue)]
      } else {
        cycles[0].repeatCount = newValue
      }
    }
  }
}
