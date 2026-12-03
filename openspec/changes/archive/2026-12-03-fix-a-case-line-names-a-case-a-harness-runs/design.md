# Design — a `**Case**:` line names a case a harness really runs

LOOP-ROUTE: guidelines/BuildTests.md §6

## Root cause

`guidelines/BuildTests.md` §6 gives the checker its rule: a `**Case**:` line is read as an identifier and resolved
against `tools/case-harnesses.json`, which carries one row per declared suite. Five such lines in three shipped specs
name something no row lists, so `bash tools/check-case-names.sh` refuses the whole tree —
`CASE-NAMES: refused unresolved=5 duplicates=0 rows=0 undeclared=0 hinges=0`, exit `1` on the run's base
`839f49c1` (`evidence/red-on-head-case-names.txt`) — and the `Offline gates` job's `Check case-name traceability`
step is red on every push to `main` (run `46821729353`). One mechanism explains all five: the line is written by hand
and nothing writes it back from the case a harness lists, so three different mistakes look the same to the checker.

- **A hash form missing its class** — `openspec/specs/auto-smooth-follow/spec.md:257`, `:264` cite
  `auto#theCarOverlayOffsetIsTheFramesShift`. The case exists (`AutoMapRendererDisplayedViewportTest.kt:26`) and the
  registry's resolvable form for that suite is `module: Class#method`; `module#case` resolves nothing.
- **A path in the case position** — `openspec/specs/current-road-info/spec.md:155` puts
  `` `MapCanvasScreenChromeBand.kt:340` `` after `**Case**:`, so the checker reads a file name as a case name.
- **A citation of a case the suite no longer runs** — `openspec/specs/agent-issue-loop/spec.md:5301` names
  `run#doesNotCloseOnAMergeTheBaseCannotTake`, which `0e3259a3` (#1124) removed with the live-tree refusal it drove,
  and `:7512` names `core#theBudgetDecisionIsOneObject`, whose verb is not in the tree (`tools/loop/core/` holds no
  `Budget`). Neither is a misspelling; both are a line left behind by a removal that also removed the case.

## The single fix

Rewrite the five lines to a form the registry resolves, or to `none — <the reason>`, and repair the two prose sites
that name the removed case and are not read by the checker at all:

- the two `auto#` lines become `auto: AutoMapRendererDisplayedViewportTest.theCarOverlayOffsetIsTheFramesShift` — the
  form the same file already writes on its six other case lines (`:117`);
- `current-road-info/spec.md:155` becomes `none — …` with the path in prose, which is the form
  `auto-smooth-follow/spec.md:243` already uses for a scenario whose case the suite carries elsewhere;
- the two `agent-issue-loop` lines become `none — …` naming what was removed and, for the merge refusal, the two cases
  that measure the halves it left behind (`worktree#theRefusalNamesThePathsTheRecordCarries` and
  `report#theRefusedLandingIsReadFromTheRecord`);
- `guidelines/Backlog.recipes.md:1615` names those two cases and mutation `883.2` instead of the removed case and the
  mutations `883.4` and `58.2` that went with it;
- `tools/loop/worktree.sh:791` keeps its measurement and attributes it to the case that asserts the shape. The
  comment's `awk` and `clause` lines are untouched, and `bash tools/loop/tests/loop-mutations.sh --check --files
  tools/loop/worktree.sh` still applies all 24 of its records.

## Blast radius

Five files, 18 insertions and 11 deletions: three shipped specs, one guideline paragraph, one shell comment. No
compiled file, no test source, no harness row and no change to `tools/check-case-names.sh` or
`tools/tests/check-case-names-mutations.json` — the checker is what measures this repair, so it is the one file the
repair must not touch. Nothing in the tree reads these lines except the checker, which compares identifiers and reads
no sentence: the `auto:` form adds no row to `tools/case-harnesses.json`.

## Rollback

Revert the commit. The five lines return to the text on `839f49c1` and the checker is red again with the same five
refusals and nothing else changed — the check is the only reader, and a red check is the state the base is in.

## Alternatives the evidence eliminated

- **An alias so the registry accepts `auto#theCarOverlayOffsetIsTheFramesShift`** — `case-harnesses.json` is one row
  per suite, not a spelling table; an alias would let a line name a case without saying which class owns it, and the
  same file's six other lines already write the class.
- **Deleting the five `**Case**:` lines** — the checker's own selftest records that "a scenario without a case line is
  not this check's subject", so deleting would turn the tree green while the scenario lost the owner it had. `none —
  <the reason>` keeps the reason where a person reads it — the shape 89 shipped `**Case**:` lines carry, this change's
  three included.
- **Writing the missing `run#doesNotCloseOnAMergeTheBaseCannotTake` case back** — it drove a live-tree refusal whose
  mechanism #1124 removed (the round now takes the paths back before it ends, #1098), so re-writing it is a
  behavioural change to the loop suite and its own item; the `none` line names that gap rather than covering it
  (proposal's "Not closed here").
- **A spec delta for the repair** — `change-readiness`' "A scenario's case name resolves to exactly one harness" is
  unchanged and no sentence of it moves, so a change-relative delta would merge nothing at archive and is declined by
  `.openspec.yaml`'s skip; the checker is the verification.
