//
//  SoundResourceTests.swift
//  IntervalTimerTests
//
//  Purpose: Verifies every bundled sound file exists, is short enough, and is normalized.
//  Owner: T06 Bundled sound assets
//  Depends on: SoundID, AVAudioFile
//  Must not import: n/a
//

import AVFoundation
import IntervalCore
import Testing

@testable import IntervalTimer

/// Base name of the finish sound file, which is not a selectable ``SoundID``.
private let finishSoundName = "finish"

private func soundFile(named name: String) throws -> AVAudioFile {
  let bundle = Bundle(for: BundleToken.self)
  let url = try #require(
    bundle.url(forResource: name, withExtension: "caf")
      ?? Bundle.main.url(forResource: name, withExtension: "caf"),
    "Missing sound file \(name).caf")
  return try AVAudioFile(forReading: url)
}

private final class BundleToken {}

@Test("Every SoundID has a bundled .caf file under 2 seconds (spec: Sound library)")
func everySoundHasShortResource() throws {
  for sound in SoundID.allCases {
    let file = try soundFile(named: sound.rawValue)
    let seconds = Double(file.length) / file.processingFormat.sampleRate
    #expect(seconds > 0.1 && seconds < 2, "\(sound.rawValue) lasts \(seconds) s")
  }
}

@Test("The finish sound exists and is under 3 seconds")
func finishSoundIsShort() throws {
  let file = try soundFile(named: finishSoundName)
  let seconds = Double(file.length) / file.processingFormat.sampleRate
  #expect(seconds > 0.1 && seconds < 3)
}

@Test("Sound files are 44.1 kHz mono and peak at -1 dBFS")
func soundsAreMonoNormalized() throws {
  let names = SoundID.allCases.map(\.rawValue) + [finishSoundName]
  for name in names {
    let file = try soundFile(named: name)
    #expect(file.processingFormat.sampleRate == 44_100)
    #expect(file.processingFormat.channelCount == 1)

    let buffer = try #require(
      AVAudioPCMBuffer(
        pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)))
    try file.read(into: buffer)
    let samples = UnsafeBufferPointer(
      start: buffer.floatChannelData?[0], count: Int(buffer.frameLength))
    let peak = samples.map { abs($0) }.max() ?? 0
    let decibels = 20 * log10(Double(peak))
    #expect(abs(decibels + 1) < 0.1, "\(name) peaks at \(decibels) dBFS")
  }
}
