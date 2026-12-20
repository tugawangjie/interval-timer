//
//  AVCueSoundPlayer.swift
//  IntervalTimer
//
//  Purpose: Plays one bundled sound file with AVAudioPlayer.
//  Owner: T05 Audio cue service
//  Depends on: CueSoundPlaying
//  Must not import: SwiftUI
//

import AVFoundation

/// A ``CueSoundPlaying`` backed by an `AVAudioPlayer` that is prepared at creation.
@MainActor
final class AVCueSoundPlayer: NSObject, CueSoundPlaying, AVAudioPlayerDelegate {
  private let player: AVAudioPlayer
  private var pendingFinish: (@MainActor () -> Void)?

  /// Creates a player for the file at `url`, or `nil` when it cannot be decoded.
  init?(url: URL) {
    guard let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
    self.player = player
    super.init()
    player.delegate = self
    player.prepareToPlay()
  }

  /// Starts playback and reports completion once.
  func play(onFinish: @escaping @MainActor () -> Void) {
    completePending()
    pendingFinish = onFinish
    player.stop()
    player.currentTime = 0
    if !player.play() {
      completePending()
    }
  }

  /// Stops playback without reporting completion.
  func stop() {
    player.stop()
    pendingFinish = nil
  }

  nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    Task { @MainActor in self.completePending() }
  }

  nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {
    Task { @MainActor in self.completePending() }
  }

  private func completePending() {
    let finish = pendingFinish
    pendingFinish = nil
    finish?()
  }
}
