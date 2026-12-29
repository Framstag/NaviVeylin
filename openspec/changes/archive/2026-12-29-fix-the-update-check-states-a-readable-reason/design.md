# Design — the update check states a readable failure reason

## Root cause

`MapUpdatesSection.kt:107` renders `state.lastAttemptFailure` as
`stringResource(R.string.updates_check_failed, it.javaClass.simpleName)`. The failure is a
`RepositoryFailure` value, so the banner shows the Kotlin class simple name (`CleartextBlocked`,
`HttpStatus`, `TransportFailed`, `MalformedUrl`, `UnsupportedSchema`) rather than wording a user can act on.
The resources already hold `updates_check_failed` and `updates_check_failed_unknown`, and the source-test
path already maps the same sealed cases to localized text (`MapManagerScreen.kt:535-550`).

## The single fix

Add one private composable helper in `MapUpdatesSection.kt:136` that maps each actionable `RepositoryFailure`
to a localized fragment, and let the banner wrap it with `updates_check_failed`; the remaining cases
(`MalformedDocument`, `WrongDocumentKind`, `DatabaseNotPublished`, `VerificationFailed`,
`DatabaseVersionMismatch`, `NoFilesPublished`, `InstallFailed`) fall back to
`updates_check_failed_unknown`. The five fragments live in both locale string tables, so `:core` still owns
no wording and the German build keeps every key.

## Blast radius

One composable file, its two string tables and one test class. No `:core` API changes, no state or view-model
change, and no other screen reads the banner's text. The other `javaClass.simpleName` occurrences found by
`tools/look.sh 'javaClass.simpleName' --path app/src` are logging/diagnostic or basemap paths and are
outside this item.

## Alternatives the evidence eliminated

- **Interpolate `failure.toString()`** — still an English, developer-facing data-class rendering, not a
  localized reason, and it leaks payload details such as exception text or status numbers without wording.
- **Reuse the `source_test_*` strings** — those messages interpolate the repository URL and describe a
  source test, and the check banner has no URL argument; reusing them would misstate the context.
- **Move the wording into the view model** — the section is a composable that already resolves its other
  strings with `stringResource`, and the existing source-test mapping is a composable; a view-model-owned
  message would add state plumbing for no behavioural gain.

## Rollback

Revert the four touched files. The new resource keys are referenced only from `MapUpdatesSection.kt`, so
removing them with the helper restores the previous behaviour without leaving dangling references.
