# Design — the window, and the set it is the size of

## Root cause

One mechanism: the row's window was sized by a set the row is a subset of. `issues_set_window all` counts the tracker
(`tools/issues/lib.sh:387`, the count `#1093` introduced), and `sensors_issues_of_row` spends that count on a read it
scopes by the row's label (`tools/sensors/lib.sh:480`) — so the count answers a question the read never asks. The
fixed 400 the item first observed is already gone (`#1091`); what remains is the scope of the number the read is
given, and it is the wrong set in both directions:

- **too large** — 775 items on 2026-11-29 for a row that owns a handful, `comments` included, twenty times per
  scheduled run: the read grows with the tracker's history rather than with the check.
- **wrong when it refuses** — a read that comes back as full as its window is refused with the counted set named, and
  that name is the tracker's (775), not the row's (say 9), so the refusal points at a set the row never asked for.

## The single fix

The count takes the label, and the window and the read are the same set:

- `issues_set_count [open|all] [label]` (`tools/issues/lib.sh:317`) scopes its one GraphQL query with
  `labels: [$label]` when a label is given. `totalCount` under a label is the row's own set — one request, no paging,
  the same mechanism `#805` established for the decision queue.
- `issues_set_window [open|all] [label]` (`tools/issues/lib.sh:385`) passes it through, unchanged otherwise.
- `sensors_issues_of_row` (`tools/sensors/lib.sh:474`) asks for `issues_set_window all "$label"` and passes the same
  label to `gh issue list` (`tools/sensors/lib.sh:480`), so a window of N is a window over the N items the read can
  return. `issues_set_covered "$((window - 1))" "$window" …` (`tools/sensors/lib.sh:481`) is unchanged: a read as full
  as its window is still refused, now naming the row's counted set.

Both callers of the one-argument form — `issues_issue_list` (`tools/issues/lib.sh:361`) and `issues_issue_list_whole`
(`tools/issues/lib.sh:373`) — keep the tracker's count, because their read is the tracker's. The optional argument adds
no second code path to the branch they take: the label form declares `$label` in the query and passes it, the other
declares neither, which is why the two queries are written out rather than assembled from a fragment.

## Why not the alternatives

- **Read the tracker once per run and hand every row its slice.** One read instead of twenty, and it would be cheaper
  still — but the engine decides one row at a time (`run.sh` runs a row's command, compares its measurement, and
  writes from that row's set alone), and a shared read would put the fan-out in the caller that today has no state
  spanning rows. That is a redesign of the engine's shape, not this defect's fix; the item's own scope is the row read.
- **Keep the tracker count and pass `--limit` a smaller number.** A constant again, and one that would refuse a row
  that has more items than the constant — the defect `#1091` removed, in the other direction.
- **Drop `issues_set_covered` because the set is now small.** The refusal is what makes a window a claim instead of a
  guess: a label set that grows between the count and the read is exactly the case it exists for, and the stub's
  `GH_STUB_COUNT_LAG` proves it fires.
- **Filter in jq only (no label on the read).** The label is the selection, and a `gh` that ignored `--label` would
  hand a row a full window of the tracker's newest items; the jq filter would then leave the row an empty set and the
  refusal would state a count the read never covered. Both halves follow the label on purpose.

## Blast radius

- `tools/issues/lib.sh` — one optional argument on two helpers (`issues_set_count`, `issues_set_window`); the two
  existing callers are unchanged call sites.
- `tools/sensors/lib.sh` — one function, `sensors_issues_of_row`; two callers (`tools/sensors/run.sh:826`,
  `tools/sensors/report.sh:43`). One tracker round trip per row read, as before — the count is still one request.
- `guidelines/BacklogTooling.md` §9 — the rule restated for the set the row actually reads.
- `tools/sensors/tests/sensor-cases.sh` — one case plus its two dispatch entries; `tools/sensors/tests/sensor-mutations.sh`
  — mutation `8.39`.

Nothing else: no compiled file, no rename, no `tools/tooling.json` exception, no gate waiver.

## Rollback

Revert the four files; the row's window widens to the tracker again and the case's refusal assertion reads 401 where it
now reads 1. Nothing is migrated, nothing is written outside the change's own `evidence/`.

## What this change does not do

- The two callers still capture the function's output and do not propagate its exit status (`run.sh:826`,
  `report.sh:43`): a refusal inside the read is printed and the row continues with an empty set. That is the callers'
  family of defect, recorded in `#1091`'s report as a `NOTE:`, and it is not repaired here.
- `tools/issues/list.sh`, `duplicates.sh`, `check-metadata.sh --live` and `resolve-stale.sh` keep counting the tracker,
  because their read is the tracker's (`#1095`, `#1096`). Only a read whose selection is a label counts a label.
