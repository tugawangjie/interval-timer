// Purpose: widget extension entry point; placeholder until the Live Activity UI lands (task T08).
// Implements: plan.md section 4.7 (Live Activity widget extension).

import SwiftUI
import WidgetKit

@main
struct IntervalTimerWidgetsBundle: WidgetBundle {
  var body: some Widget {
    PlaceholderWidget()
  }
}

/// Minimal static widget so the extension has at least one widget to register.
struct PlaceholderWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "placeholder", provider: PlaceholderProvider()) { _ in
      Text("Interval Timer")
    }
    .supportedFamilies([.systemSmall])
  }
}

struct PlaceholderEntry: TimelineEntry {
  let date: Date
}

struct PlaceholderProvider: TimelineProvider {
  func placeholder(in context: Context) -> PlaceholderEntry { PlaceholderEntry(date: .now) }

  func getSnapshot(in context: Context, completion: @escaping @Sendable (PlaceholderEntry) -> Void)
  {
    completion(PlaceholderEntry(date: .now))
  }

  func getTimeline(
    in context: Context, completion: @escaping @Sendable (Timeline<PlaceholderEntry>) -> Void
  ) {
    completion(Timeline(entries: [PlaceholderEntry(date: .now)], policy: .never))
  }
}
