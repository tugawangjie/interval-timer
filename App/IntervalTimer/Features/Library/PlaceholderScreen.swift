// Purpose: temporary home screen so the app launches and UI tests have something to find.
// Implements: plan.md section 4.8 (Library); replaced by the real library in task T10.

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
