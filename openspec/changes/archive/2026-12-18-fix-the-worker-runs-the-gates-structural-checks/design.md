# Design — one deterministic pass in the worker's self-grading block

## Root cause

`tools/loop/prompts/worker.md:212` ("Grade your own diff before you hand it over") tells the worker to grade its diff
against the review contract's four prose predicates and nothing else. The gate's own scope map
(`tools/loop/gate.sh --plan`, reading `LOOP_GATE_SUITES` at `tools/loop/loop.conf:1303`) already knows every
deterministic check a delta owes by path — `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
`tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`, `tools/check-case-names.sh` and
`driver#noEngineFileExceedsItsBound` for every engine file the diff grows — and each answers in seconds and names its
own repair. Because the prompt names none of them, the writer hands over a diff with a structural edge intact and
learns about it only when the gate's minutes have run.

## The single fix

One paragraph in the same self-grading block, after the four predicates: ask for the gate's own scope map
(`{{GATE_CMD}} --plan --base {{BASE}}`) and run the deterministic structural checks it selects for the diff before
the line that ends the session — naming the five checks and the bound case, that each names its own repair, and that
the pass closes nothing, waives nothing and re-runs no suite. A new requirement, "The change child runs the
deterministic checks its gate's scope map selects", states the rule with its own scenario; the scenario
`prompt#workerGradesItsOwnDiffBeforeItReports` gains the assertions that the rendered prompt names the pass, the
checks, the bound case, "names its own repair" and "closes nothing, waives nothing and re-runs no suite" —
`tools/loop/tests/cases/prompt.sh:90`.

The guideline paragraph in `guidelines/Backlog.recipes.md` section 7a that states the child grades its own diff first
carries the same rule in one sentence more. The recorded `LOOP_WORKER_PROMPT_MAX_BYTES` bound in
`tools/loop/loop.conf` rises from 30 500 to 32 000 with its measured-render comment (31 476 B in this clone, up from
30 421 B).

## Alternatives the evidence eliminated

- **A second engine script that computes the deterministic set for the child.** Rejected: `tools/loop/gate.sh`'s
  `--plan` already prints exactly what the gate owes for the delta, and a second reading of `LOOP_GATE_SUITES` would
  be a second map to drift. The prompt sends the child to that one call.
- **Hard-coding the check list in the profile and rendering a placeholder.** Rejected: the prompt already names
  project tooling (`tools/look.sh`, `tools/loop/evidence-check.sh`), the named checks answer by their own paths in
  this project, and a placeholder would move a project fact the prompt already owns into another config key with no
  new portability gain.
- **Letting the pass run whole suites or waive failures.** Rejected: the pass is not a second gate; it runs only the
  seconds-long deterministic checks the scope map selects, closes nothing, waives nothing and re-runs no suite.

## Blast radius and rollback

One prompt paragraph, one guideline paragraph, one extended spec requirement, four assertions in one existing case, a
layout bound raised for the case file, a raised prompt bound with its comment, and one mutation record (`1433.1`).
Rollback is those edits reversed; no compiled file and no engine script changes behaviour.

## Open decisions

none
