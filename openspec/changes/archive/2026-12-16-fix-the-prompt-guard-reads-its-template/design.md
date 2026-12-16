# Design

## Root cause

`run#theWorkerPromptFitsItsBudget` compares `stat -c %s` of the prompt the run rendered (`tools/loop/tests/cases/run-5.sh:641`)
with `LOOP_WORKER_PROMPT_MAX_BYTES` (`tools/loop/loop.conf:485`). The rendered file carries the item's absolute paths
ten times (`tools/loop/prompts/worker.md:28`, `:30-32`, `:45`, `:62`, `:81`, `:85`, `:200`, `:227`), and every one of
those paths sits under the case's scratch root, which the driver names by the pool slot
(`tools/loop/tests/loop-selftest.sh:941`). A slot with two digits therefore renders 10 B more than a slot with one, and
the guard's verdict is a property of the pool and not of the prompt.

## The one fix

`start_case` names the slot directory in a fixed width: `dir="$selftest_case_root/$(printf '%03d' "$slot")"`. Every
other path segment under it is already fixed-width (`case.XXXXXX` from `mktemp`, `tree`, `repo`), so after this change
the composed render of the same template is byte-identical in every slot.

## Alternatives the evidence eliminated

- **Relative paths in the prompt** (the item's direction (a)): it changes what every child is handed — the prompt's own
  text says a relative write lands in the project's tree, the class #1089 carries — and the item states it does not own
  the prompt's content. Not this change.
- **Raising or lowering `LOOP_WORKER_PROMPT_MAX_BYTES`** (direction (c)): the item states it does not raise the bound,
  and a limit that follows its measurement stops reporting growth. The bound stays at 30 000 B.
- **Measuring the template with a nominal path** (the first half of direction (b)): it would report a number ~700 B
  below what a run actually pays, and the bound's margin was derived from a real render
  (`tools/loop/loop.conf:476-484`); the guard would then be green while a real item's prompt was over the bound.

What is left of direction (b) is its other half — a fixed-width substitute for the path the measurement is taken in —
applied where the width is actually decided: the driver.

## Blast radius

- `tools/loop/tests/loop-selftest.sh` — one line plus its comment in `start_case`; the directory name is used only
  through the `$dir` local (`:942`, `:948`, `:1023`, `:1065`, `:1475`, `:1479`), so no reader of it assumes a number.
- `tools/loop/tests/cases/driver.sh` — the new case and its row.
- `tools/loop/tests/loop-case-index.sh` — the case's dispatch arm.
- `tools/loop/loop.conf` — the note above the bound gains the sentence that says what keeps the suite's figure still.
- `guidelines/BuildGate.md` §2a — the rule that owns the bound gains the same sentence as a rule, naming the case.

No production path, no prompt text and no bound value changes; a real run's render is exactly what it was.

## Rollback

Revert the four files. Nothing reads the slot directory's name except the driver itself, so the revert restores the
previous behaviour without a migration; the new case goes with it.

## What proves it

The new case refuses a slot directory whose width moves with the slot (red on this base: the directory is `0`), and
passes once the driver pads it (`005`). The guard case itself keeps reading a real render, so a template that grows is
still caught exactly as before.
