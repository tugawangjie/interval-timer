//
//  generate_sounds.swift
//  scripts
//
//  Purpose: Synthesizes the bundled cue sounds as 44.1 kHz mono CAF files.
//  Owner: T06 Bundled sound assets
//  Depends on: Foundation only
//  Must not import: AVFoundation, UIKit, IntervalCore
//
//  Usage: swift scripts/generate_sounds.swift [output directory]
//  The default output is App/IntervalTimer/Resources/Sounds, relative to the current directory.
//  Output is fully deterministic: no clocks, no system randomness.

import Foundation

let sampleRate = 44_100.0
/// Target peak amplitude of -1 dBFS.
let peakTarget = pow(10.0, -1.0 / 20.0)

/// A small deterministic noise source so regenerated files are byte-identical.
struct Noise {
  var state: UInt64 = 0x9E37_79B9_7F4A_7C15

  mutating func next() -> Double {
    state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return Double(Int64(bitPattern: state) >> 11) / Double(1 << 52)
  }
}

func frameCount(_ seconds: Double) -> Int { Int((seconds * sampleRate).rounded()) }

/// Adds a decaying set of sine partials starting at `start` seconds.
func addPartials(
  to buffer: inout [Double], start: Double, base: Double,
  partials: [(ratio: Double, gain: Double, decay: Double)], length: Double, gain: Double = 1
) {
  let first = frameCount(start)
  let count = min(frameCount(length), buffer.count - first)
  guard count > 0 else { return }
  for index in 0..<count {
    let t = Double(index) / sampleRate
    var value = 0.0
    for partial in partials {
      let envelope = exp(-t * partial.decay)
      value += partial.gain * envelope * sin(2 * .pi * base * partial.ratio * t)
    }
    // A 2 ms attack avoids a click on the first sample.
    let attack = min(1, t / 0.002)
    buffer[first + index] += gain * attack * value
  }
}

/// Adds a flat-topped tone with raised-cosine edges.
func addTone(
  to buffer: inout [Double], start: Double, frequency: Double, length: Double, gain: Double = 1
) {
  let first = frameCount(start)
  let count = min(frameCount(length), buffer.count - first)
  let edge = 0.01
  for index in 0..<count {
    let t = Double(index) / sampleRate
    let fadeIn = min(1, t / edge)
    let fadeOut = min(1, (length - t) / edge)
    let shape = 0.5 - 0.5 * cos(.pi * max(0, min(fadeIn, fadeOut)))
    buffer[first + index] += gain * shape * sin(2 * .pi * frequency * t)
  }
}

func silence(_ seconds: Double) -> [Double] { [Double](repeating: 0, count: frameCount(seconds)) }

// MARK: - Sounds

func bell() -> [Double] {
  var out = silence(1.8)
  addPartials(
    to: &out, start: 0, base: 880,
    partials: [(1, 1.0, 3.2), (2.0, 0.6, 4.0), (2.76, 0.5, 5.0), (5.4, 0.25, 8.0), (8.93, 0.12, 12)],
    length: 1.8)
  return out
}

func boxingBell() -> [Double] {
  var out = silence(1.9)
  let partials: [(ratio: Double, gain: Double, decay: Double)] = [
    (1, 1.0, 6.0), (2.4, 0.7, 9.0), (3.9, 0.5, 11.0), (6.1, 0.3, 14.0),
  ]
  for strike in 0..<4 {
    addPartials(
      to: &out, start: Double(strike) * 0.19, base: 1_320, partials: partials, length: 0.9,
      gain: strike == 3 ? 1.0 : 0.8)
  }
  return out
}

func beep() -> [Double] {
  var out = silence(0.3)
  addTone(to: &out, start: 0, frequency: 1_000, length: 0.3)
  return out
}

func doubleBeep() -> [Double] {
  var out = silence(0.55)
  addTone(to: &out, start: 0, frequency: 1_500, length: 0.14)
  addTone(to: &out, start: 0.24, frequency: 1_500, length: 0.14)
  return out
}

func whistle() -> [Double] {
  var out = silence(1.0)
  var noise = Noise()
  let count = out.count
  var phase = 0.0
  for index in 0..<count {
    let t = Double(index) / sampleRate
    // Vibrato gives the pea-whistle warble; breath noise adds air.
    let frequency = 2_900 + 90 * sin(2 * .pi * 28 * t)
    phase += 2 * .pi * frequency / sampleRate
    let envelope = min(1, t / 0.03) * min(1, (1.0 - t) / 0.06)
    out[index] = envelope * (0.85 * sin(phase) + 0.1 * sin(2 * phase) + 0.08 * noise.next())
  }
  return out
}

func gong() -> [Double] {
  var out = silence(1.95)
  addPartials(
    to: &out, start: 0, base: 98,
    partials: [
      (1, 1.0, 1.9), (1.51, 0.8, 2.3), (2.03, 0.7, 2.8), (2.74, 0.5, 3.6),
      (3.88, 0.35, 4.5), (5.2, 0.2, 6.0),
    ], length: 1.95)
  return out
}

