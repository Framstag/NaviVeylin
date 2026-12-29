# Proposal — the portability check reads the declared portable skills

- LOOP-ROUTE: guidelines/BacklogTooling.md §10

## Why

**Root cause.** `tools/check-portability.sh` builds its engine set from the production tool directories and the
loop's prompt skeletons only — `list_engines()` walks `tools/issues tools/sensors tools/loop`
(`tools/check-portability.sh:226`), `list_templates()` walks `tools/loop/prompts/*.md` (`:235`) — while `.pi/**`
is documented as machine-local state (`:248`). A skill is an engine (it is copied into the second project with the
tooling), but no path in the surface names one, so a project value inside a portable skill is invisible to the
rule. One mechanism, one fix: the profile declares the portable skills and the check reads their documents.

**Evidence, verified against the tree (issue #1535).** `tools/check-portability.sh:220-230` lists engines under
`tools/` only; `.pi/skills/` holds 30 skills, of which the 18 portable ones are named by nothing in the profile
(`jq -r 'keys[]' tools/tooling.json` carried no `portableSkills` before this change). The red case
`portability#theSkillSurfaceIsCovered` (`tools/tests/portability-cases.sh`) lays the declared skills into a
throwaway tree and asserts the check lists `.pi/skills/cleanup-todo/SKILL.md` among its engines; on HEAD the
check's engine set does not contain the skill, so the case fails — XML `tests="1" failures="1"`
(`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). After the change it passes
(`evidence/green-skill-surface.log`).

**Owning capability and requirement.** `tooling-portability`, requirement "The check's engine surface includes
the portable skills". The routing guideline is `guidelines/BacklogTooling.md`, section 10 "Portability".

**Surface.** 1 case added and 1 revert-check added (`tools/tests/portability-cases.sh`, its arm in
`tools/tests/portability-mutations.json`), 1 profile key added (`tools/tooling.json` → `portableSkills`, 18
names), 1 engine file changed (`tools/check-portability.sh`), 1 guideline paragraph added
(`guidelines/BacklogTooling.md` §10), `PORTING.md` naming the key, and 2 existing selftest expectations
realigned (`tools/tests/check-doc-routes-selftest.sh`, `tools/issues/tests/issue-tooling-cases.sh`) because they
asserted the project label literals the rephrase removes. The leak census
`bash tools/check-portability.sh --quiet` reported **111 sites over 13 portable skills** before the rephrase and
`0 leak(s)` after; the rule census `tools/look.sh 'an engine names no project value'` printed
`LOOK: 13 matches in 12 files`.

This change is additive: the check reads one more declaration and scans one more surface. The rollback path is to
remove `portableSkills` from the profile and the `list_portable_skills` call from the check; the rephrasings are
documentation and stay valid either way.
