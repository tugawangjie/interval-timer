//
//  AVKeepAlivePlayer.swift
//  IntervalTimer
//
//  Purpose: Loops generated silence so iOS keeps the app alive while locked.
//  Owner: T05 Audio cue service
//  Depends on: KeepAlivePlaying
//  Must not import: SwiftUI
//

import AVFoundation

/// A ``KeepAlivePlaying`` that loops one second of in-memory silent PCM audio.
///
/// Relies on the session options `[.mixWithOthers]` so other apps' audio is unaffected.
@MainActor
final class AVKeepAlivePlayer: KeepAlivePlaying {
  private var player: AVAudioPlayer?

  /// Starts the loop. Does nothing if already running.
  func start() {
    guard player == nil else { return }
    guard let silent = try? AVAudioPlayer(data: Self.silentWAV()) else { return }
    silent.numberOfLoops = -1
    silent.prepareToPlay()
    silent.play()
    player = silent
  }

  /// Stops the loop.
  func stop() {
    player?.stop()
    player = nil
  }

  /// Builds a 16-bit mono 8 kHz WAV file containing one second of zero samples.
  static func silentWAV() -> Data {
    let sampleRate: UInt32 = 8000
    let dataSize = sampleRate * 2
    var data = Data()
    func append32(_ value: UInt32) {
      withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }
    func append16(_ value: UInt16) {
      withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }
    data.append(contentsOf: Array("RIFF".utf8))
    append32(36 + dataSize)
    data.append(contentsOf: Array("WAVEfmt ".utf8))
    append32(16)
    append16(1)
    append16(1)
    append32(sampleRate)
    append32(sampleRate * 2)
    append16(2)
    append16(16)
    data.append(contentsOf: Array("data".utf8))
    append32(dataSize)
    data.append(Data(count: Int(dataSize)))
    return data
  }
}
