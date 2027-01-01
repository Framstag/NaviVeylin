# Design — a blocked item records its reason

## Root cause

`tools/loop/worktree-arm.sh:227` recorded the refused-start block as
`loop_state done "$issue" --result blocked --verdict blocked --note "$start_out"`, with no `--stop-reason`, so
`stopReason` was null even though the refusal is in `$start_out`. The same omission was on the direct blocked writes at
`tools/loop/worktree-arm.sh:109`, `:131`, `:313` and `tools/loop/run.sh:846`. The closed vocabulary in
`tools/loop/state-item.sh:282-283` had no class for the refusal shapes a start raises, so the arm could not name them.

## The single fix

- `block_stop_class_for_refusal` (`tools/loop/worktree-arm.sh:64`) reads the refusal text the arm already holds and
  returns one class from the closed vocabulary: `branch-carries-work` when the branch carries commits the base does
  not, `base-moved` when the base moved, `gate-red` when the refusal names a red gate, `uncommitted` when the
  worktree is not clean, and `refused` for any shape it does not recognise.
- The refused-start arm (`:227`) passes `--stop-reason "$stop_class"`. When the shape is unrecognised it records the
  refusal's first clause as the note (the first line of `$start_out`) rather than the whole multi-line refusal, so
  the reason is present and readable; recognised shapes keep the refusal text they already wrote.
- The other direct blocked writes pass an existing vocabulary class: the host memory floor (`:109`) `bound`, the
  unreadable tracker (`:131`) `unanswered`, the dirty-leftovers writes (`:313`, `run.sh:846`) `uncommitted`.
- `tools/loop/state-item.sh` extends the closed vocabulary and its usage error with `branch-carries-work`,
  `base-moved` and `gate-red`. The requirement in `specs/agent-issue-loop/spec.md` of this change names them and the
  unrecognised-shape fallback.

## Alternatives the evidence eliminated

- **Storing the refusal's first clause directly in `stopReason` for an unrecognised shape.** The field is a closed
  vocabulary and the existing case `state#aBlockedItemNamesTheMechanismThatStoppedIt` asserts an unknown value is
  refused before anything is written. The fallback class is the vocabulary's own `refused`; the first clause goes in
  the note, which already carries the prose side of the refusal.
- **Adding the new classes to `tools/loop/block-classes.tsv` and `tools/loop/core/Classify.java`.** That table covers
  `step_classify` sites only; the direct `loop_state done` arms do not call `step_classify`, and
  `block#theClassifierAnswersEverySiteThatBlocks` pins its nineteen sites. Only the state vocabulary is extended.
- **Widening the report to print the note.** The item explicitly excludes it; the report reads `stopReason`.

## Blast radius

- `tools/loop/worktree-arm.sh` — the mapping helper and the four direct blocked writes.
- `tools/loop/run.sh` — one `--stop-reason` on the kept-worktree blocked write.
- `tools/loop/state-item.sh` — vocabulary list and usage error.
- `tools/loop/tests/cases/state.sh`, `tools/loop/tests/loop-case-index.sh` — the new case and its arm.
- `guidelines/Backlog.recipes.md` — section 7e names the classes and the direct arm.
- `tools/loop/layout.tsv` — raised bounds for the grown engine files and the new owned helper.

## Rollback

Revert the change's diff; the state writer still accepts the old vocabulary and empty values, so records written
with the new classes remain readable only by the old writer after this change is reverted with the new classes
removed from the vocabulary — the change archives as one commit.
