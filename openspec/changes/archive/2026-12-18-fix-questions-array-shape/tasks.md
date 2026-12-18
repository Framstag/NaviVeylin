# Tasks — refuse a plain-string `questions` array

## 1. The guard and its case

- [x] 1.1 `tools/issues/create.sh` — refuse any `questions` entry that is not an object with `question-shape` (exit 3,
      naming the entries) before the decision guards; count answered object entries in the `decision-missing` guard;
      read `.decision` only on object entries; state the entry's shape in the header.
      Verify: the tree half of `evidence/question-shape-probe.sh` passes the new case.
- [x] 1.2 `tools/issues/tests/issue-tooling-cases.sh` — add `create#aTierBWithStringQuestionsIsRefused` to the case
      list, the dispatch and the case body: exit 3, `question-shape`, the entry named, no issue created.
      Verify: `bash tools/issues/tests/issue-tooling-selftest.sh --case 'create#aTierBWithStringQuestionsIsRefused'`.
- [x] 1.3 `evidence/question-shape-probe.sh --engine base --out evidence/red-on-HEAD.xml` fails on the base engine
      (`tests=1 failures=1`); `--engine tree --out evidence/after-change.xml` passes (`tests=1 failures=0`).
      Verify: both XML tallies are under this change's `evidence/`.

## 2. Documents and their route

- [x] 2.1 `.pi/skills/create-issue/SKILL.md` — the tier-B bullet states the entry shape
      (`{"question": …, "decision": …}`), the refusal name `question-shape`, and why a string fails.
- [x] 2.2 `guidelines/Backlog.md` §5 — one rule: entries are objects, and the count is of answered objects, with the
      five 2026-12-16/17 filings and the case that guards it.
      Verify: `tools/look.sh 'question-shape' --path guidelines/Backlog.md`.
- [x] 2.3 `tools/doc-routes.json` — the new rule is a `rules` entry on the `guidelines/Backlog.*` route, matching
      the rule's name in `guidelines/Backlog.md` §5.
      Verify: `bash tools/check-rule-routes.sh` exits 0 and reaches the rule.

## 3. The artifacts the delta owes

- [x] 3.1 `specs/backlog-source-of-truth/spec.md` — the modified requirement plus one scenario whose `**Case**:` is
      the case 1.2 adds.
      Verify: `bash tools/check-case-names.sh` and
      `bash tools/check-change-readiness.sh openspec/changes/fix-questions-array-shape`.
- [x] 3.2 `bash tools/loop/evidence-check.sh openspec/changes/fix-questions-array-shape --root .` → no report.
- [x] 3.3 Archive with `openspec archive --yes`, then the project's gate `./tools/loop/gate.sh` once.
