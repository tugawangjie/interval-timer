//
//  SoundCatalogTests.swift
//  IntervalCoreTests
//
//  Purpose: Verifies the sound library has the promised size and picker names.
//  Owner: T06 Bundled sound assets
//  Depends on: SoundID
//  Must not import: n/a
//

import Testing

@testable import IntervalCore

@Test("The sound library has exactly 8 sounds")
func libraryHasEightSounds() {
  #expect(SoundID.allCases.count == 8)
}

@Test("Every sound has a non-empty display name")
func displayNamesAreNonEmpty() {
  for sound in SoundID.allCases {
    #expect(!sound.displayName.isEmpty)
  }
}

@Test("Display names are unique so the picker rows are distinguishable")
func displayNamesAreUnique() {
  let names = SoundID.allCases.map(\.displayName)
  #expect(Set(names).count == names.count)
}
