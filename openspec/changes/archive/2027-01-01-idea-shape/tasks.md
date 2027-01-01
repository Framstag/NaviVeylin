# Tasks — A wild dream can only be filed as work: the tracker has two shapes and no unshaped form, so an idea is given a cause it does not have

## 1. The work

- [x] 1.1 The profile names the two roles: `tools/issues/core/Profile.java` prints a `roles.*` key (a value or a list of
  them) and `tools/loop/lib.sh` declares `unshapedClass` and `classifyClasses` optional, so a project that omits them
  behaves as before.
- [x] 1.2 `tools/issues/create.sh` files a shape-less finding whose class is `roles.unshapedClass` with its exemption
  recorded on the item, and still refuses a shape-less finding with `shape-missing` where no such class is declared.
- [x] 1.3 `tools/issues/classify.sh` proposes only the classes `roles.classifyClasses` names, so the unshaped class is
  never proposed and a proposal of it is refused with the vocabulary refusal.
- [x] 1.4 `tools/loop/prescreen.sh` gives such a candidate the verdict `unshaped`, names the class in its reason, leaves
  it out of the queue and writes no refusal label.
- [x] 1.5 `tools/tooling.json` declares the `idea` class and the two roles.

## 2. The cases

- [x] 2.1 `create#anUnshapedFindingIsExemptFromTheShape`, `classify#doesNotProposeTheUnshapedClass` and
  `prescreen#anIdeaIsNotWorkAndWritesNoRefusal` are added, red on the base and green after the change
  (`evidence/red-on-HEAD-*.xml`, `evidence/after-change.xml`).
- [x] 2.2 Revert-check: one mutation each, the named case fails, restore, forced green
  (`evidence/revert-check-issue.log`, `evidence/revert-check-loop.log`).

## 3. Documents and evidence

- [x] 3.1 `guidelines/BacklogWorkflow.md` states the third exemption and the pre-screen's `unshaped` verdict.
- [x] 3.2 `openspec validate idea-shape --strict` passes.
