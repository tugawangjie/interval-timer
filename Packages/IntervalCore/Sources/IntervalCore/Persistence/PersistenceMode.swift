//
//  PersistenceMode.swift
//  IntervalCore
//
//  Purpose: Builds the ModelContainer for the app, UI tests, and unit tests.
//  Owner: T07 Persistence and sample seeding (plan.md 4.5)
//  Depends on: RoutineRecord, IntervalRecord, SeedMarker
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation
import SwiftData

/// Where a routine database lives.
public enum PersistenceMode: Equatable, Sendable {
  /// The default on-disk store.
  case onDisk
  /// An on-disk store at a custom file URL, so UI tests can relaunch against the same data.
  case onDiskAt(URL)
  /// A throwaway store for unit tests.
  case inMemory
}

extension ModelContainer {
  /// Creates a container for routines in the given mode.
  public static func routines(mode: PersistenceMode) throws -> ModelContainer {
    let schema = Schema([RoutineRecord.self, IntervalRecord.self, SeedMarker.self])
    let configuration: ModelConfiguration
    switch mode {
    case .onDisk:
      configuration = ModelConfiguration(schema: schema)
    case .onDiskAt(let url):
      configuration = ModelConfiguration(schema: schema, url: url)
    case .inMemory:
      configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    }
    return try ModelContainer(for: schema, configurations: [configuration])
  }
}
