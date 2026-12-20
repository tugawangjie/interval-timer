//
//  SoundID+Display.swift
//  IntervalCore
//
//  Purpose: Provides the human-readable sound names shown in the cue picker.
//  Owner: T06 Bundled sound assets
//  Depends on: SoundID
//  Must not import: UIKit, SwiftUI, AVFoundation
//

extension SoundID {
  /// The sentence-case name shown in the cue picker.
  ///
  /// Spec: Sound library. Names are distinct and never change when the raw value does.
  public var displayName: String {
    switch self {
    case .bell: "Bell"
    case .boxingBell: "Boxing bell"
    case .beep: "Beep"
    case .doubleBeep: "Double beep"
    case .whistle: "Whistle"
    case .gong: "Gong"
    case .chime: "Chime"
    case .clap: "Clap"
    }
  }
}
