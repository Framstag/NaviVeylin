# Fix: an explicit profile override layers its keys over the project profile

## Why

**Root cause.** `issues_resolve` in `tools/issues/lib.sh:152` replaced the discovered project profile with
the `--profile <path>` document wholesale. A caller pointing `close.sh --landed` at the project's base
(`{"baseBranch":"main"}`) therefore also replaced `allowedAuthors` and `roles`: `issues_preflight` passed the
override to `Policy.preflight`, `Profile.allowedAuthors()` read the absent key as an empty allowlist, and
`close.sh` found no `roles.closeStatus`. The refusal `author-not-allowlisted: Framstag` named the allowlist
condition while the real cause was the profile replacement.

**Evidence against HEAD.** On the base commit with the new case at
`tools/issues/tests/issue-tooling-cases.sh:3403`, `bash tools/issues/tests/issue-tooling-selftest.sh --case
'close#aProfileThatNamesOnlyTheBaseKeepsTheAllowlist'` failed with
`author-not-allowlisted: Framstag: expected '0', got '3'` — XML `tests="1" failures="1"` at
2026-12-29T20:40:11Z (`evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`). After the fix the same case
passes (`tests="1" failures="0"` at 2026-12-29T20:42:12Z, `evidence/after-change.xml`).

**Owning capability.** `openspec/specs/issue-backlog/spec.md` — the tooling profile discovery requirement,
which states that only an explicit argument can override the working tree's project.

**The single fix.** Resolve an explicit `--profile` as an override of top-level profile keys laid over the
working tree's `tools/tooling.json` (`tools/issues/lib.sh:152-209`): keys the override omits keep the default
(the allowlist, roles, namespaces, bounds), keys it names replace the default values whole (so
`allowedAuthors: ["someone-else"]` still refuses an omitted login). The resolved layered profile is a cached
file, so every shell reader and the Java core read the same document.

## Impact

Affected files:

- `tools/issues/lib.sh` — `issues_layer_profile` and the `issues_resolve` call into it.
- `tools/issues/tests/issue-tooling-cases.sh` — the red case
  `close#aProfileThatNamesOnlyTheBaseKeepsTheAllowlist`.
- `guidelines/BacklogTooling.md` §10 — states that an explicit profile override layers top-level keys.

Additive for callers that passed a complete profile; corrects partial overrides. Rollback: revert the commit;
the resolved profile returns to the raw override document.

LOOP-ROUTE: guidelines/BacklogTooling.md §10
