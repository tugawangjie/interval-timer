# 2. Support multiple cycles per routine

Date: 2026-12-20

Status: Accepted

## Context

A routine had exactly one cycle: a list of intervals repeated a fixed number of times, between an optional warmup and cooldown.
Physical testing showed that real workouts have several blocks, for example a warmup, five rounds of 30 seconds on and 30 seconds off, a second block with its own intervals and repeat count, then a cooldown.
The owner requested this change, so the spec (the source of truth) is amended and marked as an owner-requested addition.

Users already have routines stored in the SwiftData store on a physical device, and the update must not lose them.
SwiftData fetches crash when one model has several relationships to the same type, so a second relationship from routine to interval is not an option.

## Decision

We will model a routine as warmup, an ordered list of `CycleSpec` values, and cooldown.
A `CycleSpec` has an id, an optional name, one to 20 intervals, and a repeat count of 1 to 99.
A routine has one to 10 cycles.
The duration of a cycle is derived (sum of its intervals times its repeat count) and never stored, so "five minutes of a one-minute cycle" is a repeat count of 5.

We will run the warmup once, then each cycle in order with all of its rounds before the next cycle starts, then the cooldown once.
Schedule steps carry `.cycle(cycle:round:position:)`.
`nextLabel(after:)` is unchanged, so it crosses a cycle boundary like any other step boundary.

We will report validation issues with the cycle index in the field path (`.cycleCount(cycle:)`, `.cycleIntervals(cycle:)`, `.cycleName(cycle:)`, and `.interval(.cycle(cycle:index:), ...)`) plus `.cycles` for the number of cycles.

We will keep the single relationship from `RoutineRecord` to `IntervalRecord` and add `IntervalRecord.cycleIndex` with a default of 0.
We will keep `RoutineRecord.cycleCount` as the repeat count of cycle 0, written on every save, and store the remaining per-cycle data (id, name, repeat count) as JSON in a new optional `RoutineRecord.cycleMetaData`.
Both additions are additive, so SwiftData opens an old store with a lightweight migration and no versioned schema is needed.
A record with no `cycleMetaData` reads back as one unnamed cycle whose id is the routine id and whose repeat count is `cycleCount`.

We will keep source compatibility for single-cycle code: `RoutineSpec.init(cycle:cycleCount:)`, the `cycle` and `cycleCount` accessors (cycle 0), `Limits.cycleCount`, and `Slot.cycle(index:)`.

## Consequences

- Existing routines, the "Jump Rope HIIT" sample (11:00), and all existing acceptance criteria behave unchanged.
- A migration test opens a store written by the previous schema and reads it back as one-cycle routines.
- The editor and library UI must be extended to show and edit several cycles; accessibility identifiers are unchanged and cycle 0 keeps its current identifiers.
- Cycle metadata in JSON is not queryable by SwiftData predicates, which is acceptable because routines are always loaded whole.
- Keeping `cycleCount` in sync with cycle 0 leaves an older build able to read a newer store as a single-cycle routine, although it would drop the later cycles on its next save.
