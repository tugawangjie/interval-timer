//
//  PersistenceTests.swift
//  IntervalCoreTests
//
//  Purpose: Verifies the SwiftData store, mapping, and sample seeding.
//  Owner: T07 Persistence and sample seeding
//  Depends on: RoutineStore, SampleSeeder, ModelContainer.routines
//  Must not import: n/a
//

import Foundation
import SwiftData
import Testing

@testable import IntervalCore

@MainActor
struct PersistenceTests {
  private func makeStore() throws -> (ModelContainer, RoutineStore) {
    let container = try ModelContainer.routines(mode: .inMemory)
    return (container, RoutineStore(container: container))
  }

  private func routine(
    _ name: String = "R", warmup: Bool = false, cooldown: Bool = false, cues: [Cue] = [.speak]
  ) -> RoutineSpec {
    RoutineSpec(
      name: name,
      warmup: warmup ? IntervalSpec(label: "W", duration: 30, cue: .speak) : nil,
      cycle: cues.enumerated().map { IntervalSpec(label: "I\($0)", duration: 10 + $0, cue: $1) },
      cycleCount: 3,
      cooldown: cooldown ? IntervalSpec(label: "C", duration: 45, cue: .sound(.gong)) : nil
    )
  }

  private func count<T: PersistentModel>(_ type: T.Type, in container: ModelContainer) throws -> Int
  {
    try container.mainContext.fetchCount(FetchDescriptor<T>())
  }

