//
//  IntervalTimerApp.swift
//  IntervalTimer
//
//  Purpose: App entry point.
//  Owner: T01 Scaffold (plan.md 3)
//  Depends on: LibraryView, AppEnvironment, TestHooksOverlay
//  Must not import: n/a
//

import Foundation
import SwiftUI

@main
struct IntervalTimerApp: App {
  /// Services shared by every feature, built once from the launch arguments.
  private let environment = AppEnvironment.make(
    launchOptions: LaunchOptions(arguments: ProcessInfo.processInfo.arguments))

  var body: some Scene {
    WindowGroup {
      LibraryView(store: environment.routineStore, cuePlayer: environment.cuePlayer)
        .overlay(alignment: .topLeading) { TestHooksOverlay(hooks: environment.testHooks) }
    }
  }
}
