# A label is a projection of the record, reconciled at start and at every transition

## Why

The loop writes an item's state twice, into two places with no ordering between them and no reader that
compares them:

- the run's record, `tools/loop/state.sh` — `.current`, `.live[]`, `.items[]`, written through
  `patch_state` (`tools/loop/state.sh:199`);
- the tracker's labels, `tools/loop/labels.sh` — the verdict → label matrix at
  `tools/loop/labels.sh:96`, written through `update.sh` at `tools/loop/labels.sh:207`.

Nothing reads one against the other. `labels.sh` never reads the record (it sources `lib.sh` and resolves
the profile, `tools/loop/labels.sh:44-49`), and no verb in `state.sh` reads a label: the dispatch at
`tools/loop/state.sh:1698` carries no such arm, and `tools/look.sh 'reconcil' --path tools/loop` answers
no file — there is no reconciliation anywhere in the engine.

The consequences are the ones a second writer always has. A crash between the two writes leaves the
tracker claiming a step the record does not carry, and no later run repairs it, because the label is read
as the state rather than as a projection of it. A person who removes a label is indistinguishable from an
item that never carried one, so a rerun cannot tell "the owner withdrew this" from "the write was lost".

- **Root cause**: the loop has two state writers and no reader that treats one as the projection of the
  other, so a disagreement between the record and the labels is never detected, never repaired, and the
  label is read as authority.
- **Red test**: `labels#reconcileWithdrawsAStaleInFlightLabel` — a record naming no in-flight item and a
  tracker carrying `agent/in-progress` on it. On the base commit `labels.sh` has no reconciliation at all,
  so the case fails at its first assertion: `labels.sh reconcile` answers "unknown verdict".
- **Owning requirement**: `agent-issue-loop`, "A label is a projection of the record, reconciled at start
  and at every transition" (added by this change).
- **Owning guideline section**: `guidelines/Backlog.md §5` "Who may write what".

## What Changes

- `state.sh` gains `projection <issue> --in-flight yes|no --awaiting none|decision|device`: the record
  entry the labels are derived from, written before the label write.
- `labels.sh` gains a `reconcile` verb and writes the record entry for every transition before it writes
  the label, so the record leads and the label follows.
- `run.sh` reconciles at start from the run it replaced: every in-flight claim of the previous record is
  withdrawn, because the new run has not adopted the item and the work is not on its branch.
- Four state labels keep their meanings; reconciliation adds nothing to the vocabulary and removes nothing
  from it — it only repairs a disagreement between what the record says and what the tracker shows.