  @Test("Round trip is lossless for every cue and warmup/cooldown combination")
  func roundTripIsLossless() throws {
    let (_, store) = try makeStore()
    let cues: [Cue] = SoundID.allCases.map { .sound($0) } + [.speak]
    var saved: [RoutineSpec] = []
    for (index, hasWarmup) in [false, true].enumerated() {
      for hasCooldown in [false, true] {
        let spec = routine(
          "R\(index)\(hasCooldown)", warmup: hasWarmup, cooldown: hasCooldown, cues: cues)
        try store.save(spec)
        saved.append(spec)
      }
    }

    let loaded = try store.all()

    for spec in saved { #expect(loaded.contains(spec)) }
  }

  @Test("Interval order survives save, reorder, and reload")
  func intervalOrderSurvives() throws {
    let (container, store) = try makeStore()
    var spec = routine(cues: [.speak, .sound(.bell), .sound(.beep), .speak])
    try store.save(spec)
    spec.cycle.reverse()
    spec.cycle.swapAt(0, 2)

    try store.save(spec)
    let reloaded = try RoutineStore(container: container).all()

    #expect(reloaded.first?.cycle.map(\.id) == spec.cycle.map(\.id))
  }

  @Test("all() returns the most recently saved routine first")
  func allIsMostRecentFirst() throws {
    let (_, store) = try makeStore()
    let a = routine("A"), b = routine("B"), c = routine("C")
    try store.save(a)
    try store.save(b)
    try store.save(c)

    try store.save(a)

    #expect(try store.all().map(\.name) == ["A", "C", "B"])
  }

  @Test("Saving an existing id replaces it without duplicating")
  func saveReplaces() throws {
    let (container, store) = try makeStore()
    var spec = routine(warmup: true, cooldown: true)
    try store.save(spec)
    spec.name = "Renamed"
    spec.warmup = nil

    try store.save(spec)

    #expect(try store.all() == [spec])
    #expect(try count(IntervalRecord.self, in: container) == spec.cycle.count + 1)
  }

  @Test("Duplicate creates a new id, copies intervals with fresh ids, and appends copy")
  func duplicateCopies() throws {
    let (_, store) = try makeStore()
    let spec = routine("Run", warmup: true, cooldown: true, cues: [.speak, .sound(.bell)])
    try store.save(spec)

    let copy = try store.duplicate(id: spec.id)

    #expect(copy.id != spec.id)
    #expect(copy.name == "Run copy")
    #expect(copy.cycle.map(\.label) == spec.cycle.map(\.label))
    #expect(copy.cycle.map(\.cue) == spec.cycle.map(\.cue))
    #expect(Set(copy.cycle.map(\.id)).isDisjoint(with: spec.cycle.map(\.id)))
    #expect(copy.warmup?.id != spec.warmup?.id)
    #expect(copy.cooldown?.id != spec.cooldown?.id)
    #expect(try store.all().first == copy)
    #expect(try store.all().count == 2)
  }

  @Test("Duplicate truncates the name to 30 characters")
  func duplicateTruncates() throws {
    let (_, store) = try makeStore()
    let spec = routine(String(repeating: "x", count: 28))
    try store.save(spec)

    let copy = try store.duplicate(id: spec.id)

    #expect(copy.name.count == 30)
    #expect(copy.name == String(repeating: "x", count: 28) + " c")
  }

  @Test("Duplicating a missing routine throws notFound")
  func duplicateMissingThrows() throws {
    let (_, store) = try makeStore()
    let id = UUID()

    #expect(throws: RoutineStoreError.notFound(id)) { try store.duplicate(id: id) }
  }

  @Test("Delete removes the routine and its intervals")
  func deleteLeavesNoOrphans() throws {
    let (container, store) = try makeStore()
    let spec = routine(warmup: true, cooldown: true, cues: [.speak, .sound(.bell)])
    let keep = routine("Keep")
    try store.save(spec)
    try store.save(keep)

    try store.delete(id: spec.id)

    #expect(try store.all() == [keep])
    #expect(try count(RoutineRecord.self, in: container) == 1)
    #expect(try count(IntervalRecord.self, in: container) == keep.cycle.count)
  }

  @Test("Deleting an unknown id does nothing")
  func deleteUnknownIsNoOp() throws {
    let (_, store) = try makeStore()
    try store.save(routine())

    try store.delete(id: UUID())

    #expect(try store.all().count == 1)
  }

  @Test("An unknown stored sound falls back to bell")
  func unknownSoundFallsBack() throws {
    let (container, store) = try makeStore()
    try store.save(routine(cues: [.sound(.beep)]))
    try container.mainContext.fetch(FetchDescriptor<IntervalRecord>()).forEach {
      $0.cueSoundRaw = "removedSound"
    }

    #expect(try store.all().first?.cycle.first?.cue == .sound(.bell))
  }

  @Test("Sample seeds once, matches the spec, and totals 11:00")
  func seedsOnce() throws {
    let (container, store) = try makeStore()

    try SampleSeeder.seedIfNeeded(container: container)
    try SampleSeeder.seedIfNeeded(container: container)

    let all = try store.all()
    #expect(all.count == 1)
    let sample = try #require(all.first)
    #expect(sample.name == "Jump Rope HIIT")
    let total =
      (sample.warmup?.duration ?? 0) + sample.cycleCount * sample.cycle.map(\.duration).reduce(0, +)
      + (sample.cooldown?.duration ?? 0)
    #expect(total == 660)
    #expect(sample.warmup?.cue == .speak)
    #expect(sample.cooldown?.cue == .speak)
    #expect(sample.cycle.map(\.cue) == [.sound(.boxingBell), .sound(.chime)])
  }

  @Test("Deleting the sample then seeding again does not resurrect it")
  func deletedSampleStaysDeleted() throws {
    let (container, store) = try makeStore()
    try SampleSeeder.seedIfNeeded(container: container)
    let id = try #require(try store.all().first?.id)
    try store.delete(id: id)

    try SampleSeeder.seedIfNeeded(container: container)

    #expect(try store.all().isEmpty)
  }

  @Test("An on-disk store at a custom URL persists across container re-creation")
  func onDiskPersists() throws {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("persist-\(UUID().uuidString).store")
    defer {
      for suffix in ["", "-shm", "-wal"] {
        try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
      }
    }
    let spec = routine("Disk", warmup: true)
    do {
      let container = try ModelContainer.routines(mode: .onDiskAt(url))
      try RoutineStore(container: container).save(spec)
      try SampleSeeder.seedIfNeeded(container: container)
    }

    let container = try ModelContainer.routines(mode: .onDiskAt(url))
    try SampleSeeder.seedIfNeeded(container: container)
    let names = try RoutineStore(container: container).all().map(\.name)

    #expect(names.sorted() == ["Disk", "Jump Rope HIIT"])
  }

  @Test("The default on-disk mode builds a container")
  func defaultModeBuilds() throws {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("default-\(UUID().uuidString).store")
    defer { try? FileManager.default.removeItem(at: url) }

    _ = try ModelContainer.routines(mode: .onDiskAt(url))
  }
}

@MainActor
@Suite("Multi-cycle persistence")
struct MultiCyclePersistenceTests {
  private func makeStore() throws -> (ModelContainer, RoutineStore) {
    let container = try ModelContainer.routines(mode: .inMemory)
    return (container, RoutineStore(container: container))
  }

