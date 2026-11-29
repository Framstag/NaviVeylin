# The suite's case index and its dispatch table move out of the case file

Item #1108. On the base commit `5a3afc6d` the two things a case-adding change must read before it can add or select a
case sit inside the file that holds every case body: the declared set `LOOP_SHELL_CASES=(` opens at
`tools/loop/tests/loop-cases.sh:34` and closes at `tools/loop/tests/loop-cases.sh:609`, 576 lines, and the dispatcher
`loop_run_shell_case()` opens at `tools/loop/tests/loop-cases.sh:898` — its comment at `tools/loop/tests/loop-cases.sh:896`
— with its arms running to `tools/loop/tests/loop-cases.sh:1489` and the function closing at
`tools/loop/tests/loop-cases.sh:1493`. Around and
between them sit the 26 327 lines of the cases file, 1 798 544 bytes of it.

LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

**Root cause, in one sentence:** the suite's index — the declared set and the arm table — had no file of its own, so the
one path that held it was also the path that held every case body, and every case-adding change paid for the whole
suite to read 1 174 lines of it.

**The red test:** `driver#theCaseIndexIsItsOwnFile` in `tools/loop/tests/loop-cases.sh:25186`, one row in the declared
set, one arm in the dispatcher, and a body that holds the move: the index file exists, the set and the dispatcher are in
it exactly once, neither is at the cases file's top level, the cases file sources the index exactly once, the set still
opens with `state#initAndShowRoundTrips` and ends with the row this change added, the dispatcher's first and last arms
are one arm each in the index, `loop_case_core_files` names the index and `tools/loop/layout.tsv` bounds it. On a tree
whose cases file still holds the regions and which carries no index the case fails at its first assertion — `the case
index does not exist (…/tests/loop-case-index.sh): the declared set and the arm table are still in the cases file`,
`FAIL driver#theCaseIndexIsItsOwnFile`, 1 of 1 cases failed (`evidence/red-on-the-base-cases-file.log`) — and it passes
on this change's tree (`evidence/green-on-the-change.log`).

**What the item delivers:** `tools/loop/tests/loop-case-index.sh`, 1 185 lines, 85 215 bytes — an 8-line header and the
two regions moved byte-identical, the set at `tools/loop/tests/loop-case-index.sh:9` and the dispatcher at
`tools/loop/tests/loop-case-index.sh:588` — sourced once from the cases file's top
(`tools/loop/tests/loop-cases.sh:36`); `tools/loop/tests/loop-case-index.sh` named in `loop_case_core_files`
(`tools/loop/tests/loop-cases.sh:52`), so a delta to it owes the whole suite as a delta to the cases file does; one row
in `tools/loop/layout.tsv:35`, bound 1 482, which is the file's 1 185 lines plus the quarter the table's own rule asks
for; one paragraph at `guidelines/Backlog.recipes.md:1230` stating that the declared set and the arm table are the
index's; and the case above with two mutation records.

**Bound it does not claim:** it moves no case body, renames no id, and leaves #1103's group split and #1105's
enumeration of the case files to their own items.

**Guard it leans on:** #1107 landed before the base — the registration guard is handed the index file as well as the
cases file, so the arm half of its comparison still reads every arm once the table leaves the cases file
(`driver#aCaseWithNoSelectionRowIsRefused`, `driver#everyCaseDeclaresTheFilesItCanReach` and the other 49 `driver#*`
cases are green on this tree, `evidence/green-driver-group.log`).

**Capability delta:** `agent-issue-loop` — one requirement added, "The suite's declared set and its dispatch table are
their own file".
