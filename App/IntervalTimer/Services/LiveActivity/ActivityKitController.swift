//
//  ActivityKitController.swift
//  IntervalTimer
//
//  Purpose: ActivityKit-backed Live Activity controller for the running workout.
//  Owner: T08 Live Activity (plan.md 4.7)
//  Depends on: LiveActivityControlling, WorkoutActivityAttributes
//  Must not import: SwiftUI
//

import ActivityKit
import Foundation
import IntervalCore
import os

/// Drives the real workout Live Activity through ActivityKit.
///
/// Never throws: when the user has disabled Live Activities or ActivityKit rejects a request,
/// the call does nothing and the workout keeps working.
@MainActor
final class ActivityKitController: LiveActivityControlling {
  private let areActivitiesEnabled: @MainActor () -> Bool
  private var activity: Activity<WorkoutActivityAttributes>?
  /// Last queued ActivityKit call. Each new call awaits it so updates keep their order.
  private var pending: Task<Void, Never>?

  /// Whether an activity has been requested and not yet ended.
  var hasActivity: Bool { activity != nil }

  /// Creates a controller.
  /// - Parameter areActivitiesEnabled: Reports whether the user allows Live Activities.
  init(
    areActivitiesEnabled: @escaping @MainActor () -> Bool = {
      ActivityAuthorizationInfo().areActivitiesEnabled
    }
  ) {
    self.areActivitiesEnabled = areActivitiesEnabled
  }

  func start(name: String, state: WorkoutActivityState) {
    end()
    guard areActivitiesEnabled() else {
      AppLog.liveActivity.notice("start skipped: activities disabled")
      return
    }
    do {
      activity = try Activity.request(
        attributes: WorkoutActivityAttributes(routineName: name),
        content: ActivityContent(state: state, staleDate: nil))
      AppLog.liveActivity.notice("started")
    } catch {
      AppLog.liveActivity.error("request failed: \(String(describing: error), privacy: .public)")
      activity = nil
    }
  }

  func update(_ state: WorkoutActivityState) {
    guard let activity = activity.map(UncheckedActivity.init) else { return }
    let previous = pending
    pending = Task { @MainActor in
      await previous?.value
      await activity.value.update(ActivityContent(state: state, staleDate: nil))
    }
  }

  func end() {
    guard let activity = activity.map(UncheckedActivity.init) else { return }
    self.activity = nil
    let previous = pending
    pending = Task { @MainActor in
      await previous?.value
      await activity.value.end(nil, dismissalPolicy: .immediate)
    }
  }
}

/// Carries an ``Activity`` across the async call boundary.
///
/// ActivityKit's async methods are nonisolated and the type is not marked `Sendable`. The value
/// is only ever used from the main actor, one call at a time, because calls are chained.
private struct UncheckedActivity: @unchecked Sendable {
  let value: Activity<WorkoutActivityAttributes>

  init(_ value: Activity<WorkoutActivityAttributes>) {
    self.value = value
  }
}
