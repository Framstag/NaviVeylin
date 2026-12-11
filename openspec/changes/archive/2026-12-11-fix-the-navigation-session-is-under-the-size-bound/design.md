# Design — fix-the-navigation-session-is-under-the-size-bound

## Root cause (one)

`NavigationSession.kt:82` declares the file's only class, and that class carries every topic of the car navigation
session — the state fields, the lifecycle overrides, the cold-start warmup, the deep-link intake, the error notices,
the screen stack and the companion — so the file's 1 005 lines are the sum of every topic that ever landed there.
Nothing else in the tree adds a line to it: the bound is per file (`tools/sensors/metrics/source-size.sh` counts
`git ls-files -z '*.kt' '*.java'`), so a file that carries every topic is over it exactly when the topics
collectively are. `00160cf6` is the last commit to touch the file and it is a `+163 −134` refactor of it — a net `+29` lines, `976`
before it and `1 005` after.

## The single fix

Move the topic the session does **not** own — the car's error surface — out of the class as extension functions on
`NavigationSession` in `NavigationSessionNotices.kt`, the file that already holds the three seams those members
call (`showError`, `failureNoticeText`, `scheduleSurfaceFailureReport`).

| destination | what it takes | lines out | lines in |
|---|---|---|---|
| `NavigationSessionNotices.kt` | `showStartupFailure`, `retryStartup`, `showCarFailure` | 49 | 49 |
| `NavigationSession.kt` | the class, 1 005 → **956** lines | — | — |

Every moved body is byte-identical to its original, and every moved member carries its own doc comment with it; only
the receiver moves from an implicit `this` to an explicit
`NavigationSession`, and the two members the bodies read stay in the class at the visibility the file already uses
for a sibling file's reading (`private var navigationScreen` → `internal`, `private fun startWarmup()` → `internal`,
beside the 12 `internal var` fields declared for exactly this reason). Kotlin resolves a same-package extension
without an import, so the five call sites in the class are untouched.

The diff against the base `321c86f6` is `NavigationSession.kt` −51/+2 and `NavigationSessionNotices.kt` +52: the 49
moved lines (47 of them code, 2 blank), the two visibility widenings (−1/+1 each) and the 3 blank separators between
the moved blocks. So the class's file is 956 lines and the notices file 435.

## Blast radius

Two files. No new file, no deleted file, so `architecture/structure.tsv` gains no row and the `package-extent`
count of `com.naviveylin.auto.navigation` stays at the 15 files it measures today
(`DeclarationRules.ROW_EXTENT_CEILING` is 15, `architecture/src/main/kotlin/com/naviveylin/architecture/DeclarationRules.kt:37`).
No requirement changes, so no delta spec. Five call sites (`NavigationSession.kt:417`, `:549`, `:564`, `:591`, `:725`)
keep their text; `NavigationSessionNotices.kt` gains one import (`com.naviveylin.auto.host.ErrorScreen`).

Rollback is a single `git revert`: the moved bodies are the originals, and undoing the two visibility widenings
restores the file exactly.

## The alternatives the evidence eliminated

- **A new topic file, `NavigationSessionDeepLinks.kt`** (the deep-link intake is the other candidate topic, 70
  lines): eliminated by the row's extent ceiling. `com.naviveylin.auto.navigation` already holds exactly 15
  production files and `DeclarationRules.ROW_EXTENT_CEILING` is 15, so a 16th file trades this item for a
  `package-extent` one. Paying for it by folding the 42-line `FailureNoticeText.kt` into the notices file was
  written, compiled and withdrawn: the row's probe cannot be taken in the session that makes a deletion, because
  the measurement's source list is `git ls-files`, which still names a worktree-deleted path until the run stages
  it — the probe answered `verdict=error`, `claim=… no-source-list`. The tree is unchanged by that attempt.
- **The cold-start warmup cluster** (147 lines, the largest single candidate): eliminated because it reads three
  `private` members of the class (`warmupJob`, `lastWarmupStep`, `warmupCompleted`) and no existing file owns
  cold start, so the move would buy this item with three more visibility widenings and a worse home.
- **Trimming documentation or comments to reach 1 000**: eliminated as the defect the item exists for — the row
  counts lines, and a file 5 lines under the bound is one topic away from the next item.
