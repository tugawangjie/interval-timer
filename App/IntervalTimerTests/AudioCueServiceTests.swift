//
//  AudioCueServiceTests.swift
//  IntervalTimerTests
//
//  Purpose: Verifies the audio session sequence, ducking, and interruption rules of the cue service.
//  Owner: T05 Audio cue service
//  Depends on: AudioCueService, AudioFakes
//  Must not import: n/a
//

import AVFoundation
import Foundation
import IntervalCore
import Testing

@testable import IntervalTimer

private let mix: AVAudioSession.CategoryOptions = [.mixWithOthers]
private let duck: AVAudioSession.CategoryOptions = [.mixWithOthers, .duckOthers]

@MainActor
private struct Harness {
  let log = AudioEventLog()
  let backend: FakeCueAudioBackend
  let center = NotificationCenter()
  let service: AudioCueService

  init(missingSounds: Set<String> = []) {
    backend = FakeCueAudioBackend(log: log, missingSounds: missingSounds)
    service = AudioCueService(
      session: FakeAudioSession(log: log), backend: backend, notificationCenter: center)
  }

  /// Events recorded after the end of `prepare()`.
  func events(since count: Int) -> [AudioEvent] { Array(log.events.dropFirst(count)) }
}

@MainActor
@Suite("AudioCueService")
struct AudioCueServiceTests {
  @Test("prepare sets playback with mixWithOthers and starts keep-alive")
  func prepareConfiguresSessionAndKeepAlive() throws {
    let h = Harness()

    try h.service.prepare()

    #expect(h.log.events.first == .setCategory(.playback, mix))
    #expect(h.log.events.contains(.setActive(true, [])))
    #expect(h.log.events.contains(.keepAliveStarted))
  }

  @Test("prepare twice does not configure again")
  func prepareIsIdempotent() throws {
    let h = Harness()
    try h.service.prepare()
    let count = h.log.events.count

    try h.service.prepare()

    #expect(h.log.events.count == count)
  }

  @Test("A sound cue ducks, plays the sound, then restores after completion")
  func soundCueSequence() throws {
    let h = Harness()
    try h.service.prepare()
    let start = h.log.events.count

    h.service.play(.sound(.bell), label: "Sprint")
    #expect(
      h.events(since: start) == [
        .setCategory(.playback, duck), .setActive(true, []), .soundPlayed("bell"),
      ])
    h.backend.players["bell"]?.finish()

