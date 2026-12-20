# Interval Timer

An iPhone interval timer for jump rope style workouts.
You build routines (warmup, repeated cycle, cooldown) with a sound or spoken cue per interval, and run them with the phone locked while music plays.
Behavior is defined in `spec.md`, architecture in `plan.md`, and work items in `tasks.md`.

## Getting started

```
make bootstrap   # installs XcodeGen if missing and generates the Xcode project
make test        # lint, then core, app, and UI tests
```

Other targets: `make generate`, `make lint`, `make format`, `make test-core`, `make test-app`, `make test-ui`, `make test-ui-repeat`.
