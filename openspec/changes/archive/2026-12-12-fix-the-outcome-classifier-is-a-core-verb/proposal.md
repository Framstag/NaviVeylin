# Proposal — the outcome classifier is a core verb

## Why

**Observed ✗.** Which class a block site writes, and the sentence a person reads beside it, is shell in
`tools/loop/evidence.sh`: ten `class_<name>` functions read the step's record through `step_input_field` and build their
sentence in place (`tools/loop/evidence.sh:1006`–`:1059` before this change). Every case that proves one of those
sentences therefore starts a shell, sources `lib.sh` and `evidence.sh`, and fills a record of twenty-five fields before
it can assert a string — and the sentence itself can only be read by the arm's own entry, never answered alone
(issue #1173's first step: "the outcome classifier first, then claim").

**Root cause, one sentence.** The classifier's decision — the class, the sites it answers and the sentence each site
writes — is code beside the entry rather than code behind it, so no case can ask it a question without starting the
engine that calls it.

**The red test.** `core#theClassifierAnswersEveryClassThatBlocks` fails on the base commit
`cf8f84f28698c15704e354c9a2564fce05cee3c4` with `loop-core: unknown verb 'classify'` — the core has no classifier to
ask (`evidence/red-on-base.log`, 1 of 1 case failed at 2026-12-12T15:22:31Z) — and passes with the verb in place.

**Owning requirement.** `agent-issue-loop` — the modified requirement "Each block class is one function of the step's
record" (`specs/agent-issue-loop/spec.md` in this change), whose scenarios are
`core#theClassifierAnswersEveryClassThatBlocks` and `core#theShellEntryHandsTheRecordOver`. The record the core reads is
the landed requirement "The step's input is one named record" (issue #1315); this change moves who reads it, not what it
carries.

**Owning guideline.** `LOOP-ROUTE: guidelines/Backlog.recipes.md §7d` — "Refusals, records and the landing" carries
the engine's rule that a refusal is recorded with its class and its reason, which is what a block class is.

## What Changes

- **`tools/loop/core/Classify.java`** — the new verb: the ten classes and the nineteen sites they answer, the sentence
  each site writes byte for byte, the record's twenty-five field names, and three refusals (a class the core does not
  carry, a site the class does not know, a field the record does not carry). `--verdict` prints the two lines
  `step_classify` already read; without it the same answer is one JSON object.
- **`tools/loop/core/LoopCore.java`** — one dispatch arm, one usage line, and nothing else moved.
- **`tools/loop/evidence.sh`** — `class_core` hands the record over and the ten `class_<name>` functions become the
  one-line entry that prints the core's answer; `step_classify` keeps its refusals, its field filling and its `block()`
  call unchanged, so every arm's call site and every arm's behaviour stand as they were.
- **`tools/loop/core/CaseList.java`**, **`tools/loop/tests/loop-cases.sh`** and
  **`tools/loop/tests/loop-case-index.sh`** — two cases, in all three sets the suite reads.
- **`tools/loop/tests/cases/step.sh`** — the probe of `step#uncommittedAndRefusedAreFunctionsOfTheRecord` reads the
  engine's library through `$here` like every other caller (it built `$here` from a file path, which no shell can
  resolve), and its `refused gate-closed` expectation is the sentence the arm writes rather than a label the arm has
  not written since #1317 — that case is red on the base commit for exactly that reason (`evidence/red-on-base.log`).
- **`tools/loop/layout.tsv`** — `class_core` is owned by `evidence.sh`, and the note records what moved the file's
  length.
- **`tools/check-portability.sh`** — the core's classifier names the ten block classes, which is the vocabulary the
  engine's own table (`tools/loop/block-classes.tsv`) declares; the file joins `CaseList.java` in the printed exclusion
  list rather than the class names becoming configuration the engine would have to read.
- **`tools/loop/block-classes.tsv`** — its header names the core as the file that answers a site's sentence.

## Impact

Engine-only: `tools/loop/`, its tests and the portability check. No app code, no Gradle module, no user-visible
behaviour. A blocked item's class, its `stopReason` and its sentence are unchanged byte for byte
(`evidence/shell-parity.log`), so every archived report reads the same.
