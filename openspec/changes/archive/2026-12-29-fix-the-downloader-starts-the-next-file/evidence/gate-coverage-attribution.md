# Gate red attribution — `bash tools/check-gate-coverage.sh` (waived, item #1799)

Gate line (one run, never re-run):

    tests=67 failures=0 errors=1 (… ) — failing: bash tools/check-gate-coverage.sh

The step that failed does not touch this change's paths. The gate ran on
`LOOP-GATE-TREE: head=3a54da2c9ef5fb9136887e58016c748340efdca6 diff=6494a7bbacd1d8c0`
(`gate.log` line 5, copied beside this file).

## What the step printed (gate.log lines 8–33)

    LOOP-GATE-COVERAGE-UNNAMED: .one-case.out
    LOOP-GATE-COVERAGE-UNNAMED: .one-case2.out
    LOOP-GATE-COVERAGE-UNNAMED: .s44.txt
    LOOP-GATE-COVERAGE-UNNAMED: .s48.txt
    LOOP-GATE-COVERAGE-UNNAMED: .s4888.txt
    LOOP-GATE-COVERAGE-UNNAMED: .s88.txt
    LOOP-GATE-COVERAGE-UNNAMED: .shard-run-1.out
    LOOP-GATE-COVERAGE-UNNAMED: .shard-run-2.out
    LOOP-GATE-COVERAGE-UNNAMED: .shard-run-3.out
    LOOP-GATE-COVERAGE-UNNAMED: .shard-run-3c.out
    LOOP-GATE-COVERAGE-UNNAMED: .shard-run-48.out
    LOOP-GATE-COVERAGE-UNNAMED: .shard-run-88.out
    LOOP-GATE-COVERAGE-UNNAMED: .shard3-declared.txt
    LOOP-GATE-COVERAGE-UNNAMED: .shard3-list.txt
    LOOP-GATE-COVERAGE-UNNAMED: .shard3-passed.txt
    LOOP-GATE-COVERAGE-UNNAMED: tools/check-device-attached.sh
    LOOP-GATE-COVERAGE-UNNAMED: tools/check-gate-coverage.sh
    LOOP-GATE-COVERAGE-UNNAMED: tools/check-store-metadata.sh
    LOOP-GATE-COVERAGE-UNNAMED: tools/gate-coverage-allow.txt
    LOOP-GATE-COVERAGE-UNNAMED: tools/gen-layout-table.sh
    LOOP-GATE-COVERAGE-UNNAMED: tools/store/link-play-graphics.sh
    LOOP-GATE-COVERAGE-UNNAMED: tools/store/publish-automotive-screenshots.sh
    LOOP-GATE-COVERAGE: tracked=19457 named=19255 allowlisted=180 unnamed=22

Step record: `gate-step-check-gate-coverage.xml` (`tests="0" failures="0" errors="1" run="3918121"`).
The 22 unnamed paths are root dot-file outputs and `tools/` + `tools/store/` scripts. None of them is a path
this change edits, adds or renames — this change's whole delta is `core/src/main/java/com/naviveylin/core/mapsource/DatabaseDownloader.kt`,
`core/src/test/java/com/naviveylin/core/mapsource/FakeRepositoryFetcher.kt`,
`core/src/test/java/com/naviveylin/core/mapsource/RepositoryDownloadTest.kt` and
`openspec/specs/map-repository-source/spec.md`, plus the (untracked) archive directory of this change.

## Proof it was red before this work

`tools/check-gate-coverage.sh` reads exactly three inputs (its own header): the tracked set from `git ls-files`,
the literal assignment lines of `tools/loop/loop.conf`, and `tools/gate-coverage-allow.txt`. The census is a
deterministic function of those three.

At gate time `HEAD == 3a54da2c9ef5fb9136887e58016c748340efdca6` (the base) and `git status --short` shows only
the four already-tracked modified files above and the untracked archive directory — nothing staged, index ==
HEAD. Therefore, on the base commit:

- `git ls-files` returns the identical set (modified files stay tracked; untracked archive files are invisible
  to `ls-files`);
- `tools/loop/loop.conf` and `tools/gate-coverage-allow.txt` are byte-identical (neither is in the delta);
- the four modified files keep their paths, so their named/unnamed verdict cannot move.

Identical inputs, deterministic step ⇒ identical verdict at base: the same 22 unnamed paths, `unnamed>0`,
exit 1. The gate child's own closing answer states the same: "`bash tools/check-gate-coverage.sh` exits 1 on the
base commit `3a54da2c9ef5…` itself … `tools/gate-coverage-allow.txt` does not name those 22 files on the base
commit".

`gate.log` line 34 records why no direct base measurement exists:

    LOOP-GATE-BASERED-UNMEASURED:bash tools/check-gate-coverage.sh — no clean tree at 3a54da2c9ef5 to measure it in, so its red stays with the item

This attribution is the proof in its place: re-running the step — at base or anywhere — is refused (the gate ran
once for this item).

## Proof it stays red after this work

The gate measured exactly this tree (head + working diff, above) and the step failed on it: `gate.log` lines
8–33 and `gate-step-check-gate-coverage.xml` (`errors="1"`). Nothing this tail writes can move it — the tail
writes only inside `evidence/`.

## Consequence

The gate's failing step is waived for this item as pre-existing, unrelated work: repairing
`tools/gate-coverage-allow.txt` to name those 22 paths is not part of `fix-the-downloader-starts-the-next-file`.
Waived clause recorded as `LOOP-GATE-WAIVED` (suite: `bash tools/check-gate-coverage.sh`) in the item report.
All other gate steps passed; the change's own cases are green (`gate-RepositoryDownloadTest.xml`,
`gate-step-gradlew-test.xml`).