  @Test("A multi-cycle routine round trips with names, ids, repeats, and order")
  func roundTrip() throws {
    let (_, store) = try makeStore()
    var spec = makeTwoCycleRoutine()
    spec.cycles.append(makeCycle(nil, durations: [7], repeatCount: 99))
    try store.save(spec)

    #expect(try store.all() == [spec])
  }

  @Test("Reordering cycles and their intervals survives save and reload")
  func reorder() throws {
    let (container, store) = try makeStore()
    var spec = makeTwoCycleRoutine()
    spec.cycles.append(makeCycle("C", durations: [1, 2, 3], repeatCount: 4))
    try store.save(spec)
    spec.cycles.reverse()
    spec.cycles[0].intervals.reverse()
    spec.cycles[2].repeatCount = 9

    try store.save(spec)
    let reloaded = try RoutineStore(container: container).all()

    #expect(reloaded == [spec])
    #expect(reloaded.first?.cycles.map(\.name) == ["C", "B", "A"])
  }

  @Test("cycleCount stays the first cycle's repeat count")
  func cycleCountMirrorsFirstCycle() throws {
    let (container, store) = try makeStore()
    var spec = makeTwoCycleRoutine()
    try store.save(spec)
    spec.cycles[0].repeatCount = 12
    try store.save(spec)

    let record = try #require(
      try container.mainContext.fetch(FetchDescriptor<RoutineRecord>()).first)

    #expect(record.cycleCount == 12)
  }

  @Test("Shrinking to fewer cycles leaves no orphan intervals")
  func shrinkLeavesNoOrphans() throws {
    let (container, store) = try makeStore()
    var spec = makeTwoCycleRoutine()
    try store.save(spec)
    spec.cycles.removeLast()

    try store.save(spec)

    #expect(try store.all() == [spec])
    #expect(try container.mainContext.fetchCount(FetchDescriptor<IntervalRecord>()) == 2 + 2)
  }

  @Test("Duplicate copies every cycle with fresh ids")
  func duplicateCopiesAllCycles() throws {
    let (_, store) = try makeStore()
    let spec = makeTwoCycleRoutine()
    try store.save(spec)

    let copy = try store.duplicate(id: spec.id)

    #expect(copy.cycles.count == 2)
    #expect(copy.cycles.map(\.name) == ["A", "B"])
    #expect(copy.cycles.map(\.repeatCount) == [5, 2])
    #expect(copy.cycles.map { $0.intervals.map(\.label) } == [["A1", "A2"], ["B1", "B2", "B3"]])
    #expect(Set(copy.cycles.map(\.id)).isDisjoint(with: spec.cycles.map(\.id)))
    let oldIDs = Set(spec.cycles.flatMap { $0.intervals.map(\.id) })
    #expect(Set(copy.cycles.flatMap { $0.intervals.map(\.id) }).isDisjoint(with: oldIDs))
    #expect(copy.totalDuration == spec.totalDuration)
    #expect(try store.all().first == copy)
  }

  @Test("Delete removes every cycle's intervals")
  func deleteRemovesAll() throws {
    let (container, store) = try makeStore()
    let spec = makeTwoCycleRoutine()
    try store.save(spec)

    try store.delete(id: spec.id)

    #expect(try container.mainContext.fetchCount(FetchDescriptor<IntervalRecord>()) == 0)
  }

