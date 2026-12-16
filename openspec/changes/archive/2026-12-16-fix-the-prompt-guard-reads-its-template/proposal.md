# fix-the-prompt-guard-reads-its-template

## Why

**Observed.** `run#theWorkerPromptFitsItsBudget` (`tools/loop/tests/cases/run-5.sh:629`) measures the prompt the run
has just rendered and compares it with `LOOP_WORKER_PROMPT_MAX_BYTES` (`tools/loop/loop.conf:485`, 30 000 B). Ten of
the composed prompt's substitutions are absolute paths under the case's own scratch root — `{{CHANGE_ROOT}}` once
(`tools/loop/prompts/worker.md:28`), `{{WORK_PACKAGE}}` twice (`:30`, `:85`), `{{EVIDENCE_DIR}}` three times (`:31`,
`:200`, `:227`), `{{SCRATCH_DIR}}` once (`:32`) and `{{WORKER_REFERENCE}}` three times (`:45`, `:62`, `:81`), rendered
from `tools/loop/child.sh:777-778` and `:835-843` and from `tools/loop/run.sh:1917-1919` — and the driver names the
directory every case's trees sit under by its pool slot, `dir="$selftest_case_root/$slot"`
(`tools/loop/tests/loop-selftest.sh:941`, handed to the case as `LOOP_CASE_TMP` at `:972`). One more character in that
directory is therefore exactly 10 B more prompt: the same case renders 29 002 B in slot 5 and 29 012 B in slot 15.

**Root cause.** The number the guard compares against the bound is the tree's, not the template's: the composed size
= template + the case's own paths, and the suite gives two cases in the same run different path lengths. So the guard
fails on where the work sits, not on what the prompt says. Issue #1115 records the flip: 29 012 B against a bound of
29 000 on #1064's gate at 21:19Z (`.pi/issue-loop/items/1064/gate.log:865`, the case's own failure at `:893`) and a
**PASS** an hour earlier on the same head (`f4234e6a`) and the same diff (`8067382fccbf91f7`), while
`run#aQuotaHoldPausesTheRunAndResumesIt` printed the same 29 012 B in that passing run.

**Red case.** `driver#aCasesScratchRootIsTheSameWidthWhateverTheSlot` fails on this base with the driver's own name for
the slot: `FAIL … the case root names its slot '0', a name whose width moves with the pool slot …` (suite tally
`1 of 1 cases failed`, `red-case.log`, the run of 2026-12-13; the fix's run is `green-case.log`, `PASS`). The mechanism
is the ten substitutions above: one character of the case's path is ten bytes of prompt (`tools/look.sh` over
`tools/loop/prompts/worker.md` lists the ten sites).

**Why it holds today and not only in that log.** The bound sits 477 B above the 29 523 B render this base leaves
(`tools/loop/loop.conf:483-484`), and each extra digit of a slot is 10 B, so a pool above ~48 slots crosses the bound
with no change to the prompt at all. The suite is one case per CPU.

## What changes

The driver names a case's slot directory in a fixed width — `"$selftest_case_root/$(printf '%03d' "$slot")"` — so every
slot's path has the same length and the guard reads the template's size in slot 5 and in slot 15 alike. The bound is
not touched, and neither is the prompt: the runtime line that names a render over the bound
(`tools/loop/child.sh:1072-1082`) still reads the tree the run actually rendered in.

## Surface

`surface: 1 case added, 0 rewritten, 0 fixtures realigned — tools/look.sh '{{CHANGE_ROOT}}\|{{WORK_PACKAGE}}\|{{EVIDENCE_DIR}}\|{{SCRATCH_DIR}}\|{{WORKER_REFERENCE}}' --path tools/loop/prompts/worker.md (10 substitution sites), and the two files that name the slot directory (tools/loop/tests/loop-selftest.sh:941, tools/loop/tests/loop-case-index.sh)`

## Route

- LOOP-ROUTE: guidelines/BuildGate.md §2a

The section is "Rule: a prompt is charged on every turn, so its size is a recorded
bound" (`guidelines/BuildGate.md:126-136`), the one that owns the bound and names this case.
