# Design — the refused pool lever is recorded beside the pool's own measurement

## The root cause

Section 7b of `guidelines/Backlog.recipes.md:315` derives the gate's pool (`:933-948`) and states its default
(`:939`: "default 4"), but the only pool measurement it carries is #801's overlap probe (10 s serial, 3 s at a pool
of 3): the section shows what the pool buys when there is work to overlap, and nothing says what raising it above
four buys on the gate's real profile. On the base commit the refusal is absent from every normative place that states
the key — `tools/look.sh 'raise the pool|raising the pool|wider pool|pool buys|pool.*refus' --path guidelines` →
`0 matches in 0 files` before the delta, and `tools/look.sh '#946'` → `0 matches in 0 files` on the base — so the
section cannot refuse the one lever a reader pushes there.

## The single fix

One paragraph in section 7b, immediately after the pool paragraph (`guidelines/Backlog.recipes.md:948`) and before
"A gate step is held to a bound of its own": the lever is refused, with the profile the archived #944 proposal
records (`tools/loop/gate.sh --base-red --base c3545cfc07b6`, 2026-11-16: 59 steps, 1 772 s, five steps of 60 s or
more at 1 540 s / 87 %, 46 steps under 10 s at 54 s / 3 %), the two giants and the next three named, the
parallelisable surface stated as 54 s, the value left at 4, and the case a future revisit owes
(`gate#thePoolSizeIsPaidForByTheStepsItOverlaps`). The same paragraph names what the 54 s does not include: each
of the five expensive steps is one process, so a wider pool cannot shorten any of them.

The other normative places that assert the key stay as they are: `tools/loop/loop.conf:424-433` states the key's
mechanics for every project that copies the profile, and `openspec/specs/agent-issue-loop/spec.md:4082-4086`
states the mechanism without a value. A second statement of the measurement in either would be the rule stated
twice — `openspec/specs/documentation-ownership/spec.md:259` ("A rule that spans documents names one home": exactly
one of them states the rule normatively and the others reference it).

## Alternatives the evidence eliminated

- **Raise the pool** (the lever the item names). Eliminated by the profile: the five steps that hold 87 % of the
  step time are single processes, so a wider pool cannot shorten any of them, and the overlap-able surface is
  54 s (3 %). A pool of 8 or 16 cannot recover time the profile does not put beside anything; it only loads the
  host and stretches the wall-clock-sensitive cases. Not this change's decision to take either: the item records
  the lever as refused, and an unattended worker may not move a value a person's measurement refused.
- **Leave the tree unchanged and let the tracker item be the record.** Eliminated: `tools/look.sh '#946'` → `0
  matches in 0 files` on the base commit, and the dedup that refuses a re-proposal hashes
  `class|category|claim|anchor` (`tools/issues/create.sh:375-384`), so a lever re-proposed in different words is a
  different fingerprint and is filed as a new item — the record has to be where the reader is.
- **A declared case in `tools/loop/tests/loop-cases.sh`.** Eliminated: the case would read the paragraph this change
  writes, which is a second reading of the record and a guard over prose rather than over behaviour; the item names
  `gate#thePoolSizeIsPaidForByTheStepsItOverlaps` only for a future revisit that moves the value. The probe is
  evidence, runs at this change's verification, and is archived beside it.
- **The `tools/loop/loop.conf` comment.** Eliminated: the profile's comment states the key's mechanics for a project
  that copies the file, not this project's measurement, and the measurement already lives in section 7b beside #801.
  Stating it in both would be the rule stated twice (documentation-ownership spec, `:259`).
- **A row in `guidelines/Backlog.why.md` §13 "Deferred, and why".** Eliminated: §13 is a table of deferrals and
  their reasons. A refused lever is neither deferred nor an adoption decision, and the pool's mechanics, value and
  measurement all live in section 7b, so a rationale-layer row would split one subject across two layers.

## Blast radius

One paragraph in one guideline section, plus this change's own `evidence/`. No case, no fixture, no profile key,
no shell file the gate runs, and no compiled file. Section 7b grows by one paragraph and its figures; no other
section, key or requirement changes.

## Rollback

Reverting the paragraph restores `guidelines/Backlog.recipes.md` byte for byte. The probe then reports
`tests=1 failures=1`, which is the signal the record is gone; no code or key has to be reverted.

## Verification

- The probe green on the changed section (`evidence/after-change.xml` and its log).
- The structural checks the delta owes: `bash -n` of the probe, `tools/check-doc-routes.sh`,
  `tools/check-openspec-hygiene.sh` and `tools/check-change-readiness.sh` over this change.
- No build and no Gradle task is owed because the delta touches no compiled file; the change's own `tasks.md`
  says so instead of running a build "for completeness".
- The gate is deferred to the run's gate child; this worker stops at the diff.

## Open decisions

none

The item's `ITEM_DECISION` block records `none`, and the only fork the item names (raise the pool or record its
refusal) is settled by the item's own measurement: the record is the deliverable, and the value stays 4.
