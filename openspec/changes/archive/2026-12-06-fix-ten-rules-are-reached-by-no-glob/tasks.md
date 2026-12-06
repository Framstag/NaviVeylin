# Tasks — ten rules a guideline states are reached by no glob

- LOOP-ROUTE: guidelines/BacklogTooling.md §9

## 1. The measurement, before anything is planned

- [x] 1.1 Run `./tools/loop/measure.sh` from the change root; quote its `LOOP-MEASURE-*` lines rather than
      re-deriving them.
- [x] 1.2 Verify: the block names this delta's two paths, the three checks it owes (`tools/check-rule-routes.sh`,
      `tools/tests/check-rule-routes-selftest.sh`, `tools/mutate.sh --mutations
      tools/tests/check-rule-routes-mutations.json --list`) and the declared suite count `cases=630`.

## 2. The defect, red on the base map

- [x] 2.1 `bash tools/check-rule-routes.sh` on the map as it stands: exit 1, `10 rule(s) are reached by no glob`,
      `0 glob(s) match no tracked path`, with the ten named — the one invariant of the three that is broken.
- [x] 2.2 Keep that output as `evidence/red-on-head.log`.
- [x] 2.3 Verify: the log's last line carries `10 rule(s) are reached by no glob`, and no line of it names a glob.

## 3. The case, red first

- [x] 3.1 `routes#everyRuleOfThisTreesMapReachesEveryRuleItsGuidelinesState` in
      `tools/tests/check-rule-routes-selftest.sh`: `expect … 0 "named rule(s) are reached" … bash "$check" --root
      "$root"` — the check's passing path (`tools/check-rule-routes.sh:275-276`), over this tree's own map and
      corpus, because a fixture writes its map and its corpus together and so cannot hold the drift.
- [x] 3.2 Verify red before the map is repaired: `FAIL routes#everyRuleOfThisTreesMapReachesEveryRuleItsGuidelinesState
      … expected exit 0 containing 'named rule(s) are reached', got exit 1`, with the ten rules printed —
      `evidence/red-on-head.log`.

## 4. The map

- [x] 4.1 Add the ten entries to `tools/doc-routes.json`, each to the `rules[]` of the route whose glob already
      carries its document, in the map's own form `"<Doc>.md §<N> \"<name>.\""`: `BacklogTooling.md §9` ×2,
      `BuildGate.md §2c` ×2, `BuildNative.md §10k` ×1, and to the `guidelines/UI*.md` route `UICar.md §3`,
      `UICar.md §3c`, `UI.md §8d`, `UIPhone.md` section 20, `UIPhoneMap.md` section 7.
- [x] 4.2 Verify: `bash tools/check-rule-routes.sh` exits 0 and prints `all 670 named rule(s) are reached`
      (`evidence/check-rule-routes.log`); `jq -e '.routes | length' tools/doc-routes.json` still reads 40, so no glob
      was added, widened or moved, and `git diff` touches no guideline document.
- [x] 4.3 Verify the case alone is green: `bash tools/tests/check-rule-routes-selftest.sh --case
      routes#everyRuleOfThisTreesMapReachesEveryRuleItsGuidelinesState` — `PASS`, `evidence/green-case.log`.
- [x] 4.4 Verify the suite is green, all 14 cases: `evidence/selftest.log`.

## 5. The falsification the case owes

- [x] 5.1 Sixth record `every-stated-rule-is-in-the-map` in `tools/tests/check-rule-routes-mutations.json`: one rule's
      name in the map reworded, so the guideline states a rule no glob reaches. This case reads this tree's own data,
      so the map's data — not a code mutation — is what falsifies it.
- [x] 5.2 Verify: `bash tools/mutate.sh --mutations tools/tests/check-rule-routes-mutations.json --only
      every-stated-rule-is-in-the-map` — `RED(exit 1)  1 occurrence(s) replaced in tools/doc-routes.json` then
      `GREEN(exit 0)  restored, and the case passes again` (`evidence/mutation-every-stated-rule.log`), and `--list`
      parses all seven records (`evidence/mutations-list.log`).

## 6. The change's own evidence, then the gate

- [x] 6.1 `specs/documentation-ownership/spec.md`: the requirement *The review's reading set is derived from the
      change's paths* carried whole — every scenario its spec still has — with *This tree's own map reaches every rule
      its guidelines state* added, and `LOOP-ROUTE` in all three artifacts.
- [x] 6.2 Confirm `tools/feature-list/specs.json` already names this capability's requirements, so this delta owes no
      new row: it modifies an id the spec carries and introduces none.
- [x] 6.3 Copy the logs this change cites into `evidence/`, run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-ten-rules-are-reached-by-no-glob --root .` and fix what
      it reports (`evidence/evidence-check.log`).
- [x] 6.4 Archive with the delta it merges: `openspec archive --yes`.
- [x] 6.5 Run the gate once, from the change root: `./tools/loop/gate.sh`, and quote its own `LOOP-GATE:` line.
