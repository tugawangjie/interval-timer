# Conventions

Concrete rules for this repository.
They apply to contributors, human or automated.
Where a rule here conflicts with `spec.md` or `plan.md`, those win and this file must be updated.
Automated tools enforce formatting (`make lint`); everything else is enforced in review.

## Principles

- Optimize for the next reader who has no chat history and no ticket.
- Prefer explicit, greppable names over clever ones.
- State intent and constraints in text; let the code show mechanics.
- Keep rules few and checkable.
  A rule that no tool or reviewer can verify gets deleted.

## File header template

Every Swift file starts with this header, then a blank line, then imports.
The header is plain comments, not doc comments, so it does not appear in generated docs.

```swift
//
//  FileName.swift
//  Module or target name
//
//  Purpose: one sentence on what this file is responsible for.
//  Owner: task ID or area (for example T04 Workout engine).
//  Depends on: key types or protocols it relies on, or "none".
//  Must not import: frameworks that would break layering, or "n/a".
//
```

Rules:

- No author names, dates, or copyright boilerplate beyond what the project requires.
- The file name in the header matches the real file name.
- Keep `Purpose` to one sentence.
  If it needs two, the file does too much.
- One primary type per file, named after the file.
  Small private helpers and extensions may share the file.
- Directories whose ownership is not obvious from the layout in `plan.md` get a short `README.md` listing what they own and what they must not import.

## Doc comments (Swift DocC style)

Use `///` with Swift's Markdown dialect.

- Every public or package-visible symbol has a doc comment.
  In the app target, document every non-private type and every protocol requirement.
  Trivial private members need none.
- The first line is a one-sentence summary ending in a period.
  Describe what the symbol is or does, not how.
  Methods without a return value use a verb phrase; properties and types use a noun phrase.
- Add a blank `///` line, then detail only when the summary cannot carry it: units, ranges, threading, side effects, invariants.
- Use the standard fields when they apply, in this order: `- Parameters:`, `- Returns:`, `- Throws:`.
  Skip fields that only restate the signature.
- State units in names or docs, for example "seconds".
- Use asides sparingly: `- Note:`, `- Important:`, `- Precondition:`, `- Warning:`.
- Link symbols with double backticks, for example ``Cue``, ``RoutineSpec/totalDuration``.
- Reference the spec by section or acceptance criterion ID when a rule comes from it, for example "Spec: Running a workout".
- Do not use `// MARK:` as a substitute for structure.
  Use it only to group extensions or protocol conformances in long files.
- Use `// TODO(T07):` with a task ID or `// FIXME(T07):` for known gaps.
  Bare TODOs are not allowed.
- Comments explain why.
  Delete comments that restate the code.

Example:

```swift
/// The total running time of a routine, excluding the get-ready countdown.
///
/// Computed from the warmup, the cycle repeated ``cycleCount`` times, and the cooldown.
/// - Returns: Whole seconds.
public var totalDuration: Int { ... }
```

## Naming and labeling

Follow the Swift API Design Guidelines, plus:

- Types, protocols, and enum cases: `UpperCamelCase` for types, `lowerCamelCase` for cases.
- Clarity at the point of use beats brevity.
  Spell words out: `remainingSeconds`, not `remSecs`.
- Booleans read as assertions: `isPaused`, `hasWarmup`.
- Protocols describing a capability end in `-ing` or `-able` or are plain nouns for services, for example `CuePlaying`, `WorkoutClock`.
  Test fakes are named `Fake<Protocol>`, for example `FakeWorkoutClock`.
- View models end in `ViewModel`; views end in `View`; the screen entry view is `<Feature>View`.
- Spec terms are used verbatim: Routine, Interval, Cue, Warmup, Cycle, Cooldown.
  Do not invent synonyms such as "set", "round", or "step" for these.
  "Step" is reserved for the schedule's ordered output.
- Files are named after the primary type.
  Extensions use `Type+Topic.swift`.
- Directory names are `UpperCamelCase` for features and services, matching `plan.md`.
- User-visible strings come from one place per feature and are written in sentence case.
- Accessibility labels describe purpose for VoiceOver ("Pause workout"), and are separate from identifiers.

## Accessibility identifier scheme

All identifiers come from the `AccessibilityID` enum in `App/IntervalTimer/Support/`.
Never write identifier strings inline in views or tests.

