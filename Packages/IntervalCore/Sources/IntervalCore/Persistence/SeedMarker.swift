//
//  SeedMarker.swift
//  IntervalCore
//
//  Purpose: SwiftData record noting that the sample routine was already offered.
//  Owner: T07 Persistence and sample seeding (plan.md 4.5)
//  Depends on: none
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import SwiftData

/// Present in a store once the sample routine has been seeded.
///
/// Kept inside the store, not in user defaults, so the flag travels with the data: a store at a
/// custom URL or an in-memory store tracks its own seeding.
@Model
public final class SeedMarker {
  /// Creates the marker.
  public init() {}
}
