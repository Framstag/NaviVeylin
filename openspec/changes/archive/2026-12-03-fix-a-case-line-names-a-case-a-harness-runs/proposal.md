# Proposal — a `**Case**:` line names a case a harness really runs

## Why

**Root cause.** Five `**Case**:` lines in three shipped specs name something no declared harness lists, so
`bash tools/check-case-names.sh` refuses the whole tree and the `Offline gates` job is red on `Check case-name
traceability` on every push to `main` — the build workflow's only red step (run `46821729353`, issue #1155). The five
are three shapes of one mistake: the line is checked as an identifier, and nothing writes it back from the case, so a
misspelt form, a path and a deleted case all look the same to a reader and are refused only here.

- **A hash form missing its class** — `openspec/specs/auto-smooth-follow/spec.md:257` and `:264` cite
  `auto#theCarOverlayOffsetIsTheFramesShift`. The case exists: `class AutoMapRendererDisplayedViewportTest` at
  `auto/src/test/java/com/naviveylin/auto/AutoMapRendererDisplayedViewportTest.kt:23`, with
  `fun theCarOverlayOffsetIsTheFramesShift()` at `:26`. The citation drops the class, and `module#case` is not a form
  the Gradle row resolves. The file's own six other `**Case**:` lines already carry the resolvable form
  (`auto: AutoMapRendererTest.cornerOvershootStaysInBand`, `:117`).
- **A path where the case name goes** — `openspec/specs/current-road-info/spec.md:155` carries
  `` `MapCanvasScreenChromeBand.kt:340` `` in the case position, and the checker reads the bare class
  `MapCanvasScreenChromeBand` out of it. The tree's way out is the shipped `none — <reason>` form with the pointer in
  prose (`auto-smooth-follow/spec.md:243`).
- **A case no suite lists** — `openspec/specs/agent-issue-loop/spec.md:5301` cites
  `run#doesNotCloseOnAMergeTheBaseCannotTake`, and `:7512` cites `core#theBudgetDecisionIsOneObject`.
  `bash tools/loop/tests/loop-selftest.sh --list` prints 613 names and carries neither; `git show 0e3259a3 --
  tools/loop/tests/cases/run.sh` shows #1124 removed `case_run_doesNotCloseOnAMergeTheBaseCannotTake` together with
  the live-tree refusal it drove; and `tools/loop/core/Budget.java` — the verb the second belongs to — is not in the
  tree (`tools/loop/core/` holds `AgentCommand`, `Bounds`, `CaseList`, `Json`, `LoopCore`, `State`).

**The red test.** A bash check writes no JUnit XML; the red is the shipped checker's own refusal.
`evidence/red-on-head-case-names.txt`: on the run's base `839f49c1`, `bash tools/check-case-names.sh` prints
`CASE-NAMES: refused unresolved=5 duplicates=0 rows=0 undeclared=0 hinges=0` and exits `1` (2026-12-03T05:37Z).
`evidence/green-check-case-names.txt`: after this change the same command prints
`CASE-NAMES: ok harnesses=41 lines=1701 named=1505 none=102 unnamed=94 unclaimed=6042` and exits `0`
(2026-12-03T05:38Z). The check's own falsification, `evidence/check-case-names-selftest.txt`, is 12/12 green.

**The item counted four names; the tree holds five.** The fifth, `agent-issue-loop/spec.md:7512`
(`core#theBudgetDecisionIsOneObject`), is newer than the item and is the same mechanism in the same file, so it
travels in this change rather than being left as a second red line behind the first.

**Surface — seven sites in five files**, counted with
`grep -rn 'doesNotCloseOnAMergeTheBaseCannotTake\|core#theBudgetDecisionIsOneObject' openspec/specs guidelines tools`
and with the checker's own five refusals: the five `**Case**:` lines (three spec files), plus the two prose sites that
name the removed case and are not read by the checker at all —
`guidelines/Backlog.recipes.md:1615`, whose sentence also names mutations 883.4 and 58.2 that
`tools/loop/tests/loop-mutations.sh` no longer carries (only 883.2 does), and the comment at
`tools/loop/worktree.sh:791` that measured the one-path-a-line shape on the removed case. Left alone they would go on
naming a case the tree does not run, which is the same defect one file further out.

**Owning requirement.** `openspec/specs/change-readiness/spec.md:133` — "A scenario's case name resolves to exactly
one harness": every `**Case**:` line in a shipped spec names a case exactly one declared harness runs.

**Owning guideline section.** `guidelines/BuildTests.md` §6, the rule this change applies: "a scenario names a case
that resolves to exactly one harness … a name no row lists is a refusal", with the command
`bash tools/check-case-names.sh` and the falsification `bash tools/tests/check-case-names-selftest.sh`.

## What changes

Five `**Case**:` lines and two prose sentences, and nothing else:

| file:line | today | after |
|---|---|---|
| `auto-smooth-follow/spec.md:257`, `:264` | `auto#theCarOverlayOffsetIsTheFramesShift` | `auto: AutoMapRendererDisplayedViewportTest.theCarOverlayOffsetIsTheFramesShift` |
| `current-road-info/spec.md:155` | `` `MapCanvasScreenChromeBand.kt:340` `` in the case position | `none — …` with the path in prose |
| `agent-issue-loop/spec.md:5301` | `run#doesNotCloseOnAMergeTheBaseCannotTake` | `none — …` naming what was removed and the two cases that measure the halves |
| `agent-issue-loop/spec.md:7512` | `core#theBudgetDecisionIsOneObject` | `none — …` naming the absent verb |
| `guidelines/Backlog.recipes.md:1615` | the removed case and mutations 883.4/58.2 | the current case and mutation 883.2 |
| `tools/loop/worktree.sh:791` | the measurement attributed to the removed case | the same measurement, and the current case that asserts the shape |

## Spec delta: none, and why

The requirement is not restated: `change-readiness`' "A scenario's case name resolves to exactly one harness" already
says a `**Case**:` line must name a case one harness runs, and none of the five lines was missing — each named
something the registry could not resolve. A delta would repeat the requirement verbatim and merge no sentence the tree
does not already carry, so this change edits the shipped specs directly (`skip_specs: true`) and the checker is what
verifies it.

## Not closed here

`agent-issue-loop/spec.md:5301`'s scenario — the run blocks the item instead of closing it when its own merge attempt
is refused — has no case since #1124 removed the one that drove it; `none` says so on the line and the two cases that
measure the refusal's shape and the record's reading are named beside it. Writing that case is a behavioural gap of
the loop suite, not a citation, and it needs its own item.
