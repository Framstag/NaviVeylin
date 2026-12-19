# Tasks — the start names the pre-screen boundary that offered its item

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#theStartNamesTheBoundaryThatOfferedIt`: `state.sh queue` records the pass identifier and read moment on
      `.run.prescreen`, `state.sh start` copies the boundary onto `.current.boundary` and `.live[].boundary`, a
      second queue pass gets a boundary of its own, and `state.sh show` still prints the first reading's identifier
      and moment rather than the later one.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#theStartNamesTheBoundaryThatOfferedIt'` fails on
      the base with `the queue write records the pre-screen pass's own identifier: got empty` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-19T15:06:00Z`).

## 2. The boundary record and the start

- [x] 2.1 `tools/loop/state-queue.sh` — `cmd_queue` parses `--boundary-id` and `--read-at` (defaulting to
      `prescreen-$(now_epoch)-$$` and `iso_utc "$(now_epoch)"`), writes `.run.prescreen = {id, at}` with the queue
      and exclusions, and keeps `.queue`/`.excluded` unchanged.
      Verify: the new case reads non-empty `.run.prescreen.id` and `.run.prescreen.at`, and a second pass writes a
      different id.
- [x] 2.2 `tools/loop/prescreen.sh` — capture the pass identifier and read moment after `loop_resolve` and pass
      them to the `loop_state queue` write, so the recorded boundary is the pre-screen pass's own.
      Verify: the existing `prescreen#` cases still pass and the new case's boundary fields are recorded.
- [x] 2.3 `tools/loop/state-item.sh` — `cmd_start` copies `.run.prescreen`'s `id` and `at` into
      `.current.boundary` and the new `.live[]` entry's `boundary` (`null` when no reading is recorded).
      Verify: the new case reads `.current.boundary.id`, `.current.boundary.at` and the live entry's boundary.
- [x] 2.4 `tools/loop/state-run.sh` — `cmd_show` appends ` · offered by reading <id> at <at>` to its current-item
      line when `.current.boundary.id` is non-empty.
      Verify: the new case sees the first reading's id and moment in `show`, and not the second reading's id.

## 3. The falsification, record and prose

- [x] 3.1 `tools/loop/tests/loop-mutations.sh` — add mutation `1488.1` on `state-item.sh` that drops the boundary
      from `.current`/`.live[]`, with the new case as its guard.
      Verify: `bash tools/loop/tests/loop-mutations.sh 1488.1` reports the new case RED, restores, and reports it
      green again — `evidence/mutation-1488-1.log`.
- [x] 3.2 `guidelines/Backlog.recipes.md` section 7d — one paragraph after the #1472 boundary paragraph recording
      the boundary id/at written by a queue pass, the start copying it to `.current`/`.live[]`, `show` printing it,
      and guard `run#theStartNamesTheBoundaryThatOfferedIt` with mutation `1488.1`.
      Verify: `tools/look.sh '1488' --path guidelines/Backlog.recipes.md` names the paragraph.

## 4. The structural checks this delta owes

- [x] 4.1 `bash -n` on the four edited engine scripts; `tools/check-doc-routes.sh`,
      `tools/check-openspec-hygiene.sh`, `tools/check-rule-routes.sh`, `tools/check-todo-references.sh`,
      `tools/check-case-names.sh`, the bound case `driver#noEngineFileExceedsItsBound`, `openspec validate
      fix-the-start-names-the-boundary-that-offered-it --strict`, and `bash tools/loop/evidence-check.sh
      openspec/changes/fix-the-start-names-the-boundary-that-offered-it --root .` (before archiving).
      Verify: each passes, and the new case passes in the gate's own tally.
