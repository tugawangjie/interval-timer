// Purpose: app entry point; shows the placeholder screen until the library feature lands.
// Implements: plan.md section 3 (App/ folder) and section 4.9 (dependency container, later).

import SwiftUI

@main
struct IntervalTimerApp: App {
  var body: some Scene {
    WindowGroup {
      PlaceholderScreen()
    }
  }
}
