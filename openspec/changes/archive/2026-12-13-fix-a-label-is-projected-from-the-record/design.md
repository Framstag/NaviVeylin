# Design — a label is a projection of the record

LOOP-ROUTE: guidelines/Backlog.md §5

## Root cause

`tools/loop/state.sh` writes the run's record and `tools/loop/labels.sh` writes the tracker's labels, and
neither reads the other. `labels.sh` has no state reader at all (`tools/loop/labels.sh:44-49` loads the
profile and nothing else), and `state.sh`'s dispatch (`tools/loop/state.sh:1698-1726`) carries no verb that
reads a label. The label is therefore the only state a later reader has, and a disagreement between the two
writes is a fact nothing in the engine can observe.

## The single fix

One projection function, one reconciliation verb, and the record written first.

1. **The record carries the projection.** `state.sh projection <issue> --in-flight yes|no --awaiting
   none|decision|device` writes `.projection["<issue>"] = {inFlight, awaiting, at}`. It is a map keyed by
   issue, not a list, so a second write for the same item replaces the first and the record cannot hold two
   contradictory claims about one item.

2. **The labels are derived from it.** `labels.sh reconcile [--issue N] [--record FILE]
   [--withdraw-in-flight]` reads the record, computes the label set the record implies, reads the item's
   labels through `loop_issue_json` (`tools/loop/lib.sh:1186`) and writes only the difference, through
   `update.sh` — the same write path every transition uses, so the reserved-label refusal and the closed
   vocabulary apply to reconciliation exactly as they apply to a person.

3. **The record leads.** Each transition writes `.projection` before it writes the label, so the crash
   window leaves a record that names a state the tracker does not show — a disagreement reconciliation
   repairs — instead of a label claiming work the record never knew about.

4. **Run start withdraws the previous run's in-flight claims.** `run.sh` calls the verb with
   `--withdraw-in-flight` and `--record` naming the run `state.sh init` just archived
   (`tools/loop/state.sh:224`): the archived record names the items whose labels may be stale, the new run
   has adopted none of them, and the label that claims a step is withdrawn. An `awaiting` claim is kept —
   the question is still owed and nobody has answered it — and is reconciled positively.

## What reconciliation may touch

The managed set is exactly the labels this engine writes as state: the in-progress label, the decision
label, the device label and the hold status, each read from the profile's `roles` section
(`tools/loop/lib.sh:1250`). Every other label on the item — a priority, an area, a class, the
authorisation, the shaping label — is outside the set and is never added or removed by reconciliation,
whichever way the record reads. That is what keeps `labels#neverWritesReservedLabel` true: reconciliation
cannot construct the authorisation label because it only ever removes a label it computed as expected.

## Blast radius

- `tools/loop/state.sh` — one verb, one dispatch arm, one usage line.
- `tools/loop/labels.sh` — the `reconcile` verb and the projection write ahead of the label write.
- `tools/loop/run.sh` — one call at start, non-fatal.
- `tools/loop/tests/cases/labels.sh`, `tools/loop/tests/loop-case-index.sh`, `tools/loop/layout.tsv` — the
  three cases, their arms, and the bounds the new lines move.
- `guidelines/Backlog.md §5` — the rule, in the section that owns who may write what.

## Rollback

The change adds one verb and one call site; reverting it restores today's behaviour exactly, since nothing
that exists today reads `.projection`. A record written by this change is read by the new verb only, so an
older engine meeting a newer record ignores the field.

## Alternatives the evidence eliminated

- **Make the label the record and drop the run state.** Eliminated: the record carries the step, the spend,
  the bounds, the resume patch and the stop — none of which a label can hold, and `state.sh` is the only
  writer of the report (`tools/loop/state.sh:1536`).
- **Reconcile only at run start.** Eliminated: the crash window is per transition, not per run, and the
  transition is where the two writes are adjacent enough to disagree.
- **Reconcile only on transition, by writing the label twice.** Eliminated: a double write repairs a lost
  write and nothing else — it cannot withdraw a label a person added, and it has no record to compare
  against, which is the whole of the defect.
