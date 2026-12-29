# Fix: the run's six counts are derived once in the core

LOOP-ROUTE: guidelines/Backlog.md §7

## Why

**Root cause.** The run's six counts are re-derived independently at each reader: six `jq` expressions in
`tools/loop/report.sh:147-158`, one `jq` line in the live `show` (`tools/loop/state-run.sh:146`) and one in the
state's own report (`tools/loop/state-readers.sh:65`), with no single owner and no case comparing them, so a change
in one spelling is invisible in the other.

**Evidence.** `./tools/look.sh 'result == "done"' --path tools/loop --files` prints `LOOK: 11 matches in 4 files`
and names the three count readers (`tools/loop/state-readers.sh` 3, `tools/loop/report.sh` 6,
`tools/loop/state-run.sh` 1; the remaining matches are the row and the epic/route figures, not the six counts).
The eight six-count derivations are `report.sh:147`, `:152`, `:153`, `:154`, `:155`, `:158` and the two `jq` lines
above. The typed core already carries `tools/loop/core/Json.java`, `State.java` and `Report.java`; `State.java`'s
own `counts` verb models the typed state's `verdict` vocabulary (`closed, blocked, skipped, cut, refused, pending`)
pinned by `core#theAnswerIsOneJsonDocument`, not the run report's recorded `.result` vocabulary.

**Owning requirement.** `openspec/specs/agent-issue-loop/spec.md` — the delta adds "The run's six counts have one
spelling" (capability `agent-issue-loop`). The owning guideline is `guidelines/Backlog.md`, under "The protocol's
one owner is the core".

**Red test on HEAD.** `report#theSixCountsHaveOneSpelling` fails on HEAD: `loop_core report --state … --counts`
answers `loop-core: report does not know '--state'` because the core has no derivation of these six counts. Ran
`bash tools/loop/tests/loop-selftest.sh --case report#theSixCountsHaveOneSpelling` at 2026-12-21T23:24:21Z —
`tests=1 failures=1` (`evidence/red-on-head.xml`, `evidence/red-on-head.log`). The case also asserts, on a state
carrying one authored closure, one adopted closure, one falsified item, one skip, one block and one cut, that the
report, the state's own report and the live `show` each print the counts the core answered.

**Surface.** 8 six-count derivation sites over 3 engine files, 1 case added, 0 rewritten, 0 fixtures realigned;
bounds in `tools/loop/layout.tsv` raised for the grown files — `./tools/look.sh 'result == "done"' --path tools/loop --files`.

## What changes

- `tools/loop/core/Report.java` derives the six counts once from the state file (`report --state <file> --counts`)
  and answers one JSON document: `{"closed":N,"adopted":N,"misdiagnosed":N,"skipped":N,"blocked":N,"cut":N}`.
- `tools/loop/report.sh` calls the core once and reads the six values from that document.
- `tools/loop/state-run.sh` (`show`) and `tools/loop/state-readers.sh` (`report`) pass the same document into their
  `jq` filters instead of re-deriving any count.
- `tools/loop/shared.tsv` records the two new `loop_core` readers; `tools/loop/layout.tsv` records the grown files.
- `guidelines/Backlog.md`, "The protocol's one owner is the core", states that the six counts have one derivation in the core.
- `tools/loop/tests/cases/report.sh`, `tools/loop/tests/loop-case-index.sh` and
  `tools/loop/tests/loop-mutations.sh` carry the one case and its revert-check.

## Out of scope

- The remaining shell `jq` sites (prescreen's and the state family's) stay where they are; they move onto
  `core/Json` when a consumer is touched.
- `State.java`'s typed state vocabulary and its `state counts` verb are not changed.

## Impact and rollback

Affected files and modules: `tools/loop/core/Report.java`, `tools/loop/report.sh`, `tools/loop/state-run.sh`,
`tools/loop/state-readers.sh`, `tools/loop/shared.tsv`, `tools/loop/layout.tsv`, `tools/loop/tests/cases/report.sh`,
`tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh`, `guidelines/Backlog.md` and the
capability delta `specs/agent-issue-loop/spec.md`. Additive: the printed report lines keep their shape and wording.
Rollback is `git revert` of the change; no state field is added or rewritten.
