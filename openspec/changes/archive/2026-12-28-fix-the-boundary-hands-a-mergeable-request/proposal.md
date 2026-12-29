# Proposal — the boundary hands a mergeable request, not only a clean one

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Observed ✗.** `land_clean_requests` (`tools/loop/close-arm.sh:344`) re-reads the owner's open requests at the item
boundary and hands each request it keeps to `land_clean_request` (`tools/loop/close-arm.sh:318`), but its jq filter
keeps only `select(.mergeStateStatus == "CLEAN")` (`tools/loop/close-arm.sh:374`). A request the forge has not judged
yet reads `mergeStateStatus` `UNKNOWN` (and `mergeable` `UNKNOWN`), so it is never handed to the close arm's own
landing and never reaches `forge_merge_ready` (`tools/loop/close-arm.sh:101`, issue #1419) — the arm that waits that
reading out under `LOOP_PR_MERGE_WAIT_SECONDS=900` (`tools/loop/loop.conf`).

**Root cause, one sentence.** The boundary's landing pass selects a request on the forge's
`mergeStateStatus == "CLEAN"` alone, so a request whose `mergeable` reading the forge has not computed yet is dropped
before the arm's mergeability wait can read it again.

**The red test, on HEAD (`740b33df5daba402d44e4b189b267380427fd78e`).** `leftovers#aCleanRequestIsLanded` in
`tools/loop/tests/cases/land.sh` feeds the pass one request the forge calls `CLEAN`, one held by a check (`BLOCKED`),
one behind the base (`BEHIND`), one another author opened, one already merged, one the forge has not judged yet
(`UNKNOWN`/`UNKNOWN`) and one it calls `CONFLICTING` (`DIRTY`/`CONFLICTING`). It fails on the base:

```
FAIL leftovers#aCleanRequestIsLanded
and every owner request the forge does not call conflicting is handed too: the held check, the branch behind the base and the request the forge has not judged yet: expected '4', got '1'
loop-selftest: 1 of 1 cases failed
```

(`evidence/red-on-base.log`, `evidence/red-on-base.xml`, 2026-12-28T11:52:18Z; tests=1 failures=1.)

**Owning requirement.** `agent-issue-loop` — the new requirement "The boundary hands a mergeable standing request to the
landing" (`specs/agent-issue-loop/spec.md` in this change), whose scenarios are the case above.

**Owning guideline section.** `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" — this change
states the boundary's landing predicate there, beside the rebase pass's own paragraph.

## Surface

surface: 1 case extended, 1 fixture extended, 1 mutation added — tools/look.sh 'mergeStateStatus|land_clean_requests' → LOOK: 16 matches in 6 files; tools/look.sh 'aCleanRequestIsLanded' → LOOK: 19 matches in 15 files
- `tools/look.sh 'mergeStateStatus|land_clean_requests'` — `LOOK: 16 matches in 6 files`: the predicate site and its
  helpers, rewritten in `tools/loop/close-arm.sh`; the fixture and assertions in `tools/loop/tests/cases/land.sh`.
- `tools/look.sh 'aCleanRequestIsLanded'` — `LOOK: 19 matches in 15 files`: the case, its declaration row and its
  mutation set: 1 case extended and 1 mutation `1491.1` added.

## What changes

1. **`tools/loop/close-arm.sh`** — the landing filter reads the forge's `mergeable` field and hands every owner
   request the forge does not call `CONFLICTING`: `select((.mergeable // "UNKNOWN") != "CONFLICTING")`; the `--json`
   field list gains `mergeable` and drops the now-unused `mergeStateStatus`.
2. **`tools/loop/tests/cases/land.sh`** — `leftovers#aCleanRequestIsLanded` gains the `UNKNOWN` request its guard names
   and the assertion that the pass hands it, plus a `CONFLICTING` request the pass leaves to the rebase pass.
3. **`tools/loop/tests/loop-mutations.sh`** — mutation `1491.1` restores the CLEAN-only filter.
4. **`guidelines/Backlog.recipes.md` section 7d** — states the landing predicate beside the rebase pass's paragraph.
5. **`tools/loop/layout.tsv`** — raises the two engine bounds the diff grows, with their reason.
