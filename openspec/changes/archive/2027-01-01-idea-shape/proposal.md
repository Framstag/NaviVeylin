# A wild dream can only be filed as work: the tracker has two shapes and no unshaped form, so an idea is given a cause it does not have

## Why

Root cause: the filing path (`tools/issues/create.sh:198`) knows only tier A (`cause`) and tier B (`change`), plus the
`--sensor` and `--import` exemptions, so a shape-less finding can only be filed by claiming one of the two — and with a
cause the pre-screen queues an idea as work and the run adopts the first fix it finds. No profile role names an unshaped
class, so the classify pass proposes from the whole class vocabulary (`tools/issues/classify.sh:78`), and the pre-screen
(`tools/loop/prescreen.sh:792`) treats every class outside `refusedClasses` as work.

Red tests on the base `b3463bb97`, production files at HEAD:

- `create#anUnshapedFindingIsExemptFromTheShape` fails on HEAD — tests="1" failures="1": the unshaped idea was refused
  the shape exemption with `shape-missing` (`evidence/red-on-HEAD-create.xml`).
- `classify#doesNotProposeTheUnshapedClass` fails on HEAD — tests="1" failures="1": the plan lists no allowed classes
  and the proposal of the unshaped class is written (`evidence/red-on-HEAD-classify.xml`).
- `prescreen#anIdeaIsNotWorkAndWritesNoRefusal` fails on HEAD — tests="1" failures="1": `an idea is neither work nor a
  refusal: expected 'unshaped', got 'eligible'` (`evidence/red-on-HEAD-prescreen.xml`).

Green after the change: the same three cases — tests="3" failures="0" (`evidence/after-change.xml`).

Owning requirements: `openspec/specs/backlog-source-of-truth/spec.md` "A finding is filed in one of two shapes, and
neither is optional"; `openspec/specs/issue-priority/spec.md` "Unclassified items are classified, in the same pass";
`openspec/specs/agent-issue-loop/spec.md` "An unshaped idea is not work and is not refused".

LOOP-ROUTE: guidelines/BacklogWorkflow.md §6

surface: 3 shape sites and 2 role reads over 5 engine files (`tools/issues/create.sh`, `tools/issues/classify.sh`,
`tools/issues/core/Profile.java`, `tools/loop/prescreen.sh`, `tools/loop/lib.sh`) plus the profile
(`tools/tooling.json`) and the guideline that owns the rule (`guidelines/BacklogWorkflow.md`).

## What changes

- The profile declares one unshaped class (`roles.unshapedClass`, empty or omitted when a project has none) and the
  classes the classify pass may propose (`roles.classifyClasses`, every class but the unshaped one).
- `tools/issues/create.sh` files a shape-less finding whose class is `roles.unshapedClass` with the body record
  `exempt`, as `--sensor` and `--import` already do; with no unshaped class declared the two-shape refusal stands.
- `tools/issues/classify.sh` lists only `roles.classifyClasses` in the plan and refuses a proposal outside it.
- `tools/loop/prescreen.sh` leaves an unshaped class out with the verdict `unshaped` — not refused, not settled, not
  work, and writes no refusal label.
- `guidelines/BacklogWorkflow.md` §6 states the third exemption and the classify restriction.