  @Test("A routine whose cycles are all empty still round trips as a draft")
  func emptyCyclesRoundTrip() throws {
    let (_, store) = try makeStore()
    let spec = RoutineSpec(name: "Draft", cycles: [makeCycle(durations: [], repeatCount: 3)])
    try store.save(spec)

    #expect(try store.all() == [spec])
  }
}

@MainActor
@Suite("Legacy store migration")
struct LegacyStoreMigrationTests {
  /// Copies the single-cycle fixture (see scripts/make_legacy_store_fixture.sh) to a temp file.
  private func openLegacyStore() throws -> (URL, ModelContainer) {
    let fixture = try #require(
      Bundle.module.url(
        forResource: "legacy-single-cycle", withExtension: "store", subdirectory: "Fixtures"))
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("legacy-\(UUID().uuidString).store")
    try FileManager.default.copyItem(at: fixture, to: url)
    return (url, try ModelContainer.routines(mode: .onDiskAt(url)))
  }

  private func cleanUp(_ url: URL) {
    for suffix in ["", "-shm", "-wal"] {
      try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
    }
  }

  private func uuid(_ n: Int) -> UUID {
    let tail = String(repeating: "0", count: 12 - String(n).count) + String(n)
    return UUID(uuidString: "00000000-0000-0000-0000-" + tail) ?? UUID()
  }

  @Test("A store written by the single-cycle schema opens and reads back as one-cycle routines")
  func oldStoreReadsAsOneCycle() throws {
    let (url, container) = try openLegacyStore()
    defer { cleanUp(url) }

    let routines = try RoutineStore(container: container).all()

    #expect(routines.count == 3)
    let sample = try #require(routines.first { $0.name == "Jump Rope HIIT" && $0.id == uuid(1) })
    #expect(sample.cycles.count == 1)
    #expect(sample.cycles[0].repeatCount == 8)
    #expect(sample.cycles[0].name == nil)
    #expect(sample.cycles[0].intervals.map(\.label) == ["Fast skip", "Rest"])
    #expect(sample.cycles[0].intervals.map(\.id) == [uuid(12), uuid(13)])
    #expect(sample.cycles[0].intervals.map(\.cue) == [.sound(.boxingBell), .sound(.chime)])
    #expect(sample.warmup?.id == uuid(11))
    #expect(sample.cooldown?.id == uuid(14))
    #expect(sample.totalDuration == 660)
    #expect(Validation.issues(for: sample).isEmpty)

    let plain = try #require(routines.first { $0.id == uuid(2) })
    #expect(plain.warmup == nil && plain.cooldown == nil)
    #expect(plain.cycles.count == 1)
    #expect(plain.cycles[0].repeatCount == 3)
    #expect(plain.cycles[0].intervals.map(\.label) == ["A", "B", "C"])
    #expect(plain.cycles[0].intervals.map(\.duration) == [30, 15, 5])
  }

  @Test("The migrated store keeps its seed marker and accepts multi-cycle saves")
  func migratedStoreIsWritable() throws {
    let (url, container) = try openLegacyStore()
    defer { cleanUp(url) }
    let store = RoutineStore(container: container)
    try SampleSeeder.seedIfNeeded(container: container)
    #expect(try store.all().count == 3)

    // Upgrade an old routine to two cycles and add a brand new one.
    var upgraded = try #require(try store.all().first { $0.id == uuid(1) })
    upgraded.cycles.append(makeCycle("Finisher", durations: [10], repeatCount: 6))
    try store.save(upgraded)
    let fresh = makeTwoCycleRoutine()
    try store.save(fresh)

    let reopened = RoutineStore(container: try ModelContainer.routines(mode: .onDiskAt(url)))
    let all = try reopened.all()
    #expect(all.count == 4)
    #expect(all.contains(upgraded))
    #expect(all.contains(fresh))
    #expect(all.first { $0.id == uuid(2) }?.cycles.count == 1)
  }
}
