//
//  SampleSeeder.swift
//  IntervalCore
//
//  Purpose: Inserts the "Jump Rope HIIT" sample routine once per store.
//  Owner: T07 Persistence and sample seeding (plan.md 4.5)
//  Depends on: RoutineStore, SeedMarker
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation
import SwiftData

/// Seeds the sample routine on first launch only.
///
/// Spec: the app ships with one sample routine. Deleting it must not bring it back.
@MainActor
public enum SampleSeeder {
  /// The sample: warmup 2:00, 8 x [Fast skip 0:40, Rest 0:20], cooldown 1:00 (11:00 total).
  public static func makeSample() -> RoutineSpec {
    RoutineSpec(
      name: "Jump Rope HIIT",
      warmup: IntervalSpec(label: "Warmup", duration: 120, cue: .speak),
      cycle: [
        IntervalSpec(label: "Fast skip", duration: 40, cue: .sound(.boxingBell)),
        IntervalSpec(label: "Rest", duration: 20, cue: .sound(.chime)),
      ],
      cycleCount: 8,
      cooldown: IntervalSpec(label: "Cooldown", duration: 60, cue: .speak)
    )
  }

  /// Saves the sample when this store has never been seeded, then records that it was.
  public static func seedIfNeeded(container: ModelContainer) throws {
    let context = container.mainContext
    let markers = try context.fetch(FetchDescriptor<SeedMarker>())
    guard markers.isEmpty else { return }
    try RoutineStore(container: container).save(makeSample())
    context.insert(SeedMarker())
    try context.save()
  }
}
