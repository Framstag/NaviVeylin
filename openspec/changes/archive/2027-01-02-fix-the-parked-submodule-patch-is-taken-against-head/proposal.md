# Proposal — the parked submodule patch is taken against `HEAD`

## Why

**Root cause.** `tools/loop/run.sh:467` writes a dirty submodule's difference as `git -C "$sub" diff`, and `git diff`
reads the working tree against the **index**, not against `HEAD`. Work the child **staged** inside the module is in
the index, so the patch is empty of it: the parking step's untracked sweep at `tools/loop/run.sh:469-478` reads the
`?? ` rows of `git status --porcelain` alone, and a staged new file is an `A ` row, so neither half of the record
carries the file. The patch that is then archived — and the item that is closed on it — describes the change with its
proof removed, which is what happened to #1787: its `green-after-fix.log` ends `All tests passed (7 assertions in 1
test case)`, the parked `submodule-app_src_main_cpp_libosmscout.patch` holds `Tests/CMakeLists.txt`,
`Tests/meson.build` and the `ChargingStationFeature.cpp` literals, and it carries **no `new file mode` hunk** for the
test the child had staged, so the test is gone with the worktree.

The two halves of the same rule already read `HEAD` everywhere else — `tools/loop/leftovers.sh:273`
(`git -C "$LOOP_WORKTREE" diff HEAD --no-color`) and `tools/loop/leftovers.sh:340`
(`git -C "$LOOP_ROOT" diff HEAD --no-color`), with the comment at `tools/loop/leftovers.sh:268-271` naming exactly
this failure ("`git diff` shows neither a staged addition nor a staged deletion"). The parking step is the one site
that was written before that reading and was never brought to it.

**The red test.** `run#aParkedSubmodulePatchCarriesAStagedNewFile` (`tools/loop/tests/cases/run-10.sh`): a fixture
project whose submodule is a real module (`submodule_fixture`), a kept worktree carrying that module with a new file
staged in it, a marker naming the item, and one ordinary leftover beside it so the start reads the tree as dirty. The
parking step runs at the start and the case reads the patch it wrote for `new file mode` and for the file's name, and
reads the untracked copy path beside it for the file nothing staged. On HEAD the patch carries no `new file mode`
hunk and the case fails; with the repair it carries the file and passes.

**Evidence (issue #1864).** The item's own record of the loss: `#1787`'s parked patch and its `-files` copy, quoted
above, and `tools/loop/run.sh:467` as the site that produced them.

**Route.** The rule is stated in `guidelines/Backlog.recipes.md`, section 7e "Leftovers, the report and the queue".

LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

**Surface, counted before the plan was fixed.** `./tools/look.sh 'submodule-\$target'` prints
`LOOK: 5 matches in 1 files` — `tools/loop/run.sh`, the five lines of the parking block; one of the five is the
defect, the other four are its patch path, its untracked copy and its event. `./tools/look.sh 'diff HEAD'` prints the
two sites that already take the record against `HEAD` (`tools/loop/leftovers.sh` × 4, of which two are the reads) —
the reading this site is brought to, not a second one. No case and no fixture asserts the parking step today: the
suite's declared set carries no `park_dirty_submodules` case, so this change adds one and rewrites none.

## What Changes

- **CHANGE the object the parked patch is taken against** at `tools/loop/run.sh:467`: `git -C "$sub" diff HEAD`, so a
  staged addition, a staged deletion and an unstaged change all reach the patch.
- **KEEP the untracked copy path** (`tools/loop/run.sh:469-478`) unchanged: a file still untracked is not in the patch
  and is copied whole beside it, as a `git diff HEAD` also does not carry it.
- **NAME the rule where the loop's leftovers are stated**: one sentence in `guidelines/Backlog.recipes.md`, section 7e.
- **ADD the case** `run#aParkedSubmodulePatchCarriesAStagedNewFile` to the suite's `run#` group (`run-10.sh`, the arm
  in `tools/loop/tests/loop-case-index.sh`), and a spec scenario under the capability that owns the loop's kept
  worktree and its leftovers, `agent-issue-loop`.

## Impact

- One engine line (`tools/loop/run.sh`), the case that guards it, its arm, the case file's raised bound, one guideline
  sentence and one capability delta. No product code, no build: the delta compiles nothing, so the structural checks
  and the shell suite are its gate.
- The parked patch of a submodule item becomes what the item's record claims it is: the difference the child left,
  staged or not. Nothing else about parking — the untracked copy, the `files=` count, the restore to the recorded
  pointer — moves.
