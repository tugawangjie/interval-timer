//
//  AudioCueService.swift
//  IntervalTimer
//
//  Purpose: Plays cues with ducking, keep-alive, and interruption handling (plan.md 4.6).
//  Owner: T05 Audio cue service
//  Depends on: CuePlaying, AudioSessionConfiguring, CueAudioBackend
//  Must not import: SwiftUI
//

import AVFoundation
import IntervalCore
import os

/// The production ``CuePlaying``; the only type that configures the audio session.
///
/// Spec: Audio and background behavior (AC 8, 9, 10). Ducking is applied by switching the
/// session options to `[.mixWithOthers, .duckOthers]` while a cue plays and back afterwards.
/// `.mixWithOthers` is always present, so other apps' audio is never stopped.
@MainActor
final class AudioCueService: CuePlaying {
  /// Called on the main actor when an interruption begins. Never called when one ends.
  var onInterruption: (@MainActor @Sendable () -> Void)?

  /// File base name of the finish sound in `Resources/Sounds`.
  static let finishSoundName = "finish"

  private let session: any AudioSessionConfiguring
  private let backend: any CueAudioBackend
  private let notificationCenter: NotificationCenter

  private var isPrepared = false
  private var sounds: [String: any CueSoundPlaying] = [:]
  private var keepAlive: (any KeepAlivePlaying)?
  private var speaker: (any CueSpeaking)?
  private var interruptionObserver: (any NSObjectProtocol)?

  /// Number of cues currently holding the ducked state.
  private var activeCueCount = 0
  /// Incremented when active cues are abandoned, so their late completions are ignored.
  private var epoch = 0

  /// Creates a service that uses real audio unless seams are injected.
  init(
    session: any AudioSessionConfiguring = SystemAudioSession(),
    backend: any CueAudioBackend = SystemCueAudioBackend(),
    notificationCenter: NotificationCenter = .default
  ) {
    self.session = session
    self.backend = backend
    self.notificationCenter = notificationCenter
  }

  /// Configures the session, preloads sounds, and starts keep-alive.
  func prepare() throws {
    guard !isPrepared else { return }
    try session.setCategory(.playback, options: [.mixWithOthers])
    try session.setActive(true, options: [])

    var loaded: [String: any CueSoundPlaying] = [:]
    for name in SoundID.allCases.map(\.rawValue) + [Self.finishSoundName] {
      // A missing file is skipped so one bad asset cannot disable every other cue.
      if let sound = backend.loadSound(named: name) { loaded[name] = sound }
    }
    sounds = loaded
    AppLog.audio.notice("prepared: \(loaded.count) sounds loaded")
    speaker = backend.makeSpeaker()
    let loop = backend.makeKeepAlive()
    loop.start()
    keepAlive = loop

    interruptionObserver = notificationCenter.addObserver(
      forName: AVAudioSession.interruptionNotification, object: nil, queue: nil
    ) { [weak self] notification in
      let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
      Task { @MainActor in self?.handleInterruption(typeRawValue: raw) }
    }
    isPrepared = true
  }

  /// Plays the sound or speaks the label, ducking other audio meanwhile.
  func play(_ cue: Cue, label: String) {
    guard isPrepared else { return }
    switch cue {
    case .sound(let id):
      playSound(named: id.rawValue)
    case .speak:
      guard !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
      guard let speaker else { return }
      beginCue()
      let token = epoch
      speaker.speak(label) { [weak self] in self?.endCue(epoch: token) }
    }
  }

  /// Plays the finish sound.
  func playFinish() {
    guard isPrepared else { return }
    playSound(named: Self.finishSoundName)
  }

  /// Stops everything and tells other apps to restore full volume.
  func teardown() {
    guard isPrepared else { return }
    AppLog.audio.notice("teardown")
    isPrepared = false
    epoch += 1
    activeCueCount = 0
    if let interruptionObserver { notificationCenter.removeObserver(interruptionObserver) }
    interruptionObserver = nil
    keepAlive?.stop()
    keepAlive = nil
    speaker?.stop()
    speaker = nil
    for sound in sounds.values { sound.stop() }
    sounds = [:]
    // Deactivation can fail while another app is mid-interruption; nothing is left to undo.
    try? session.setActive(false, options: [.notifyOthersOnDeactivation])
  }

  /// Handles a raw `AVAudioSession.InterruptionType` value from a notification.
  ///
  /// A beginning interruption abandons in-flight cues and calls ``onInterruption``. An ending one
  /// does not resume the workout, but it does reactivate the session and restart keep-alive,
  /// because the system stopped both and a locked app would otherwise be suspended once the user
  /// resumes (AC 8).
  func handleInterruption(typeRawValue: UInt?) {
    guard let typeRawValue, let type = AVAudioSession.InterruptionType(rawValue: typeRawValue)
    else { return }
    AppLog.audio.notice("interruption type=\(typeRawValue)")
    switch type {
    case .began:
      // The system has already stopped our audio, so completions may never arrive.
      epoch += 1
      activeCueCount = 0
      onInterruption?()
    case .ended:
      guard isPrepared else { return }
      // Drop any ducking left over from a cue the interruption cut short.
      try? session.setCategory(.playback, options: [.mixWithOthers])
      try? session.setActive(true, options: [])
      keepAlive?.stop()
      keepAlive?.start()
    @unknown default:
      break
    }
  }

  private func playSound(named name: String) {
    guard let sound = sounds[name] else { return }
    beginCue()
    let token = epoch
    sound.play { [weak self] in self?.endCue(epoch: token) }
  }

  private func beginCue() {
    if activeCueCount == 0 { setDucking(true) }
    activeCueCount += 1
  }

  private func endCue(epoch token: Int) {
    guard token == epoch, activeCueCount > 0 else { return }
    activeCueCount -= 1
    if activeCueCount == 0 { setDucking(false) }
  }

  private func setDucking(_ isDucking: Bool) {
    let options: AVAudioSession.CategoryOptions =
      isDucking ? [.mixWithOthers, .duckOthers] : [.mixWithOthers]
    // A failed toggle must not stop the workout; the next cue retries.
    try? session.setCategory(.playback, options: options)
    try? session.setActive(true, options: [])
  }
}
