# 1. Record architecture decisions

Date: 2026-12-19

Status: Accepted

## Context

Several contributors, human or automated, will work on this codebase in parallel.
Decisions about module boundaries, contracts, and tooling are easy to lose in chat or pull request threads.
A later contributor then cannot tell whether a design is deliberate or accidental.

## Decision

We record each architecturally significant decision as a short Markdown file in `docs/adr/`.
Files are named `NNNN-short-title.md` with a zero-padded, monotonically increasing number.
Each file uses the sections below, in this order.
An accepted record is never rewritten.
To change a decision, add a new record and set the old one to `Superseded by NNNN`.

Template:

```markdown
# N. Title in imperative form

Date: YYYY-MM-DD

Status: Proposed | Accepted | Deprecated | Superseded by NNNN

## Context
Forces at play and constraints, stated neutrally.

## Decision
What we will do, in full sentences, starting with "We will".

## Consequences
What becomes easier, what becomes harder, and follow-up work.
```

A decision is architectural if it affects module boundaries, public contracts, quality attributes, persistence formats, or the toolchain.
Naming or formatting choices belong in `docs/CONVENTIONS.md` instead.

## Consequences

- Contributors can read the history of a boundary before changing it.
- Changes to contracts need a small amount of extra writing.
- Reviewers can reject boundary changes that lack a record.
