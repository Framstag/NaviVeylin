# Design — a conflicting request is not counted against the ceiling

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Root cause

`tools/loop/loop.conf:45` defines `LOOP_OPEN_PRS_CMD` as `gh pr list --limit 100 --json number --jq length`, which
counts every open pull request without reading `mergeable`. `loop_open_prs` in `tools/loop/state-queue.sh:45-58` turns
that answer into the single integer `state.sh tick` compares with `LOOP_MAX_IN_FLIGHT`, and `tools/loop/core/Tick.java:189-196`
stops the run when the count reaches the ceiling. A `CONFLICTING` request is counted the same as a mergeable one and
cannot be landed as it stands, so it holds a ceiling slot.

## The single fix

`LOOP_OPEN_PRS_CMD` in `tools/loop/loop.conf:45` reads the `mergeable` field and excludes only the requests the forge
has recorded as conflicting:

```
LOOP_OPEN_PRS_CMD='gh pr list --limit 100 --json number,mergeable --jq [.[]|select(.mergeable!="CONFLICTING")]|length'
```

`CONFLICTING` is excluded; a request the forge has not computed yet (`UNKNOWN`) satisfies `!= "CONFLICTING"` and is
still counted. `loop_open_prs` and `Tick.java` still read one integer, so no portable engine file learns the forge's
vocabulary.

## Blast radius

One profile command and its comment (`tools/loop/loop.conf`), one guideline paragraph
(`guidelines/Backlog.recipes.md` section 7b), one spec requirement in the change delta, one case in
`tools/loop/tests/cases/run-9.sh` and its arm in `tools/loop/tests/loop-case-index.sh`, one mutation record `1494.1` in
`tools/loop/tests/loop-mutations.sh`, and two `layout.tsv` bound rows raised to the files' new sizes (836 and 687). No
compiled file, no state schema and no engine script is edited.

## Rollback

Restore the old `LOOP_OPEN_PRS_CMD='gh pr list --limit 100 --json number --jq length'` line and its comment, and remove
the new case, index arm, mutation record, guideline paragraph and spec requirement. `state-queue.sh`, `Tick.java` and
the state record are untouched, so the rollback is confined to the profile and documentation.

## Alternatives eliminated

- **Filtering inside `state-queue.sh` or `Tick.java`.** Eliminated because the engine is portable and must not name
  the forge's vocabulary; the profile already owns `LOOP_OPEN_PRS_CMD`, and the sibling boundary pass proves the
  forge-specific command belongs in configuration.
- **Treating `UNKNOWN` as a conflict too.** Eliminated by the issue's requirement and the red case's second half: a
  field the forge has not computed yet is not a conflict, and excluding it would let a run overshoot the ceiling while
  GitHub is still reading the branch.
