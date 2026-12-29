# Tasks — the portability check reads the declared portable skills

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the tree
eliminated, and `guidelines/BacklogTooling.md`, section 10 for the paragraph that gains the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/tests/portability-cases.sh` — add `portability#theSkillSurfaceIsCovered`: it lays the declared
      skills into a throwaway tree, asserts the check lists `.pi/skills/cleanup-todo/SKILL.md` among its engines
      and passes, then plants `Framstag/NaviVeylin` in that skill and asserts the check fails naming the file, the
      line and the source. Declared in `PORTABILITY_CASES` and dispatched in `portability_run_case`.
      Verify: `bash tools/tests/check-portability-selftest.sh --case 'portability#theSkillSurfaceIsCovered'`
      fails on HEAD — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`tests="1" failures="1"`).

## 2. The declaration and the surface

- [x] 2.1 `tools/tooling.json` — add `portableSkills` (the 18 names fixed in #1012's 2026-11-21 comment).
      Verify: `jq -e '.portableSkills | length == 18' tools/tooling.json`.
- [x] 2.2 `tools/check-portability.sh` — add `list_portable_skills()`, fold it into the engine set, and document
      the skill surface in the header and the printed exclusions.
      Verify: `bash tools/check-portability.sh --quiet` names the declared skill documents in the engine set.

## 3. The rephrase

- [x] 3.1 Rephrase every project value the widened check reports in the 18 declared skills to configured/generic
      wording, leaving the 12 project-owned skills untouched.
      Verify: `bash tools/check-portability.sh` exits 0 with `0 leak(s)` — `evidence/check-portability.log`.
- [x] 3.2 Realign the two existing selftests that asserted the removed project label literals to the generic
      wording (`tools/tests/check-doc-routes-selftest.sh`, `tools/issues/tests/issue-tooling-cases.sh`).
      Verify: both focused cases pass.

## 4. The record and the guideline

- [x] 4.1 `guidelines/BacklogTooling.md` §10 — one paragraph naming the skill surface as part of the engine set.
      Verify: `bash tools/check-doc-routes.sh`.
- [x] 4.2 `PORTING.md` — name `portableSkills` among the profile keys.
      Verify: `bash tools/check-doc-routes.sh`.
- [x] 4.3 `tools/tests/portability-mutations.json` — mutation 8.1: the declared skills are what is added to the
      engine set, so a value inside one is a leak.
      Verify: `bash tools/mutate.sh --mutations tools/tests/portability-mutations.json` — the case goes red under
      the mutation and green when the file is restored.

## 5. The gate

- [ ] 5.1 Run `./tools/loop/gate.sh` once; copy the XMLs it produces into `evidence/`.
