# Design — A wild dream can only be filed as work: the tracker has two shapes and no unshaped form, so an idea is given a cause it does not have

## Root cause

The tracker's vocabulary has no unshaped form: `tools/issues/create.sh` accepts only a `cause` (tier A) or a
`change` (tier B) and refuses a shape-less finding, the profile has no role naming an idea class, the classify
pass proposes from the whole class vocabulary, and the pre-screen queues every eligible class it does not refuse.

## The single fix

Read the unshaped class and the classify classes from the profile's `roles` section (`unshapedClass`,
`classifyClasses`; both optional, so a project that declares none keeps today's behaviour):

- `tools/issues/core/Profile.java` reads `roles.<key>` (`roles.unshapedClass` and `roles.classifyClasses`).
- `tools/issues/create.sh` grants the shape exemption to a shape-less finding whose class is the unshaped class
  and writes the existing `exempt` body record.
- `tools/issues/classify.sh` narrows its plan and its proposal gate to `roles.classifyClasses`.
- `tools/loop/prescreen.sh` adds the `unshaped` verdict ahead of `is_refused_class`, writes no refusal label,
  and `tools/loop/lib.sh` loads the two new optional role keys.
- `tools/tooling.json` declares `class/idea`, `roles.unshapedClass: "idea"` and `roles.classifyClasses` as every
  class but the unshaped one.

The recorded owner decision for the pre-screen branch is implemented exactly: a branch of its own ahead of
`is_refused_class`, with the verdict `unshaped`; `roles.refusedClasses` is untouched because that branch logs
`agent/excluded-feature`.

## Blast radius

The filing path, the classify pass, the pre-screen and the profile reader; the guideline that owns the rule
(`guidelines/Backlog.md` §6); the loop layout bounds for `prescreen.sh`, its case file and the case index; three shell cases.
No Android code and no device-gated behaviour.

## Rollback

Revert the change: the profile's extra class and two role keys are ignored by a project or engine that does not
read them, and the engine branches fall back to today's behaviour when `roles.unshapedClass` and
`roles.classifyClasses` are empty.

## Alternatives eliminated

- Borrowing the `class-refused` verdict: refused means excluded by the project's policy and labels the item
  `agent/excluded-feature`; an idea is not refused, it is simply not work (recorded owner decision and #1030).
- Making `idea` a hard-coded class constant in the engines: the portability rule forbids a project vocabulary
  value in an engine, and a second project may name its own class or none.
- Letting the classify pass propose the unshaped class and filtering later: the pass exists to fill a kind, and
  writing the unshaped class would turn an idea into a kind the loop must then filter; restricting the pass's
  vocabulary is the single mechanism.

LOOP-ROUTE: guidelines/Backlog.md §6

## Open decisions

none
