# AGENTS.md

Instructions for contributors, human or automated, working in this repository.
Keep this file short.
Details live in the docs linked at the bottom.

## What this is

An iPhone interval timer (SwiftUI, SwiftData, ActivityKit, AVFoundation).
iOS 17.0 minimum, iPhone only, portrait only, no third-party runtime dependencies.

## Source of truth

- `spec.md` defines behavior and wins any disagreement.
- `plan.md` defines architecture, toolchain, and testing.
- `tasks.md` defines work items and which files each one owns.
- If a change alters what the user sees and the spec is silent, stop and report it instead of guessing.

## Repo map

- `Packages/IntervalCore/` - pure Swift package: domain, schedule, engine, persistence, activity attributes.
  No UIKit, SwiftUI, or AVFoundation imports.
- `App/IntervalTimer/` - app target: `App/`, `Features/{Library,Editor,Run}`, `Services/{Audio,LiveActivity,System}`, `Support/`, `Resources/`.
- `App/IntervalTimerWidgets/` - Live Activity and Dynamic Island.
- `App/IntervalTimerTests/` - app unit tests with fakes.
- `App/IntervalTimerUITests/` - end-to-end UI tests.
- `docs/` - conventions and architecture decision records.

Dependencies point downward only: Features -> Services protocols -> IntervalCore.

## Commands

Run `make` targets, not raw tool invocations, once the Makefile exists.

- `make bootstrap` - install XcodeGen and generate the project.
- `make generate` - regenerate the Xcode project after adding or removing files.
- `make lint` - `swift format lint --strict`.
- `make format` - apply `swift format`.
- `make test-core`, `make test-app`, `make test-ui` - one test layer each.
- `make test` - lint plus all layers.
  Must pass before work is considered done.

## Conventions (summary)

- Follow `docs/CONVENTIONS.md` for file headers, doc comments, naming, test names, and accessibility identifiers.
- Every interactive or asserted UI element gets an `AccessibilityID` case.
  UI tests query by identifier, never by visible text.
- Views contain layout only.
  Logic lives in view models or IntervalCore.
- Platform APIs sit behind protocols so tests can use fakes.
- Never commit the generated `*.xcodeproj`.

## Ownership rules

- Edit only the files your task owns in `tasks.md`.
- Shared contracts (protocols, `AccessibilityID`, launch arguments) change only through the contracts task or an explicit hand-off note.
  A feature may append identifier cases for its own screen only.
- Each directory with non-obvious ownership has a short `README.md` or a header on its entry file stating what it owns and what it must not import.
- Record any decision that changes a boundary or contract as an ADR in `docs/adr/`.

## Commits and pull requests

- Imperative, capitalized subject around 50 characters, no trailing period.
- Body wrapped at 72 characters and leads with why.
- One logical change per commit.
- Stage explicit paths, never `git add -A`.
- Never edit auto-generated files or changelogs by hand.
- Do not name tools or assistants in commits, code, or docs.

## Markdown

- One sentence per line.
- Plain hyphens only, no em dashes.

## Pointers

- `docs/CONVENTIONS.md` - the concrete rules.
- `docs/adr/` - decision records, start at `0001-record-architecture-decisions.md`.
- `README.md` - project overview.
