//
//  IntervalRecord.swift
//  IntervalCore
//
//  Purpose: SwiftData record for one interval of a routine.
//  Owner: T07 Persistence and sample seeding (plan.md 4.5)
//  Depends on: IntervalSpec, Cue, SoundID
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation
import SwiftData

/// The stored form of an ``IntervalSpec``.
///
/// Only the persistence layer touches this type; views and the editor use ``IntervalSpec``.
@Model
public final class IntervalRecord {
  /// Identity copied from ``IntervalSpec/id``.
  public var id: UUID
  /// Text stored exactly as typed.
  public var label: String
  /// Length in whole seconds.
  public var duration: Int
  /// Position inside the cycle; relationships are unordered, so order is stored explicitly.
  ///
  /// Warmup and cooldown records use 0.
  public var sortIndex: Int
  /// Zero-based position of the owning cycle in ``RoutineSpec/cycles``.
  ///
  /// Warmup and cooldown records use 0. The default of 0 is what lets a store written before
  /// multiple cycles open with a lightweight migration: every old cycle interval lands in
  /// cycle 0 (ADR 0002).
  public var cycleIndex: Int = 0
  /// Which part of the routine this interval is, as a ``Role`` raw value.
  public var roleRaw: Int
  /// The owning routine.
  public var routine: RoutineRecord?
  /// Raw value of the ``SoundID`` to play, or `nil` when the cue speaks the label.
  public var cueSoundRaw: String?

  /// The part of a routine an interval belongs to.
  public enum Role: Int, Sendable {
    /// Runs once before the cycle.
    case warmup
    /// Repeats each round.
    case cycle
    /// Runs once after the last round.
    case cooldown
  }

  /// Creates a record from a spec in the given role, cycle, and position.
  public init(_ spec: IntervalSpec, role: Role, sortIndex: Int, cycleIndex: Int = 0) {
    self.cycleIndex = cycleIndex
    self.roleRaw = role.rawValue
    self.id = spec.id
    self.label = spec.label
    self.duration = spec.duration
    self.sortIndex = sortIndex
    switch spec.cue {
    case .sound(let sound): self.cueSoundRaw = sound.rawValue
    case .speak: self.cueSoundRaw = nil
    }
  }

  /// The value form of this record.
  ///
  /// An unrecognized stored sound falls back to ``SoundID/bell`` so a bad row never blocks loading.
  public var spec: IntervalSpec {
    let cue: Cue
    if let raw = cueSoundRaw {
      cue = .sound(SoundID(rawValue: raw) ?? .bell)
    } else {
      cue = .speak
    }
    return IntervalSpec(id: id, label: label, duration: duration, cue: cue)
  }
}
