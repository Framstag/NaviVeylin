# Design — a red base names the cause it read

## Root cause

`tools/loop/run.sh:1077-1087` reads one word from `LOOP_BASE_CI_CMD` and, on any conclusion that is not green, notes
or refuses with that word alone: `loop_emit base-ci-red reading="$base_ci"` and `stop_run "the base's own CI is red
($base_ci)…"`. The reading is the only fact the refusal carries, so a red base that is one flaky unit test in an
otherwise-clean suite is named exactly like a build failure, and the failing job, step and test exist only in the
pipeline log.

## The single fix

One more profile command, read on the refusal branch only:

- `LOOP_BASE_CI_CAUSE_CMD`, empty by default. When it names a command and the reading is red, the engine runs it with
  the same `< /dev/null 2>/dev/null | head -1` discipline as `LOOP_BASE_CI_CMD` and takes its first line as the cause.
- The cause rides in the `base-ci-red` event (a new `cause` field, `no cause named` when nothing was read) and in the
  stop reason, so the record and the refusal name the same fact.
- An unnamed key emits `cause=no cause named` and a refusal unchanged in substance, so the change is additive.

Why the key is the profile's and not the engine's: the four words the engine matches (`success`, `passing`,
`skipped`, `cancelled`) are the engine's conclusion-to-refusal mapping (design of
`fix-a-cancelled-base-run-is-not-a-red-base`). The cause is not — only the project knows whether its forge can name a
failing job, step or test, and the engine names no project API. The profile that answers the conclusion therefore
answers the cause.

## The reading is still a refusal

The item's cost is a flake refusing every start. Naming the cause does not change which reading refuses: that
trade-off is recorded as the owner's (`tools/loop/loop.conf:64-70`, "the default is no key at all") and this change
does not reverse it. What changes is that the refusal and the record now say *why*, so the distinction between a
flaky single test and a build failure is in the loop's own output rather than re-derived from the pipeline log.

## Blast radius and rollback

`tools/loop/run.sh` (one arm), `tools/loop/loop.conf` (one key), `tools/loop/events.tsv` (one field), the new case
plus its index arm, and `guidelines/Backlog.recipes.md` section 7d. No compiled code and no Android module. Rollback:
unset `LOOP_BASE_CI_CAUSE_CMD`, and the refusal is the one the tree carried before; the new case returns to the red it
shows on the base.

## Alternatives eliminated

- Carrying the cause through `LOOP_BASE_CI_CMD` itself (a red word with the detail appended) is not the engine's fix:
  the engine's `case` matches the four words exactly, so a suffixed word still matches `*`, but the engine would then
  depend on a shape its profile never states. A second key states it, and a green base never pays for the read.
- Reading the forge's annotations from the engine is impossible: the engine is portable and names no forge API, and
  the profile's own command is the only place the project's API is known.
- Retrying the reading, or proceeding on a red base, is a policy the item's own fix shape keeps separate and the
  recorded decision leaves with the owner; this change adds neither.
