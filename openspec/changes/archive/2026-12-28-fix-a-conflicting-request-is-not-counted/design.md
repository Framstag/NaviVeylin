# Design — a conflicting request is not counted against the in-flight ceiling

## Root cause

`LOOP_OPEN_PRS_CMD` in `tools/loop/loop.conf:49` counts all open pull requests with `--json number --jq length`
and never reads the forge's `mergeable` field. `loop_open_prs` (`tools/loop/state-queue.sh:45`) passes that
integer unchanged to `Tick` (`tools/loop/core/Tick.java:189`), which stops the run at `LOOP_MAX_IN_FLIGHT`.
Because a request recorded as `CONFLICTING` is included, it holds a slot that no route this run has can free.

## The single fix

Change the project's own count command to ask the forge for `number,mergeable` and count every open request whose
`mergeable` is not `CONFLICTING`:

```
LOOP_OPEN_PRS_CMD='gh pr list --limit 100 --json number,mergeable --jq [.[]|select(.mergeable!="CONFLICTING")]|length'
```

The jq expression carries no spaces because `loop_open_prs` expands the profile value unquoted, word-split, so only a
single token reaches `--jq`.

`UNKNOWN` is deliberately not excluded: GitHub computes `mergeable` lazily, and a field the forge has not computed
yet is not a conflict. The engine (`state-queue.sh`, `Tick.java`) keeps reading one integer, so no portable engine
file learns the forge's vocabulary.

## Blast radius

- `tools/loop/loop.conf` — the count command and the comment above `LOOP_MAX_IN_FLIGHT`.
- `tools/loop/tests/cases/run-10.sh` and `tools/loop/tests/loop-case-index.sh` — the guard case and its
  declaration/dispatch row.
- `tools/loop/layout.tsv` — the `tests/loop-case-index.sh` bound raised from 900 to 901 for the one added arm.
- `tools/loop/tests/loop-mutations.sh` — none: record `1494.1` already stands in the tree (restored with #1453),
  and this change supplies the case it names.
- `guidelines/Backlog.recipes.md` section 7b — the rule stated beside the loop's bounds.
- this change directory and the `agent-issue-loop` requirement it merges on archive.

No other reader of `LOOP_OPEN_PRS_CMD` exists: `tools/sensors/conditions/pr-conflicts.sh` reads `gh pr list`
directly and already excludes only `CONFLICTING` (`tools/sensors/conditions/pr-conflicts.sh:35`).

## Alternatives eliminated

- **Changing `Tick.java` or `state-queue.sh` to parse forge states** — the engine is portable and must not name
  the forge's vocabulary; the profile already owns the count command and the sensor already shows the field.
- **Excluding every non-`MERGEABLE` state** — would treat `UNKNOWN`, a lazily computed field, as a conflict and
  drop requests the forge has not yet evaluated, which the item explicitly forbids.
- **Re-reading the list twice like `pr-conflicts.sh`** — that sensor exists to *record* a conflict and needs the
  second read to avoid a false report; the ceiling only needs to count a request as conflicting when the forge
  already says `CONFLICTING`, and an `UNKNOWN` request stays counted until the next tick reads the computed state.

## Rollback

Restore the previous `LOOP_OPEN_PRS_CMD` line and the comment above `LOOP_MAX_IN_FLIGHT`, and remove the case,
its declaration and dispatch rows, the section 7b paragraph, and the raised `layout.tsv` bound. No persisted
state changes shape.