    #expect(
      h.events(since: start).suffix(2) == [.setCategory(.playback, mix), .setActive(true, [])])
  }

  @Test("A sound cue never speaks")
  func soundCueDoesNotSpeak() throws {
    let h = Harness()
    try h.service.prepare()

    h.service.play(.sound(.gong), label: "Sprint")

    #expect(!h.log.events.contains(.spoke("Sprint")))
  }

  @Test("A speak cue speaks the label and plays no sound file")
  func speakCueSpeaksLabel() throws {
    let h = Harness()
    try h.service.prepare()
    let start = h.log.events.count

    h.service.play(.speak, label: "Sprint")
    h.backend.speaker.finishNext()

    #expect(
      h.events(since: start) == [
        .setCategory(.playback, duck), .setActive(true, []), .spoke("Sprint"),
        .setCategory(.playback, mix), .setActive(true, []),
      ])
  }

  @Test("A speak cue with a blank label does nothing")
  func blankLabelIsSilent() throws {
    let h = Harness()
    try h.service.prepare()
    let start = h.log.events.count

    h.service.play(.speak, label: "  ")

    #expect(h.events(since: start).isEmpty)
  }

  @Test("Overlapping cues keep ducking until the last one ends")
  func overlappingCuesDoNotStickDucking() throws {
    let h = Harness()
    try h.service.prepare()
    let start = h.log.events.count

    h.service.play(.sound(.bell), label: "")
    h.service.play(.speak, label: "Rest")
    h.backend.players["bell"]?.finish()
    let afterFirst = h.events(since: start).filter { $0 == .setCategory(.playback, mix) }
    h.backend.speaker.finishNext()

    #expect(afterFirst.isEmpty)
    #expect(h.events(since: start).filter { $0 == .setCategory(.playback, duck) }.count == 1)
    #expect(h.events(since: start).filter { $0 == .setCategory(.playback, mix) }.count == 1)
  }

  @Test("The finish sound plays with ducking")
  func finishSoundDucks() throws {
    let h = Harness()
    try h.service.prepare()
    let start = h.log.events.count

    h.service.playFinish()

    #expect(h.events(since: start).contains(.soundPlayed("finish")))
    #expect(h.events(since: start).first == .setCategory(.playback, duck))
  }

  @Test("A missing sound file is skipped without ducking")
  func missingSoundIsIgnored() throws {
    let h = Harness(missingSounds: ["bell"])
    try h.service.prepare()
    let start = h.log.events.count

    h.service.play(.sound(.bell), label: "")

    #expect(h.events(since: start).isEmpty)
  }

  @Test("Cues before prepare do nothing")
  func playBeforePrepareIsSilent() {
    let h = Harness()

    h.service.play(.speak, label: "Sprint")
    h.service.playFinish()

    #expect(h.log.events.isEmpty)
  }

  @Test("An interruption beginning calls onInterruption")
  func interruptionBeganPauses() async throws {
    let h = Harness()
    try h.service.prepare()

    await withCheckedContinuation { continuation in
      h.service.onInterruption = { continuation.resume() }
      h.center.post(
        name: AVAudioSession.interruptionNotification, object: nil,
        userInfo: [
          AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue
        ])
    }
  }

  @Test("An interruption ending does not call onInterruption")
  func interruptionEndedDoesNotResume() throws {
    let h = Harness()
    var calls = 0
    h.service.onInterruption = { calls += 1 }

    h.service.handleInterruption(typeRawValue: AVAudioSession.InterruptionType.ended.rawValue)

    #expect(calls == 0)
  }

  @Test("An interruption ending reactivates the session and restarts keep-alive")
  func interruptionEndedRestoresSession() throws {
    let h = Harness()
    try h.service.prepare()
    let start = h.log.events.count

    h.service.handleInterruption(typeRawValue: AVAudioSession.InterruptionType.ended.rawValue)

    #expect(
      h.events(since: start) == [
        .setCategory(.playback, mix), .setActive(true, []), .keepAliveStopped, .keepAliveStarted,
      ])
  }

  @Test("An interruption clears ducking so a late completion is ignored")
  func interruptionResetsCueState() throws {
    let h = Harness()
    try h.service.prepare()
    h.service.play(.sound(.bell), label: "")
    let player = h.backend.players["bell"]

    h.service.handleInterruption(typeRawValue: AVAudioSession.InterruptionType.began.rawValue)
    let start = h.log.events.count
    player?.finish()

    #expect(h.events(since: start).isEmpty)
  }

  @Test("teardown stops keep-alive and deactivates with notifyOthersOnDeactivation")
  func teardownDeactivates() throws {
    let h = Harness()
    try h.service.prepare()
    let start = h.log.events.count

    h.service.teardown()

    #expect(h.events(since: start).contains(.keepAliveStopped))
    #expect(h.log.events.last == .setActive(false, [.notifyOthersOnDeactivation]))
  }

  @Test("teardown without prepare, or twice, does nothing")
  func teardownIsSafe() throws {
    let h = Harness()
    h.service.teardown()
    #expect(h.log.events.isEmpty)

    try h.service.prepare()
    h.service.teardown()
    let count = h.log.events.count
    h.service.teardown()

    #expect(h.log.events.count == count)
  }

  @Test("Info.plist declares the audio background mode (AC 8)")
  func infoPlistHasAudioBackgroundMode() {
    let modes =
      Bundle(for: AudioCueService.self).object(forInfoDictionaryKey: "UIBackgroundModes")
      as? [String]

    #expect(modes?.contains("audio") == true)
  }
}
