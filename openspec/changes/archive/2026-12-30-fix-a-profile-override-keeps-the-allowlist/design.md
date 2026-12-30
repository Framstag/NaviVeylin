# Design — an explicit profile override layers its keys over the project profile

## The root cause

One mechanism: `issues_resolve` in `tools/issues/lib.sh:152` treated `--profile <path>` as a replacement for
the project profile rather than as an override of the keys the caller wants to change. The profile document is
read by both shell `jq` calls (`close.sh:187` for the closure state) and the Java core
(`tools/issues/core/Profile.java`), so a partial document such as `{"baseBranch":"main"}` removed
`allowedAuthors` and `roles` from every reader at once and made the preflight refuse a login the default
profile allows.

## The single fix

`tools/issues/lib.sh:152-209`: `issues_resolve` now calls `issues_layer_profile` when the override is not the
working tree's own profile. `issues_layer_profile` reads both documents with `jq -s '.[0] + .[1]'` — jq's
object `+` replaces the default's value for each top-level key the override names and keeps every omitted key —
and stores the layered result in the content-addressed core cache (`profile-layer/<digest>.json`). Every shell
reader and the Java core then receive a complete, validated profile document; a full-profile override still
overrides every key it names.

## Blast radius

- `tools/issues/lib.sh` — one helper and the `issues_resolve` branch; no change to profile validation or to
  the core's readers.
- `tools/issues/tests/issue-tooling-cases.sh` — the new case added in the leftover work; existing full-profile
  cases keep their replacement semantics for the keys they name.
- `guidelines/BacklogTooling.md` §10 — one sentence stating the override semantics beside the profile boundary.

## Rollback

Revert the commit; `issues_resolve` returns `ISSUES_PROFILE` to the raw override path and the cached layered
files are ignored.

## Alternatives the evidence eliminated

- **Stop passing `--profile` to preflight only.** That would keep the allowlist but leave `close.sh:187`
  reading `roles` from the base-only document (still refusing for a missing closure state) and would silently
  ignore a profile that narrows `allowedAuthors`, so the two concerns still could not be expressed together.
- **Deep-merge nested objects.** A full profile derived from the default with one key deleted (the existing
  `close#refusesAProfileThatNamesNoSettledState` case deletes `roles.retiredStatus`) would have the deleted key
  restored from the default and stop refusing. Top-level key replacement keeps that refusal while a profile
  naming only `baseBranch` inherits `roles` and `allowedAuthors` whole.
- **Layering inside `Profile.java` only.** `close.sh:187` and the shell helpers read the profile path directly
  with `jq`; layering at resolution gives every reader the same document.

LOOP-ROUTE: guidelines/BacklogTooling.md §10
