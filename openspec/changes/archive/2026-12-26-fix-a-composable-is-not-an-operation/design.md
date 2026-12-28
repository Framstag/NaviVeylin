# Design — the annotation is carried to the declaration, and the name is read as a component

## Context

See `proposal.md` — Why. What constrains the design:

- **The census is one pass, no judgement** (`census.awk:1-23`): it reads identifiers and their roles line by
  line and decides nothing; `check-glossary.sh` decides what the counts mean. The fix stays a role
  assignment, not a new refusal.
- **The annotation is not on the declaration's line.** `@Composable` sits on the line — or one of the
  annotation lines — before `fun`, so the pass has to carry it forward to the declaration it annotates.
- **The role already exists.** `component` is the role the camel-case split writes for a compound
  identifier's head and tail words (`census.awk:102-104`); the fix reuses it rather than adding a role the
  guideline does not name.

## Goals / Non-Goals

Goals: a `@Composable` function's name and its camel-case head word read as a `component`, so a declared
operation surface is not reported as `drift` beside it.

Non-goals: renaming a function; a new refusal; reading a `fun`'s annotations beyond `@Composable`; changing
which rows exist or how any other role is read.

## Decisions

**Carry the annotation, do not guess from case.** A `composable` flag is set on a line that starts with
`@Composable`, kept across the annotation lines that follow it, and consumed by the declaration it annotates.
The declaration's name is read as a `component` (`cmpname`) and its head word inherits `component` through
the existing camel-case split. Case alone is not used: a PascalCase function is a convention, and the
annotation is the fact.

**No new refusal.** A composable beside a declared operation surface is not a finding; the composable was
never in the operation role, so there is nothing for a refusal word to name.

## Risks

A `fun` whose parameter carries a `@Composable` lambda (`fun foo(content: @Composable () -> Unit)`) is not a
composable and is not read as one: only a line that *starts* with the annotation, or the annotation lines
immediately above, set the flag.

## Open decisions

none
