# Proposal — the worker runs the deterministic checks its gate's scope map selects

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

**Root cause.** The worker's self-grading block in `tools/loop/prompts/worker.md:212` grades the diff it is about to
hand over against the review contract's prose predicates only, and never runs the deterministic structural checks its
gate's own scope map (`tools/loop/gate.sh --plan`) will refuse it for seconds later. Every structural edge — a rule
a guideline states with no routing row, a requirement over the 500-character bound, a requirement no case names, an
unsatisfied `# files:` declaration, an engine file past its recorded bound — is therefore discovered at the expensive
end of the item, after the gate's minutes, instead of in the minute the writer holds the diff.

**Evidence, verified against the tree (issue #1433).** On the base `1e87db98d9e1d1deaef5587678720bc4e57303fe`,
`tools/loop/prompts/worker.md:212` states the self-grading block, and `tools/look.sh 'check-doc-routes|check-rule-routes|check-openspec-hygiene|noEngineFileExceedsItsBound|check-case-names' --path tools/loop/prompts` finds no
check named in the prompt. The gate's own scope map (`tools/loop/loop.conf:1303`, `LOOP_GATE_SUITES`) already owes
`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`,
`tools/check-todo-references.sh`, `tools/check-case-names.sh` and `driver#noEngineFileExceedsItsBound` by the paths
they answer; each takes seconds against the gate's minutes.

**Red case.** `prompt#workerGradesItsOwnDiffBeforeItReports` fails on the base with the rendered prompt's new
assertions: `'the gate's own scope map' not found` — `XML tests=1 failures=1` (`2026-12-18T10:34:51Z`),
`evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. Transcribed from the runner's summary; the suite writes no
JUnit XML.

**Owning capability.** `agent-issue-loop` — a new requirement, "The change child runs the deterministic checks its
gate's scope map selects", whose scenario names the extended `prompt#workerGradesItsOwnDiffBeforeItReports` case.

**Owning guideline section.** `guidelines/Backlog.recipes.md` section 7a, the paragraph that states the child grades its own
diff first.

surface: one prompt paragraph, one guideline paragraph, one spec requirement extended, three case assertions added to
the existing prompt case, one mutation record, one prompt bound raised — `./tools/look.sh 'Grade your own diff before you hand it over|grades its own diff first' --path tools/loop/prompts --path guidelines` printed 2 matches in 2 files, and the rule's
holders are `tools/loop/prompts/worker.md`, `guidelines/Backlog.recipes.md`, `openspec/specs/agent-issue-loop/spec.md`,
`tools/loop/tests/cases/prompt.sh`, `tools/loop/tests/loop-mutations.sh`, `tools/loop/layout.tsv` and
`tools/loop/loop.conf`.

## Impact

- The worker prompt carries one more paragraph (about 1.1 kB) and the recorded `LOOP_WORKER_PROMPT_MAX_BYTES` bound
  moves from 30 500 to 32 000 with the measured render (31 476 B here), as its own comment records.
- No engine script changes; the structural checks run once in the worker's own session before the diff-ready line,
  and the pass closes nothing, waives nothing and re-runs no suite.
