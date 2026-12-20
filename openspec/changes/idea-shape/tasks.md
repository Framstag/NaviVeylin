# Tasks — A wild dream can only be filed as work: the tracker has two shapes and no unshaped form, so an idea is given a cause it does not have

## 1. The profile and the filing path

- [x] 1.1 Declare `class/idea`, `roles.unshapedClass` and `roles.classifyClasses` in `tools/tooling.json`; load both keys as optional roles in `tools/loop/lib.sh` and read `roles.<key>` in `tools/issues/core/Profile.java`.
- [x] 1.2 In `tools/issues/create.sh`, file a shape-less finding whose class is the unshaped class with the existing `exempt` body record; leave the two-shape refusal unchanged when the role is empty.

## 2. The classify pass and the pre-screen

- [x] 2.1 In `tools/issues/classify.sh`, list only `roles.classifyClasses` in the plan and refuse a proposed kind outside it.
- [x] 2.2 In `tools/loop/prescreen.sh`, add the `unshaped` verdict ahead of `is_refused_class`, writing no refusal label; raise the layout bound for the file.

## 3. The cases and the revert-check

- [x] 3.1 Add and run `create#anUnshapedFindingIsExemptFromTheShape`, `classify#doesNotProposeTheUnshapedClass` and `prescreen#anIdeaIsNotWorkAndWritesNoRefusal`; record their red runs on the base and their green runs after the change.
- [x] 3.2 Revert-check: one mutation each (create exemption branch, classify proposal gate, pre-screen unshaped branch), the named case fails, restore, forced green.

## 4. Documents, validation and gate

- [x] 4.1 State the exemption, the classify restriction and the unshaped verdict in `guidelines/Backlog.md` §6.
- [x] 4.2 `bash tools/check-change-readiness.sh openspec/changes/idea-shape` prints `LOOP-CHANGE-READY: ok`; `openspec validate idea-shape --strict` passes; the change's structural checks and the gate pass.
