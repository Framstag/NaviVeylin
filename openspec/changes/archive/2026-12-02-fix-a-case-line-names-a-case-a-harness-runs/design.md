# Design — the five lines, and the three repairs this change refuses to make

LOOP-ROUTE: guidelines/BuildTests.md §6

## Root cause

Five shipped `**Case**:` lines name a token that is not a case any declared harness runs — a case id without its
class, a source path, a case a later change deleted, and a case a doc-only restore claimed — and
`tools/check-case-names.sh` refuses every one of them, which is why `main`'s `Check case-name traceability` step is red
while every other step of that job is green.

## The single fix

Edit the five lines in the three shipped specs. Two forms, both already in the tree:

| line | today | after |
|---|---|---|
| `auto-smooth-follow/spec.md:257` | `auto#theCarOverlayOffsetIsTheFramesShift` | `auto: AutoMapRendererDisplayedViewportTest.theCarOverlayOffsetIsTheFramesShift` |
| `auto-smooth-follow/spec.md:264` | `auto#theCarOverlayOffsetIsTheFramesShift` | same, one case for both scenarios |
| `current-road-info/spec.md:155` | `` `MapCanvasScreenChromeBand.kt:340` `` read as the case | `none — <the guard, its path and line in prose>` |
| `agent-issue-loop/spec.md:5301` | `run#doesNotCloseOnAMergeTheBaseCannotTake` | `none — <the arm #1124 removed, and the two cases that measure each half>` |
| `agent-issue-loop/spec.md:7498` | `core#theBudgetDecisionIsOneObject` | `none — <the verb is not in the tree, with the command that shows it>` |

The `module: Class.method` form is the registry's own (`tools/check-case-names.json`'s `gradle` row, `auto/src/test`);
the `none — <reason>` form is the checker's own (`tools/check-case-names.sh:30`: a line that carries no name-shaped
token is counted and refuses nothing, and whether the reason is present is the readiness checker's rule over a delta).

## Blast radius

Three shipped spec files, text only. No compiled path is touched — `LOOP_GATE_COMPILED_PATTERNS` (`*/src/*`,
`*.gradle.kts`, …) matches none of them — no case is added, so `LOOP_GATE_FIRST_STEPS` owes nothing either, and the
profile states the same conclusion for this class of delta: "a delta that only touches a spec still owes neither"
(`tools/loop/loop.conf:1114`). A reader of the three specifications sees two scenarios whose case line now says a case
cannot exercise it, with the reason that names what does.

## Rollback

`git revert` of the landing commit. Nothing reads a `**Case**:` line at runtime; the only consumer is
`tools/check-case-names.sh`, which goes back to refusing five names.

## The alternatives this change eliminates

1. **Restore `run#doesNotCloseOnAMergeTheBaseCannotTake`.** Not a repair but a new case for an arm that is gone: since
   #1098 the round takes back the paths it left, so `merge-item` is not handed a tree carrying them and the refusal the
   case drove no longer occurs (#1124 deleted the case, its record and its two mutations together, and says so at
   `tools/loop/tests/loop-mutations.sh:1505`). Writing a case for a state the tree can no longer reach would be a case
   that proves its own fixture.
2. **Add the names to `tools/case-harnesses.json`.** The registry is the set of names the harnesses *emit*; a row that
   declares a name no suite prints is the hiding place the checker exists to refuse, and the item puts the registry out
   of scope besides.
3. **Write the `budget` verb and its case** (repairing line 4 by making its citation true). That is a capability —
   the protocol core answering the between-items decision as one object — with a Java verb, its caller in
   `tools/loop/state.sh`, its case and its mutation; a citation repair that grew a core verb would be a second change
   nobody gated. The gap is named in the run's report as a note so it is filed rather than absorbed.
4. **Delete the two scenarios whose case is gone.** Their requirement text still holds — the run's record still
   carries `mergeRefused`, and the between-items decision is still taken by one object — and removing a requirement is
   behaviour authority no citation repair carries. The scenario keeps its text and states that no case exercises it.

## The guideline section this change owes

`guidelines/BuildTests.md` §6 owns the rule and needs no edit: it already states that a `**Case**:` line names a case
one declared harness runs, and that a case no scenario names is a count. The five lines are the violation, not the rule.
