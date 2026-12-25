# Tasks — fix-a-routed-section-past-the-bound-is-split

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh` on the repository plus the change's own probe
(`tools/loop/loop.conf`'s `LOOP_GATE_SUITES` maps `*.md`, `AGENTS.md` and `openspec/**` to those checks). The
item claims no new requirement, so `skip_specs: true` and no delta is written.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with the four cases — `routed-read#bound` (no section of
      `guidelines/DesignCrossVariant.md` above 12 000 bytes), `routed-read#route` (every `AGENTS.md` row that
      routes §8a names §8c and states its cost in the row's `kB` form), `routed-read#numbers` (every citation
      resolves; the counter-case), `routed-read#verbatim` (§8c carries the fault-isolation block verbatim from
      the base commit). Run it on the base commit's content. Verify: `tests=4 failures=3` —
      `§8a is 12305 bytes, above the 12000-byte bound`; `2 row(s) route §8a without naming §8c`; `§8c does not
      carry the base commit's lines 151-212 verbatim` — and `#numbers` green as the counter-case
      (`evidence/red-on-head.xml`, `evidence/red-on-head.log`, base `0d3fbdf`).
      *(spec: all four scenarios of *The routing cost is measured*)*
- [x] 1.2 Record the condition the item claims beside it: the `routed-section-size` condition on §8a is
      `measurement=12305, verdict=violation` under fingerprint `2eb4d10b…`, and the section table in
      `design.md`'s *The ruler* names the split point. Verify: the offender's byte count is the one the red case
      prints, and the ruler is the one `./tools/check-doc-routes.sh --sizes` prints for every section.
      *(spec: A section carrying more than one question is split)*

## 2. Split the section

- [x] 2.1 `guidelines/DesignCrossVariant.md`: move base lines 151–212 (the fault-isolation rules) verbatim into
      a new `## 8c. The fault isolation of host-mutating work` placed after §8b; §8a keeps its heading and its
      remaining 6 815 bytes, and §8's index and the document header name §8c. Verify: `--sizes` reports
      `§8a 6815`, `§8b 3038`, `§8c 5540`, and `routed-read#bound` passes.
      *(spec: A section carrying more than one question is split)*
- [x] 2.2 Re-point the `AGENTS.md` rows (and the `guidelines/Design.md` §8 pointer) that routed §8a at §8c,
      stating the measured per-section cost (`§8a 6.8 kB, §8b 3.0 kB, §8c 5.5 kB`, bytes/1000 one decimal).
      Verify: `routed-read#route` passes, the row's figures equal §8a/§8b/§8c, and `bash
      tools/check-doc-routes.sh` exits 0 (`all 367 section references resolve`).
      *(spec: The route names the sub-section; A split section keeps its number and its citations)*
- [x] 2.3 Correct `tools/doc-routes.json`: the five rules the split moved (fault handler, screen-stack
      bookkeeping, `carScreenScope`, bounded host traffic, rejected trip update) are re-pointed from `§8a` to
      `§8c`, and §8c is added to the two routes that name the document's sub-sections. Verify: `bash
      tools/check-rule-routes.sh` reports no rule newly reached by no glob, and the file parses (`jq -e`).
      *(spec: A route resolves to a section that exists)*

## 3. The invariant, falsified and restored

- [x] 3.1 Falsify `routed-read#verbatim`: reword one sentence of §8c in place, run the case, restore. Verify:
      the case fails naming the block, then `tests=4 failures=0` again (`evidence/revert-check-verbatim.log`).
      *(spec: The split moves text instead of rewriting it)*
- [x] 3.2 Falsify `routed-read#route`: strip `§8c 5.5 kB` from the car `AGENTS.md` row, run the case, restore.
      Verify: `2 row(s) route §8a without naming §8c`-style failure, then green
      (`evidence/revert-check-route.log`).
      *(spec: The route names the sub-section)*
- [x] 3.3 Falsify `routed-read#bound`: demote §8b and §8c to `###` so §8a carries the whole block again, run
      the case, restore. Verify: `1 section of DesignCrossVariant.md exceed[s] 12000 bytes: §8a=…`, then green;
      the file is restored byte-for-byte (`evidence/revert-check-bound.log`, sha256 unchanged).
      *(spec: A section carrying more than one question is split)*

## 4. Verify and archive

- [x] 4.1 Run the run's gate once (`./tools/loop/gate.sh`), which for these paths runs the structural checks
      and, for `openspec/**`, `bash tools/gen-feature-list.sh --check-classification`. Verify: its summary line
      and the tally under `app/build/test-results/loop-gate/` are copied into `evidence/gate.log` and the item's
      evidence directory (`LOOP-GATE`).
- [x] 4.2 Validate the change: `openspec validate fix-a-routed-section-past-the-bound-is-split --strict`.
      Verify: `is valid` (`evidence/openspec-validate.log`).
- [x] 4.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-a-routed-section-past-the-bound-is-split
      --root .` from the change root. Verify: every `file:line`, `tests=`/`failures=` pair and §N resolves
      (`evidence/evidence-check.log`), then archive the change.
