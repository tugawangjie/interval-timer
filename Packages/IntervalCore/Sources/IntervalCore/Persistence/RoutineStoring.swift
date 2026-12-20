//
//  RoutineStoring.swift
//  IntervalCore
//
//  Purpose: Contract for saving and loading routines, so features can use fakes.
//  Owner: T02 Contracts (plan.md 4.5)
//  Depends on: RoutineSpec
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// Errors a routine store can raise.
public enum RoutineStoreError: Error, Equatable, Sendable {
  /// No routine with the requested id exists.
  case notFound(UUID)
}

/// Saves, loads, duplicates, and deletes routines.
///
/// The concrete SwiftData store and test fakes conform to this. Views and editors
/// work on ``RoutineSpec`` drafts; only the store touches persistence types.
@MainActor
public protocol RoutineStoring: AnyObject {
  /// Returns every saved routine, most recently saved first.
  ///
  /// Returns an empty array when nothing is saved. Cycles and the intervals within each cycle keep their order.
  func all() throws -> [RoutineSpec]

  /// Inserts the routine, or replaces the saved routine with the same `id`.
  ///
  /// The store does not validate; callers check ``Validation`` first. Saving counts as an
  /// edit, so the routine moves to the front of ``all()``.
  func save(_ routine: RoutineSpec) throws

  /// Copies a routine under a new id and returns the copy.
  ///
  /// The copy is named `"<name> copy"`, truncated to 30 characters, and has fresh ids for the routine, every cycle, and every interval.
  /// - Throws: ``RoutineStoreError/notFound(_:)`` when `id` is not saved.
  func duplicate(id: UUID) throws -> RoutineSpec

  /// Removes the routine and its intervals. Does nothing when `id` is not saved.
  func delete(id: UUID) throws
}
