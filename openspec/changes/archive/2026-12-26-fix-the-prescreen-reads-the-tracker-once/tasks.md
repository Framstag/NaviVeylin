# Tasks — the pre-screen reads the tracker once

## 1. The one read

- [x] 1.1 `tools/loop/lib.sh`: `loop_issues_snapshot` — one `gh issue list` carrying every field `loop_issue_json`
  reads, one file per issue under a private temporary directory; returns non-zero when the read cannot be built.
  **Verify**: `bash -n tools/loop/lib.sh` — passes.
- [x] 1.2 `tools/loop/lib.sh`: the snapshot arm in `loop_issue_json` — a read with no `--comments` that the snapshot
  holds is answered from it, and every other read is the call it always made.
  **Verify**: `prescreen#theSnapshotAnswersWhatTheTrackerWould` — the per-candidate `gh issue view` calls fall and the
  queue is unchanged.
- [x] 1.3 `tools/loop/prescreen.sh`: build the snapshot once per round, and remove it with the citation index on exit.
  **Verify**: `prescreen#theSnapshotAnswersWhatTheTrackerWould` — one `gh issue list` per round.

## 2. The case, and the cases the snapshot supersedes

- [x] 2.1 `tools/loop/tests/cases/prescreen.sh`:
  `case_prescreen_theSnapshotAnswersWhatTheTrackerWould`, listed in `loop_shell_cases()` with its arm in
  `tools/loop/tests/loop-case-index.sh`.
  **Verify**: `bash tools/loop/tests/loop-selftest.sh --case prescreen#theSnapshotAnswersWhatTheTrackerWould` — passes.
- [x] 2.2 The same case refuses the snapshot read in a second run (`GH_STUB_TRANSIENT_FAIL='--limit 500'`, the retry
  seam emptied) and asserts the two queues byte-identical, with a counter proving the refused read was attempted.
  **Verify**: the same case — passes.
- [x] 2.3 `prescreen#oneUnreadableCandidateDoesNotStopTheScreen`,
  `prescreen#anUnansweredTrackerIsNotAnEmptyQueue` and `run#aFailedPreScreenRecordsItsStopReason` refuse the snapshot
  read first, so each reaches the per-candidate path it names.
  **Verify**: each case passes on its own, and the CI run of the whole set is green.

## 3. The stub answers what the change reads

- [x] 3.1 `tools/issues/tests/fixtures/gh`: `issue list` projects the fields named after `--json`, as `issue view`
  does.
  **Verify**: `bash tools/issues/tests/issue-tooling-selftest.sh` — all 222 cases pass.
- [x] 3.2 The same stub: `GH_STUB_CALL_LOG` appends the invocations it serves, so a case can count reads at all.
  **Verify**: `prescreen#theSnapshotAnswersWhatTheTrackerWould` — the counts it asserts come from that log.

## 4. The guard can fail

- [x] 4.1 Mutation one: `fields` loses `labels` from the snapshot's read. **Verify**:
  `evidence/mutation-identity-red.log` — red on the identity clause, and green again once restored.
- [x] 4.2 Mutation two: the snapshot arm never matches a file. **Verify**: `evidence/mutation-saving-red.log` — red
  on the read saving (`3 with it, 3 without` at the fixture's size), and green again once restored.

## 5. Rules and evidence

- [x] 5.1 `tools/loop/layout.tsv`: the five raised bounds with the reason beside each, and `loop_issues_snapshot`
  declared as `lib.sh`'s in the `owns` cell; `tools/loop/shared.tsv`: the name and its reader.
  **Verify**: `tools/gen-layout-table.sh --check` prints `ok`, and `driver#noEngineFileExceedsItsBound`,
  `driver#anOwnedFunctionIsInItsOwnersFile` and `driver#theSharedNamesAreDeclared` pass.
- [x] 5.2 `guidelines/Backlog.recipes.md` §7b: the sentence stating what the pre-screen's own start costs now.
  **Verify**: `tools/look.sh 'reads the backlog once' --path guidelines/Backlog.recipes.md` — one match.
- [x] 5.3 Evidence copied into `evidence/`: the green case run, the green pre-screen group, the two mutations, the
  live one-tree A/B and the CI run.
  **Verify**: `ls openspec/changes/fix-the-prescreen-reads-the-tracker-once/evidence` names them.
- [x] 5.4 `openspec validate fix-the-prescreen-reads-the-tracker-once --strict` passes, and the change is archived
  with the delta it merges.
  **Verify**: `openspec/changes/archive/2026-12-26-fix-the-prescreen-reads-the-tracker-once/` exists and
  `openspec/specs/agent-issue-loop/spec.md` carries the requirement.
- [x] 5.5 The delta merges into a spec that had to be repaired first: the file this archive merges into carried one
  requirement block set up to four times, and `openspec validate --strict` refused every archive with "target spec
  is structurally invalid" until `openspec/specs/agent-issue-loop/spec.md` was rebuilt from its last clean version
  (#1744, the recovery half of #1743). Nothing in this change caused that.
  **Verify**: `openspec validate fix-the-prescreen-reads-the-tracker-once --strict` — passes, and the archive above
  is what it printed.
