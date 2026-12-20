#!/bin/bash
# Purpose: regenerate the single-cycle SwiftData store fixture used by the migration test.
# Usage: scripts/make_legacy_store_fixture.sh [git-ref]   (default: 9920ad8, the last commit
# before multiple cycles). It builds the IntervalCore sources of that ref, writes a store with
# the old schema, and copies it to Packages/IntervalCore/Tests/IntervalCoreTests/Fixtures.
set -euo pipefail
ref="${1:-9920ad8}"
root="$(git rev-parse --show-toplevel)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/Sources/IntervalCore" "$work/Sources/writer"
git -C "$root" archive "$ref" Packages/IntervalCore/Sources/IntervalCore | tar -x -C "$work"
cp -R "$work/Packages/IntervalCore/Sources/IntervalCore/." "$work/Sources/IntervalCore/"

cat >"$work/Package.swift" <<'SWIFT'
// swift-tools-version: 6.0
import PackageDescription
let package = Package(
  name: "Legacy",
  platforms: [.macOS(.v14)],
  targets: [
    .target(name: "IntervalCore"),
    .executableTarget(name: "writer", dependencies: ["IntervalCore"]),
  ])
SWIFT

cat >"$work/Sources/writer/main.swift" <<'SWIFT'
import Foundation
import IntervalCore
import SwiftData

// Fixed ids so the test can assert exact values.
func id(_ n: Int) -> UUID { UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", n))! }
func interval(_ n: Int, _ label: String, _ seconds: Int, _ cue: Cue) -> IntervalSpec {
  IntervalSpec(id: id(n), label: label, duration: seconds, cue: cue)
}

MainActor.assumeIsolated {
  let url = URL(fileURLWithPath: CommandLine.arguments[1])
  let container = try! ModelContainer.routines(mode: .onDiskAt(url))
  let store = RoutineStore(container: container)
  try! store.save(
    RoutineSpec(
      id: id(1), name: "Jump Rope HIIT",
      warmup: interval(11, "Warmup", 120, .speak),
      cycle: [
        interval(12, "Fast skip", 40, .sound(.boxingBell)),
        interval(13, "Rest", 20, .sound(.chime)),
      ],
      cycleCount: 8,
      cooldown: interval(14, "Cooldown", 60, .speak)))
  try! store.save(
    RoutineSpec(
      id: id(2), name: "Plain",
      cycle: [
        interval(21, "A", 30, .speak), interval(22, "B", 15, .sound(.bell)),
        interval(23, "C", 5, .sound(.gong)),
      ],
      cycleCount: 3))
  try! SampleSeeder.seedIfNeeded(container: container)
}
SWIFT

(cd "$work" && swift build -c release --product writer >/dev/null)
out="$root/Packages/IntervalCore/Tests/IntervalCoreTests/Fixtures"
mkdir -p "$out"
rm -f "$work/legacy.store"*
"$work/.build/release/writer" "$work/legacy.store"
sqlite3 "$work/legacy.store" 'PRAGMA wal_checkpoint(TRUNCATE);' >/dev/null
cp "$work/legacy.store" "$out/legacy-single-cycle.store"
echo "Wrote $out/legacy-single-cycle.store"
