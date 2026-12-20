//
//  AudioFakes.swift
//  IntervalTimerTests
//
//  Purpose: Recording fakes for the audio seams used by AudioCueServiceTests.
//  Owner: T05 Audio cue service
//  Depends on: AudioSessionConfiguring, CueAudioBackend
//  Must not import: n/a
//

import AVFoundation
import Foundation

@testable import IntervalTimer

/// One recorded call, in the order the service made it.
enum AudioEvent: Equatable {
  case setCategory(AVAudioSession.Category, AVAudioSession.CategoryOptions)
  case setActive(Bool, AVAudioSession.SetActiveOptions)
  case keepAliveStarted
  case keepAliveStopped
  case soundPlayed(String)
  case spoke(String)
  case speechStopped
}

/// Shared ordered log so session and player calls can be compared in one sequence.
final class AudioEventLog: @unchecked Sendable {
  private let lock = NSLock()
  private var storage: [AudioEvent] = []

  var events: [AudioEvent] {
    lock.lock()
    defer { lock.unlock() }
    return storage
  }

  func record(_ event: AudioEvent) {
    lock.lock()
    storage.append(event)
    lock.unlock()
  }
}

struct FakeAudioSession: AudioSessionConfiguring {
  let log: AudioEventLog

  func setCategory(_ category: AVAudioSession.Category, options: AVAudioSession.CategoryOptions)
    throws
  {
    log.record(.setCategory(category, options))
  }

  func setActive(_ active: Bool, options: AVAudioSession.SetActiveOptions) throws {
    log.record(.setActive(active, options))
  }
}

@MainActor
final class FakeCueSoundPlayer: CueSoundPlaying {
  let name: String
  let log: AudioEventLog
  var pendingFinish: (@MainActor () -> Void)?

  init(name: String, log: AudioEventLog) {
    self.name = name
    self.log = log
  }

  func play(onFinish: @escaping @MainActor () -> Void) {
    log.record(.soundPlayed(name))
    pendingFinish = onFinish
  }

  func stop() { pendingFinish = nil }

  /// Simulates the sound reaching its end.
  func finish() {
    let finish = pendingFinish
    pendingFinish = nil
    finish?()
  }
}

@MainActor
final class FakeCueSpeaker: CueSpeaking {
  let log: AudioEventLog
  var pendingFinishes: [@MainActor () -> Void] = []

  init(log: AudioEventLog) { self.log = log }

  func speak(_ text: String, onFinish: @escaping @MainActor () -> Void) {
    log.record(.spoke(text))
    pendingFinishes.append(onFinish)
  }

  func stop() {
    log.record(.speechStopped)
    pendingFinishes = []
  }

  /// Simulates the oldest utterance ending.
  func finishNext() {
    guard !pendingFinishes.isEmpty else { return }
    pendingFinishes.removeFirst()()
  }
}

@MainActor
final class FakeKeepAlive: KeepAlivePlaying {
  let log: AudioEventLog
  init(log: AudioEventLog) { self.log = log }
  func start() { log.record(.keepAliveStarted) }
  func stop() { log.record(.keepAliveStopped) }
}

@MainActor
final class FakeCueAudioBackend: CueAudioBackend {
  let log: AudioEventLog
  let missingSounds: Set<String>
  private(set) var players: [String: FakeCueSoundPlayer] = [:]
  let speaker: FakeCueSpeaker

  init(log: AudioEventLog, missingSounds: Set<String> = []) {
    self.log = log
    self.missingSounds = missingSounds
    self.speaker = FakeCueSpeaker(log: log)
  }

  func loadSound(named name: String) -> (any CueSoundPlaying)? {
    guard !missingSounds.contains(name) else { return nil }
    let player = FakeCueSoundPlayer(name: name, log: log)
    players[name] = player
    return player
  }

  func makeKeepAlive() -> any KeepAlivePlaying { FakeKeepAlive(log: log) }
  func makeSpeaker() -> any CueSpeaking { speaker }
}
