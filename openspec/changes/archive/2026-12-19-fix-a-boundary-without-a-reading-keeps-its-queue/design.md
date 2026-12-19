# Design — a boundary whose reading cannot be taken keeps its queue

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`tools/loop/run.sh:1050` threw away the mid-run pre-screen's exit status with `|| true`. The status `prescreen.sh`
returns for a failed reading (`loop_die`, exit 2) was used only at the run's start by `pre_screen_verdict`
(`tools/loop/prescreen-arm.sh:56-93`), so at the item boundary a reading that could not be taken was recorded nowhere
and read as an empty queue.

## The single fix

`pre_screen_boundary` in `tools/loop/prescreen-arm.sh` calls `pre_screen`, keeps its status, and treats exit 0 and
`LOOP_STOP` (a valid reading with nothing eligible) as taken readings. Any other status calls
`state.sh prescreen-failed <status>`, which writes `.run.prescreen = {failed: true, status: <n>, at: …}` and patches
nothing else, so `.queue` keeps what the run held; the function then records a stop reason naming the pre-screen at the
item boundary and its exit status, and `run.sh` breaks instead of asking the next item. `prescreen.sh` writes `.queue`
only after a complete selection (`tools/loop/prescreen.sh:903`), so the failure path never replaces it.

The shared-name table (`tools/loop/shared.tsv`) declares `pre_screen_boundary` assigned by `prescreen-arm.sh` and read
by `run.sh`, and the `LOOP_STOP` row lists `prescreen-arm.sh` beside the existing readers because the new function reads
`$LOOP_STOP` for the taken-reading answer.

## Blast radius

Four engine scripts (`prescreen-arm.sh`, `run.sh`, `state-run.sh`, and the verb table in `state.sh`), five layout
row updates (`prescreen-arm.sh`, `state.sh`, `state-run.sh`, `tests/cases/run-9.sh`, `tests/loop-case-index.sh`), one
new state verb, one case and its index row, one mutation record `1472.1`, two rows in `tools/loop/shared.tsv`, and
one paragraph in `guidelines/Backlog.recipes.md` section 7d. The start-of-run behaviour is
unchanged: `pre_screen_verdict` still owns exit 2 and exit 3 before any item is picked.

## Rollback

Revert the diff: `run.sh` returns to `bash "$LOOP_DIR/prescreen.sh" >&2 || true`, the new state verb, the
`pre_screen_boundary` helper and its two `shared.tsv` declarations go, and the case returns to its red state. Nothing
persistent is migrated.

## Alternatives the evidence eliminated

- **Treat every nonzero status at the boundary as a failed reading.** `prescreen.sh` exits 3 (`LOOP_STOP`) for a
  taken reading that found nothing eligible; recording that as an outage would turn a legitimate empty queue into a
  failure.
- **Record the failure inside `prescreen.sh`.** The status also has to end the run with a boundary-specific stop
  reason; the run owns stopping, and the start path must keep its own refusal arm.
- **Let the run continue with the queue it holds after a failure.** The issue's shape is to record the failure and
  not read it as an empty queue; continuing would spend the remaining budget on a tracker reading already known to be
  unavailable.

## Open decisions

none
