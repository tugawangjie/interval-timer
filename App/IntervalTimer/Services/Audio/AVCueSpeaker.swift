//
//  AVCueSpeaker.swift
//  IntervalTimer
//
//  Purpose: Speaks interval labels with AVSpeechSynthesizer on the app audio session.
//  Owner: T05 Audio cue service
//  Depends on: CueSpeaking
//  Must not import: SwiftUI
//

import AVFoundation

/// A ``CueSpeaking`` that uses the device's current language voice at the default rate.
@MainActor
final class AVCueSpeaker: NSObject, CueSpeaking, AVSpeechSynthesizerDelegate {
  private let synthesizer = AVSpeechSynthesizer()
  private var completions: [ObjectIdentifier: @MainActor () -> Void] = [:]

  /// Creates a speaker that shares the app audio session so ducking and mixing apply.
  override init() {
    super.init()
    synthesizer.usesApplicationAudioSession = true
    synthesizer.delegate = self
  }

  /// Speaks `text`, replacing any speech in progress.
  func speak(_ text: String, onFinish: @escaping @MainActor () -> Void) {
    let utterance = AVSpeechUtterance(string: text)
    utterance.voice = AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode())
    if synthesizer.isSpeaking {
      synthesizer.stopSpeaking(at: .immediate)
    }
    completions[ObjectIdentifier(utterance)] = onFinish
    synthesizer.speak(utterance)
  }

  /// Stops speech and completes every pending utterance.
  func stop() {
    synthesizer.stopSpeaking(at: .immediate)
    let pending = completions
    completions = [:]
    for finish in pending.values { finish() }
  }

  nonisolated func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance
  ) {
    let id = ObjectIdentifier(utterance)
    Task { @MainActor in self.complete(id) }
  }

  nonisolated func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance
  ) {
    let id = ObjectIdentifier(utterance)
    Task { @MainActor in self.complete(id) }
  }

  private func complete(_ id: ObjectIdentifier) {
    completions.removeValue(forKey: id)?()
  }
}
