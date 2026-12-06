# Tasks — the requirement states the one-mechanism case

- LOOP-ROUTE: guidelines/Backlog.md §5

## 1. The case, red first

- [x] 1.1 Add `case_shaping_theOneMechanismCaseIsStated` to `tools/issues/tests/issue-tooling-cases.sh` — a case over
      the three documents that have to agree: the shipped requirement, the guideline paragraph and the reader, each
      asserted on the words "where only one mechanism explains the symptom".
- [x] 1.2 Register the name in `ISSUES_SHELL_CASES` (`:126`) and in the dispatcher (`:320`), so `--list` names it and
      `check-case-names.sh` sees one name per case.
- [x] 1.3 Verified red on HEAD `0e017ad3`: the case fails with the sentence the defect is —
      `evidence/red-on-head.log`, `evidence/red-on-head.xml` (`tests="1" failures="1"`, 2026-12-06T00:59:45Z).

## 2. The three documents

- [x] 2.1 `openspec/specs/shaping-inbox/spec.md`: the requirement's enumeration sentence carries the case — "or where
      only one mechanism explains the symptom, that one mechanism" — and one new scenario names it with
      `shaping#theOneMechanismCaseIsStated`. The delta is `specs/shaping-inbox/spec.md`; the shipped spec carries it
      when the change is archived.
- [x] 2.2 `guidelines/Backlog.md` §5: the paragraph at `:328` carries the same clause in the same words.
- [x] 2.3 `.pi/skills/reshape-issue/SKILL.md`: the front-matter description (`:3`), section 2's opening (`:51`) and
      the sentence that refuses a padded set (`:63`) say the case in the same words; nothing else in the reader
      changes.

## 3. The record

- [x] 3.1 The refused change's `design.md` is annotated with the case and the change that records it; the plan it
      holds is left as it stood.

## 4. The verification

- [x] 4.1 Green: the case passes with the requirement, the guideline and the reader in the same words —
      `evidence/green-shaping-cases.log`, `evidence/green-shaping-cases.xml` (`tests="1" failures="0"`,
      2026-12-06T00:59:54Z).
- [x] 4.2 Revert-check: the requirement's sentence reverted makes the case fail for the right reason —
      `evidence/revert-check-red.log` (2026-12-06T00:59:49Z); restored, it passes again —
      `evidence/revert-check-green.log` (2026-12-06T00:59:54Z).
- [x] 4.3 `bash tools/loop/evidence-check.sh openspec/changes/archive/2026-12-06-fix-the-reshape-states-the-one-mechanism-case --root .`
      — `evidence/evidence-check.log` (`evidence-check: PASS`, six checks ok).
