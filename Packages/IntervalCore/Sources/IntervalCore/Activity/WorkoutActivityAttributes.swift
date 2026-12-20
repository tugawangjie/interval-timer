//
//  WorkoutActivityAttributes.swift
//  IntervalCore
//
//  Purpose: ActivityKit attributes shared by the app and the widget extension.
//  Owner: T02 Contracts (plan.md 4.7)
//  Depends on: WorkoutActivityState
//  Must not import: UIKit, SwiftUI
//

#if os(iOS) && canImport(ActivityKit)
import ActivityKit

/// Static and dynamic data of the workout Live Activity.
///
/// Only compiled on iOS, because ActivityKit is unavailable on macOS; the data itself lives in
/// ``WorkoutActivityState`` so macOS unit tests can cover encoding.
public struct WorkoutActivityAttributes: ActivityAttributes {
  /// The dynamic content type.
  public typealias ContentState = WorkoutActivityState

  /// Name of the running routine, fixed for the life of the activity.
  public let routineName: String

  /// Creates attributes for a routine.
  public init(routineName: String) {
    self.routineName = routineName
  }
}
#endif