func chime() -> [Double] {
  var out = silence(1.5)
  let partials: [(ratio: Double, gain: Double, decay: Double)] = [(1, 1.0, 3.0), (3.0, 0.15, 6.0)]
  addPartials(to: &out, start: 0, base: 1_568, partials: partials, length: 1.5, gain: 0.9)
  addPartials(to: &out, start: 0.18, base: 2_349, partials: partials, length: 1.3, gain: 0.7)
  return out
}

func clap() -> [Double] {
  var out = silence(0.45)
  var noise = Noise()
  // Three tight bursts followed by a short tail; band-limited with a one-pole high-pass.
  let bursts: [(start: Double, decay: Double, gain: Double)] = [
    (0, 90, 0.8), (0.012, 90, 0.9), (0.026, 60, 1.0),
  ]
  var previousInput = 0.0
  var previousOutput = 0.0
  for index in 0..<out.count {
    let t = Double(index) / sampleRate
    var envelope = 0.0
    for burst in bursts where t >= burst.start {
      envelope += burst.gain * exp(-(t - burst.start) * burst.decay)
    }
    let input = noise.next() * envelope
    let filtered = 0.85 * (previousOutput + input - previousInput)
    previousInput = input
    previousOutput = filtered
    out[index] = filtered * min(1, t / 0.001)
  }
  return out
}

func finish() -> [Double] {
  var out = silence(2.4)
  let partials: [(ratio: Double, gain: Double, decay: Double)] = [
    (1, 1.0, 2.2), (2, 0.3, 3.5), (3, 0.12, 5.0),
  ]
  addPartials(to: &out, start: 0, base: 523.25, partials: partials, length: 1.2, gain: 0.8)
  addPartials(to: &out, start: 0.28, base: 659.25, partials: partials, length: 1.2, gain: 0.85)
  addPartials(to: &out, start: 0.56, base: 783.99, partials: partials, length: 1.2, gain: 0.9)
  addPartials(to: &out, start: 0.84, base: 1_046.5, partials: partials, length: 1.5, gain: 1.0)
  return out
}

// MARK: - Output

/// Normalizes to -1 dBFS and applies a 5 ms fade in and a 30 ms fade out.
func finalize(_ samples: [Double]) -> [Int16] {
  var data = samples
  let peak = data.map(abs).max() ?? 1
  let scale = peakTarget / peak
  let fadeIn = frameCount(0.005)
  let fadeOut = frameCount(0.03)
  for index in data.indices {
    var gain = scale
    if index < fadeIn { gain *= Double(index) / Double(fadeIn) }
    let remaining = data.count - 1 - index
    if remaining < fadeOut { gain *= Double(remaining) / Double(fadeOut) }
    data[index] *= gain
  }
  return data.map { Int16(max(-32_767, min(32_767, ($0 * 32_767).rounded()))) }
}

func bigEndian<T: FixedWidthInteger>(_ value: T) -> [UInt8] {
  withUnsafeBytes(of: value.bigEndian) { Array($0) }
}

/// Serializes 16-bit big-endian linear PCM into a CAF container.
func cafData(_ pcm: [Int16]) -> Data {
  var bytes: [UInt8] = []
  bytes += Array("caff".utf8) + bigEndian(UInt16(1)) + bigEndian(UInt16(0))
  bytes += Array("desc".utf8) + bigEndian(Int64(32))
  bytes += bigEndian(sampleRate.bitPattern)
  bytes += Array("lpcm".utf8)
  bytes += bigEndian(UInt32(0))  // Big-endian signed integer samples.
  bytes += bigEndian(UInt32(2))  // Bytes per packet.
  bytes += bigEndian(UInt32(1))  // Frames per packet.
  bytes += bigEndian(UInt32(1))  // Channels per frame.
  bytes += bigEndian(UInt32(16))  // Bits per channel.
  bytes += Array("data".utf8) + bigEndian(Int64(4 + pcm.count * 2))
  bytes += bigEndian(UInt32(0))  // Edit count.
  for sample in pcm { bytes += bigEndian(sample) }
  return Data(bytes)
}

let sounds: [(name: String, render: () -> [Double])] = [
  ("bell", bell), ("boxingBell", boxingBell), ("beep", beep), ("doubleBeep", doubleBeep),
  ("whistle", whistle), ("gong", gong), ("chime", chime), ("clap", clap), ("finish", finish),
]

let outputDirectory = URL(
  fileURLWithPath: CommandLine.arguments.count > 1
    ? CommandLine.arguments[1] : "App/IntervalTimer/Resources/Sounds", isDirectory: true)
try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
for sound in sounds {
  let url = outputDirectory.appendingPathComponent("\(sound.name).caf")
  try cafData(finalize(sound.render())).write(to: url)
  print("wrote \(url.path)")
}
