# A wild dream can only be filed as work: the tracker has two shapes and no unshaped form, so an idea is given a cause it does not have

## Why

Root cause: the filing path (`tools/issues/create.sh:171-190`) knows only tier A (`cause`) and tier B
(`change`), plus the `--sensor` and `--import` exemptions, so a shape-less finding cannot be filed as an idea;
no profile role names an unshaped class, the classify pass proposes from the whole class vocabulary, and the
pre-screen (`tools/loop/prescreen.sh:471-477`) treats every class outside `refusedClasses` as work.

Red test on the base commit `220f852b7f8ea8d55a06ba5c840f15f0edeb7872` (production files at HEAD, 2026-12-18):

- `create#anUnshapedFindingIsExemptFromTheShape` fails on HEAD — XML-free shell case, tests=1 failures=1:
  `the unshaped idea was refused the shape exemption: shape-missing: the finding names no shape ...`
- `classify#doesNotProposeTheUnshapedClass` fails on HEAD — tests=1 failures=1: the plan lists no allowed
  classes and the proposal of the unshaped class is written.
- `prescreen#anIdeaIsNotWorkAndWritesNoRefusal` fails on HEAD — tests=1 failures=1:
  `an idea is neither work nor a refusal: expected 'unshaped', got 'eligible'`.

Owning requirement: `openspec/specs/backlog-source-of-truth/spec.md` "A finding is filed in one of two shapes,
and neither is optional"; `openspec/specs/issue-priority/spec.md` "Unclassified items are classified, in the
same pass"; `openspec/specs/agent-issue-loop/spec.md` "The run acts only on authorised, eligible items".

LOOP-ROUTE: guidelines/Backlog.md §6

surface: 18 matches in 8 files under `tools/` for the rule (`refusedClasses|shape-missing|shape="exempt"|is_refused_class`) — 5 engine files changed in 10 hunks (`tools/loop/prescreen.sh`, `tools/loop/lib.sh`, `tools/issues/create.sh`, `tools/issues/classify.sh`, `tools/issues/core/Profile.java`), 3 cases added — `bash tools/look.sh 'refusedClasses|shape-missing|shape="exempt"|is_refused_class' --path tools --files`

## What changes

- The profile declares one unshaped class (`roles.unshapedClass`, empty or omitted when a project has none)
  and the classes the classify pass may propose (`roles.classifyClasses`, every class but the unshaped one).
- `tools/issues/create.sh` files a shape-less finding whose class is `roles.unshapedClass` with the body record
  `exempt`, as `--sensor` and `--import` already do; with no unshaped class declared the two-shape refusal stands.
- `tools/issues/classify.sh` lists only `roles.classifyClasses` in the plan and refuses a proposal outside it.
- `tools/loop/prescreen.sh` leaves an unshaped class out with the verdict `unshaped` — not refused, not settled,
  not work, and writes no refusal label.
- `guidelines/Backlog.md` §6 states the third exemption and the classify restriction.
