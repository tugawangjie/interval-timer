//
//  SystemCueAudioBackend.swift
//  IntervalTimer
//
//  Purpose: Production CueAudioBackend that reads sounds from the app bundle.
//  Owner: T05 Audio cue service
//  Depends on: CueAudioBackend
//  Must not import: SwiftUI
//

import Foundation

/// Creates real AVFoundation players. Sounds are `.caf` files named by ``SoundID/rawValue``.
@MainActor
struct SystemCueAudioBackend: CueAudioBackend {
  private let bundle: Bundle

  /// Creates a backend that looks up sounds in `bundle`.
  init(bundle: Bundle = .main) {
    self.bundle = bundle
  }

  /// Loads `name.caf` from the bundle.
  func loadSound(named name: String) -> (any CueSoundPlaying)? {
    guard let url = bundle.url(forResource: name, withExtension: "caf") else { return nil }
    return AVCueSoundPlayer(url: url)
  }

  /// Creates the silent keep-alive loop.
  func makeKeepAlive() -> any KeepAlivePlaying { AVKeepAlivePlayer() }

  /// Creates the speech wrapper.
  func makeSpeaker() -> any CueSpeaking { AVCueSpeaker() }
}