Format: `<screen>.<element>` or `<screen>.<element>.<qualifier>`, lowercase, dot-separated, camelCase within a segment.

- Screen segment: `library`, `editor`, `run`, `done`, `cuePicker`.
- Element segment: a noun for the thing, or a verb for an action control: `save`, `pause`, `stop`, `countdown`, `next`, `total`.
- Qualifier: a stable key, never display text that can change or localize.
  Use the model `id` or an index, for example `library.row.<uuid>`, `editor.interval.<index>.label`.
  Prefer index for position-dependent tests and `id` for entity-dependent tests.
- Every interactive element and every element a test asserts has one identifier.
- Container identifiers use the container noun (`library.list`); do not put an identifier on a container and its only child for the same purpose.
- Adding a case: append to the enum under the owning screen's section, with a one-line doc comment.
  Renaming or removing a case needs a search of the UI tests in the same commit.

## Tests

- Unit tests use Swift Testing (`import Testing`); UI tests use XCTest.
- Test files are named `<TypeUnderTest>Tests.swift`.
- Test names describe behavior as a sentence:
  - Swift Testing: `@Test("Resume continues from the exact remaining time") func resumeKeepsRemainingTime()`.
  - XCTest: `test_<condition>_<expectedResult>`, for example `test_saveWithEmptyLabel_isDisabled`.
- Link tests to the spec: put the acceptance criterion ID in the display name or a `.tags` entry when one exists.
- One behavior per test.
  Arrange, act, assert, separated by blank lines.
- Use fakes and a fake clock; no real sleeps or real time in unit tests.
- UI tests query by `AccessibilityID` only, except when asserting the text itself.
- A flaky test is a bug.
  Fix or delete it; do not retry around it.

## Architecture decision records

- Location: `docs/adr/`, files named `NNNN-short-title.md`.
- Template and process: `docs/adr/0001-record-architecture-decisions.md`.
- Write a record when you change a module boundary, a shared contract, the persistence format, or the toolchain.
- Never edit an accepted record's decision; supersede it with a new one.

## Commit hygiene

- Subject: imperative mood, capitalized, no trailing period, around 50 characters.
- Body, when the subject cannot carry the reason: wrapped at 72 characters, leads with why, then constraints and user-visible effect.
- No vague subjects ("fix bug", "update", "changes").
- One logical change per commit; formatting-only changes go in their own commit.
- Stage explicit paths.
  Review `git diff --staged` before committing.
- Do not include tool or assistant attribution, co-author trailers, or ticket-only messages.
- Do not hand-edit changelogs or generated files.
- Hand-off notes for a task go in the commit body or pull request description.

## Formatting and lint

- `swift format` from the Xcode toolchain, configured by `.swift-format` at the repo root.
- `make lint` runs `swift format lint --strict --recursive`; it must be clean.
- `make format` applies fixes.
  Run it before committing; do not hand-format.
- Swift 6 language mode, strict concurrency, warnings as errors.
- Suggested `.swift-format` settings: 2-space indent, line length 100, `OrderedImports`, `NoBlockComments` on, `AllPublicDeclarationsHaveDocumentation` on for the package.
- Do not disable a rule inline without a comment explaining why.

## Markdown

- One sentence per line.
- Plain hyphens, never em dashes.
- Do not name tools or assistants; refer to "contributors, human or automated".

## Sources

- Swift.org, API Design Guidelines: https://swift.org/documentation/api-design-guidelines/
- Apple, Writing symbol documentation in your source files: https://developer.apple.com/documentation/xcode/writing-symbol-documentation-in-your-source-files
- Swift repository, Documentation Comment Syntax: https://github.com/swiftlang/swift/blob/main/docs/DocumentationComments.md
- Apple, Writing documentation (DocC): https://developer.apple.com/documentation/xcode/writing-documentation
- AGENTS.md open format: https://github.com/coder/agents.md
- Agentic AI Foundation, Writing an effective AGENTS.md: https://aaif.io/blog/writing-an-effective-agents-md
- Addy Osmani, AGENTS.md - giving agents project context: https://addyosmani.com/agents/15-agents-md/
- Michael Nygard, Documenting Architecture Decisions (2011): https://thinkrelevance.com/blog/2011/11/15/documenting-architecture-decisions
- Martin Fowler, Architecture Decision Record: https://www.martinfowler.com/bliki/ArchitectureDecisionRecord.html
