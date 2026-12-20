//
//  PlaceholderScreen.swift
//  IntervalTimer
//
//  Purpose: Temporary home screen until the library lands (T10).
//  Owner: T01 Scaffold (plan.md 3)
//  Depends on: none
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// Stand-in home screen. Shows the app name; carries no behavior.
struct PlaceholderScreen: View {
  var body: some View {
    Text("Interval Timer")
      .font(.largeTitle)
      .accessibilityIdentifier("placeholder.title")
  }
}
