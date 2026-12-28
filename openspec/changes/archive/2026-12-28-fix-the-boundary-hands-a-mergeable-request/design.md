# Design — the boundary hands a mergeable request, not only a clean one

## Root cause

`land_clean_requests` (`tools/loop/close-arm.sh:344`) re-reads the owner's open requests at the item boundary and hands
each one it keeps to `land_clean_request` (`tools/loop/close-arm.sh:318`), but the jq filter at
`tools/loop/close-arm.sh:374` keeps only `select(.mergeStateStatus == "CLEAN")`. GitHub computes `mergeable` and
`mergeStateStatus` lazily, so a request opened or pushed to a second ago reads `mergeStateStatus` `UNKNOWN` (and
`mergeable` `UNKNOWN`); the filter drops it and the arm never reaches `forge_merge_ready`
(`tools/loop/close-arm.sh:101`), whose whole purpose (issue #1419) is to wait that reading out under
`LOOP_PR_MERGE_WAIT_SECONDS`.

## The single fix

Read the forge's own `mergeable` field and hand every owner request the forge does not call `CONFLICTING`:

```
    | select((.mergeable // "UNKNOWN") != "CONFLICTING")
```

`mergeable` is the field the boundary can act on: `CONFLICTING` is the rebase pass's class
(`rebase_conflicting_requests`, `tools/loop/leftovers.sh`), and `MERGEABLE` and `UNKNOWN` are both the close arm's —
the arm waits the `UNKNOWN` reading out (`forge_merge_ready`) and leaves a request whose checks are still running to
its own `forge_merge_pending`/`forge_merge_asked`. A missing field is read as `UNKNOWN` and handed, so a forge that
answered without the field is retried rather than dropped.

## Blast radius

- `tools/loop/close-arm.sh` — the predicate at `:374` and the `--json` field list at `:348` (gains `mergeable`, drops
  the now-unused `mergeStateStatus`).
- `tools/loop/tests/cases/land.sh` — `leftovers#aCleanRequestIsLanded` and its fixture.
- `tools/loop/tests/loop-mutations.sh` — mutation `1491.1`.
- `tools/loop/layout.tsv` — the bounds the two grown engine files cross.
- `guidelines/Backlog.recipes.md` section 7d — the rule stated beside the rebase pass's paragraph.
- `openspec/changes/fix-the-boundary-hands-a-mergeable-request/**`.

## Alternatives the evidence eliminated

- **Hand only `mergeStateStatus == "UNKNOWN"` in addition to `CLEAN`.** This reads the state the item names but not the
  field the forge's mergeability wait consumes (`mergeable`); it also leaves a `BLOCKED` request whose required check is
  running outside the arm's own pending-check path.
- **Hand every open owner request.** This would hand a `CONFLICTING` request to the landing as well, undoing
  `rebase_conflicting_requests`'s ownership of that class.
- **Hand nothing and let the ceiling tolerate the count.** The count is issue #1492's; this item owns the predicate, and
  the request stands unlanded whichever count is taken.

## Open decisions

none
