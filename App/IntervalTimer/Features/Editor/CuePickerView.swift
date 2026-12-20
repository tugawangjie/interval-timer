//
//  CuePickerView.swift
//  IntervalTimer
//
//  Purpose: Screen for choosing an interval's cue: a bundled sound with preview, or speak label.
//  Owner: T11 Editor feature (plan.md 4.8)
//  Depends on: Cue, SoundID, AccessibilityID, EditorStrings
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// Chooses between "Sound" (tap a row to select and hear it) and "Speak label".
struct CuePickerView: View {
  /// The cue being edited.
  @Binding var cue: Cue
  /// Plays a sound so the user can hear it.
  let preview: (SoundID) -> Void
  /// The sound shown when switching back from "Speak label".
  @State private var rememberedSound: SoundID = .bell

  private enum Mode: Hashable {
    case sound
    case speak
  }

  var body: some View {
    Form {
      Section {
        Picker(EditorStrings.cuePickerTitle, selection: modeBinding) {
          Text(EditorStrings.cueModeSound).tag(Mode.sound)
          Text(EditorStrings.cueModeSpeak).tag(Mode.speak)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .accessibilityIdentifier(AccessibilityID.cuePickerMode.identifier)
      }
      switch cue {
      case .sound(let selected):
        Section {
          ForEach(SoundID.allCases, id: \.self) { sound in
            Button {
              cue = .sound(sound)
              preview(sound)
            } label: {
              HStack {
                Text(sound.displayName).foregroundStyle(.primary)
                Spacer()
                if sound == selected {
                  Image(systemName: "checkmark").foregroundStyle(.tint)
                }
              }
              .contentShape(Rectangle())
            }
            .accessibilityAddTraits(sound == selected ? .isSelected : [])
            .accessibilityIdentifier(AccessibilityID.cuePickerSound(sound.rawValue).identifier)
          }
        }
      case .speak:
        Section {
        } footer: {
          Text(EditorStrings.cueSpeakFooter)
        }
      }
    }
    .navigationTitle(EditorStrings.cuePickerTitle)
    .navigationBarTitleDisplayMode(.inline)
    .onAppear {
      if case .sound(let sound) = cue { rememberedSound = sound }
    }
  }

  private var modeBinding: Binding<Mode> {
    Binding(
      get: {
        if case .speak = cue { return .speak }
        return .sound
      },
      set: { mode in
        switch mode {
        case .sound: cue = .sound(rememberedSound)
        case .speak:
          if case .sound(let sound) = cue { rememberedSound = sound }
          cue = .speak
        }
      })
  }
}
