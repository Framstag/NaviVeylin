# Tasks — a derived answer is a predicate class, not the caller's verb

- LOOP-ROUTE: guidelines/Backlog.md §5

## 1. The cases, red first

- [x] 1.1 `tools/issues/tests/fixtures/scenarios/derive/issues.json`: one item carrying `agent/needs-decision` whose
      last comment is an escalation naming no change, no path and no `#N` — a record the tree does not entail.
- [x] 1.2 `answer#deriveRefusesWhenNoPredicateHolds` in `tools/issues/tests/issue-tooling-cases.sh`: `answer.sh <that
      item> --derive` exits 3, the stub `gh` records no `issue comment` and no `issue edit`, and the refusal names all
      three clauses (`retire`, `continue`, `park`).
- [x] 1.3 `answer#deriveRefusesBesideAVerb`: `--derive --park` and `--derive --decision <text>` each exit 2 and write
      nothing.
- [x] 1.4 Register both in `ISSUES_SHELL_CASES` and add their dispatch rows.
- [x] 1.5 Verify red on the base: `bash tools/issues/tests/issue-tooling-selftest.sh --case
      answer#deriveRefusesWhenNoPredicateHolds` — `FAIL`, `evidence/red-on-head.log` (HEAD is the base commit
      `1fb7b097` and no production line is written yet).

## 2. The seam in `tools/issues/lib.sh`

- [x] 2.1 `ISSUES_DERIVE_CLAUSES` (the three `<outcome>:<clause>` entries, retire/continue/park), the empty
      `ISSUES_DERIVE_PREDICATES` registry, `issues_derive_registered`, and `issues_derive_answer` — added as one
      section after `issues_stale_citations_of`, before the `discovery, for the self-test` header.
- [x] 2.2 `ISSUES_PREDICATE_MARKER` beside `ISSUES_ANSWER_MARKER` and `ISSUES_PARK_MARKER`.
- [x] 2.3 Verify: `bash -n tools/issues/lib.sh` and
      `tools/look.sh 'issues_derive_answer|ISSUES_DERIVE_PREDICATES|ISSUES_PREDICATE_MARKER' --path tools/issues/lib.sh`
      names the class, the registry and the marker.

## 3. The flag in `tools/issues/answer.sh`

- [x] 3.1 The `--derive` flag, the usage and header lines it changes, and the guard that refuses it beside a verb or
      beside `--decision`.
- [x] 3.2 The derive block after the decision-label check and before the comment write: read the record, call the
      class, refuse with the three verdicts on `-`, otherwise set `outcome`/`decision`/`evidence`/`predicates`.
- [x] 3.3 The predicates marker line in the comment and the `predicates` field in the `--json` output.
- [x] 3.4 Verify: `bash -n tools/issues/answer.sh`, then the two cases from §1 pass.

## 4. Green, and the change's own record

- [x] 4.1 `evidence/cases-1.log`: the two cases, `PASS`.
- [x] 4.2 `evidence/issue-tooling.log`: the whole suite — `tools/issues/tests/issue-tooling-selftest.sh` — green, its
      own `all N cases passed` summary quoted.
- [x] 4.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-a-derived-answer-is-a-predicate-class --root .` and
      fix what it reports.
- [x] 4.4 The rule bullet in `guidelines/Backlog.md` §5 — the three clauses, the refusal, the verb pair refused, the
      two cases named — and the same `LOOP-ROUTE` line in this change's markdown.
- [x] 4.5 No `tools/feature-list/specs.json` row is owed: the delta changes the shipped capability `decision-queue`
      (`openspec/specs/decision-queue/spec.md`), which already has its line, and introduces no new capability id.

## 5. The archive, then the gate

- [x] 5.1 `openspec archive --yes fix-a-derived-answer-is-a-predicate-class` — the delta merges into
      `openspec/specs/decision-queue/spec.md` before the gate measures the tree.
- [x] 5.2 `./tools/loop/gate.sh --plan --base 1fb7b097` — its first line is the issue tooling's own suite, run before
      anything else this delta owes.
- [ ] 5.3 `./tools/loop/gate.sh` started detached, polled to its `LOOP-GATE:` line; the numbers quoted in the report
      and in `evidence/gate.log`.
