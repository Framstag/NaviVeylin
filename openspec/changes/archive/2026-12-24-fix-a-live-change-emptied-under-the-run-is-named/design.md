# Design — a live change that lost its files is named by the pre-screen arm

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`tools/loop/prescreen-arm.sh:25` (`pre_screen`) streams `tools/loop/prescreen.sh`, which reads the tracker's
queue; neither walks the configured change family, so a live change directory holding its `.openspec.yaml`
and no other file passes the pre-screen unremarked. The run then starts an item and can exit 0, reporting
nothing about the change whose artifacts are gone (issue #1530).

## The single fix

- `pre_screen` (`tools/loop/prescreen-arm.sh`) walks `$(loop_change_family)` under `$LOOP_ROOT` before
  calling `prescreen.sh`: every live directory (any directory under the family other than `archive`) that
  carries `.openspec.yaml` and no other file (`find … -type f ! -name '.openspec.yaml' -print -quit`) emits
  `change-empty=<family>/<name>` to standard error and leaves the arm returning `LOOP_REFUSE` (5), so the
  entry's `pre_screen_verdict` records the exit status and starts no item.
- `tools/loop/events.tsv` declares the `change-empty` event kind the arm emits through `loop_emit`.
- `tools/loop/layout.tsv` raises `prescreen-arm.sh`'s bound by the lines this fix adds, and the two case files'
  bounds for the new case, each with the reason.
- `tools/loop/tests/loop-mutations.sh` adds record `1530.1`, which flips the emptiness test to `false`, so
  the named case must go red.
- `guidelines/Backlog.recipes.md` section 7d states the rule.

## Blast radius and rollback

The detector runs before every pre-screen pass, including the item boundary, and reads only directories
under the configured change family. A tree whose live changes all carry another file is unchanged. The
mutation record `1530.1` restores the emptiness test in one line; reverting the commit restores the base.

Alternatives eliminated by the evidence: putting the detector in `tools/check-openspec-hygiene.sh` is
eliminated because the pre-screen reads that check only through `LOOP_ARTIFACT_CHECK` and only for the
duplicate-issue text (`tools/loop/prescreen.sh:457-460`), so its exit status reaches no run; putting it in
`tools/loop/prescreen.sh` is eliminated because that file stands at its layout bound and the arm is where
the pre-screen's exit status is returned; refusing only the tier-B named change is eliminated because the
emptied set is project-wide, so an unrelated item would still run to completion over it.

## Open decisions

none
