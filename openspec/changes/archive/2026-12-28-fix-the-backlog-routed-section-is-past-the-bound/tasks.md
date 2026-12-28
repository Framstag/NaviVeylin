# Tasks — fix-the-backlog-routed-section-is-past-the-bound

The change touches no compiled file, so no Gradle task exists here: the structural checks that stand in are
`bash tools/check-doc-routes.sh` on the repository plus the change's own probe
(`tools/loop/loop.conf`'s `LOOP_GATE_SUITES` maps `*.md`, `AGENTS.md` and `openspec/**` to those checks). The
item claims no new requirement, so `skip_specs: true` and no delta is written.

## 1. Red case

- [x] 1.1 Write `evidence/red-probe.sh` with the four cases — `routed-read#bound` (no section of
      `guidelines/Backlog.md` above 12 000 bytes), `routed-read#route` (every `AGENTS.md` row that
      routes §5 names §5a, §5b, §5c and §5d and states each cost in the row's `kB` form), `routed-read#numbers`
      (every citation resolves; the counter-case), `routed-read#verbatim` (§5a–§5d carry their base blocks
      verbatim from the base commit). Run it on the base commit's content. Verify: `tests=4 failures=3` —
      `§5 is 22599 bytes, above the 12000-byte bound`; `row(s) routing §5 miss sub-section(s): §5a §5b §5c §5d`;
      `§5a–§5d do not carry their base blocks verbatim` — and `#numbers` green as the counter-case
      (`evidence/red-on-head.xml`, `evidence/red-on-head.log`, base `08a2611`).
      *(spec: all four scenarios of *The routing cost is measured*)*
- [x] 1.2 Record the condition the item claims beside it: the `routed-section-size` condition on §5 is
      `measurement=22599, verdict=violation` under fingerprint `c303f87b…`, and the section table in
      `design.md`'s *The ruler* names the split point. Verify: the offender's byte count is the one the red case
      prints, and the ruler is the one `./tools/check-doc-routes.sh --sizes` prints for every section.
      *(spec: A section carrying more than one question is split)*

## 2. Split the section

- [x] 2.1 `guidelines/Backlog.md`: move base lines 230–306, 307–332, 334–380 and 382–407 verbatim into
      `## 5a. The decision queue's rules`, `## 5b. The questions a block and a skip ask`,
      `## 5c. The queue's reader and the answer's shape` and `## 5d. The shaping inbox`, and add the index
      sentence under §5's heading. Verify: `./tools/check-doc-routes.sh --sizes` prints `§5 3656`,
      `§5a 8425`, `§5b 2881`, `§5c 5371`, `§5d 2645`, and `routed-read#bound` passes.
      *(spec: A section carrying more than one question is split)*
- [x] 2.2 Re-point the `AGENTS.md` row that routed §5 at §5a–§5d, stating the measured per-section cost
      (`§5a 8.4 kB, §5b 2.9 kB, §5c 5.4 kB, §5d 2.6 kB`, bytes/1000 one decimal). Verify: `routed-read#route`
      passes, the row's figures equal §5a–§5d, and `bash tools/check-doc-routes.sh` exits 0 (`all 370 section
      references resolve`; `evidence/check-doc-routes.log`).
      *(spec: The route names the sub-section; A split section keeps its number and its citations)*
- [x] 2.3 Correct `tools/doc-routes.json`: the eleven rules the split moved are re-pointed from `§5` at the
      sub-section that carries each (the decision queue's rules and the tools routes' retirement and continue
      rules at §5a; the block, stale-skip, falsification and queue-coverage rules at §5b), and §5a–§5d are added
      to the `guidelines/Backlog.*` route's sections. Verify: `bash tools/check-rule-routes.sh` exits 0 and all
      699 named rules are reached (`evidence/check-rule-routes.log`).
      *(spec: A route resolves to a section that exists)*

## 3. The invariant, falsified and restored

- [x] 3.1 Falsify `routed-read#verbatim`: reword one sentence of §5a in place, run the case, restore. Verify:
      the case fails naming the block, then `tests=4 failures=0` again (`evidence/revert-check-verbatim.log`,
      `evidence/revert-check-green.log`).
      *(spec: The split moves text instead of rewriting it)*
- [x] 3.2 Falsify `routed-read#route`: strip `§5d 2.6 kB` from the Backlog `AGENTS.md` row, run the case,
      restore. Verify: `row(s) routing §5 miss sub-section(s): §5d; 3 of 4 costs are stated`, then green
      (`evidence/revert-check-route.log`).
      *(spec: The route names the sub-section)*
- [x] 3.3 Falsify `routed-read#bound`: demote §5a–§5d to `###` so §5 carries the whole block again, run the
      case, restore. Verify: `FAIL routed-read#bound — §5 is 22982 bytes, above the 12000-byte bound`, then
      green; the file is restored byte-for-byte (`evidence/revert-check-bound.log`, sha256 unchanged).
      *(spec: A section carrying more than one question is split)*

## 4. Evidence and archive

- [x] 4.1 Validate the change: `openspec validate fix-the-backlog-routed-section-is-past-the-bound --strict`.
      Verify: `is valid` (`evidence/openspec-validate.log`).
- [x] 4.2 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-the-backlog-routed-section-is-past-the-bound
      --root .` from the change root. Verify: every `file:line`, `tests=`/`failures=` pair and §N resolves
      (`evidence/evidence-check.log`), then archive the change.
- [x] 4.3 Copy the logs and XMLs this change cites into `evidence/` and into the item's evidence directory.
