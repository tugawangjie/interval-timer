//
//  IntervalTimerWidgets.swift
//  IntervalTimerWidgets
//
//  Purpose: Widget extension entry point, placeholder until T08.
//  Owner: T01 Scaffold (plan.md 3)
//  Depends on: WidgetKit
//  Must not import: n/a
//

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
