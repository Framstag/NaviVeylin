# Design — a conflict marker is refused

## Root cause

`tools/check-openspec-hygiene.sh` holds seven silent-failure classes and none reads a conflict marker: each class
reads a property (a task marker, a quoted guidance entry, a `## Purpose` sentence, an owner line, an `x-issue:`
field, a context block, a requirement length). A marker line has none of them, so a tree carrying one is wrong
with every signal green — the day-after pass the item names, and the pass a pull request already runs.

## The single fix

Class 8 in `tools/check-openspec-hygiene.sh`, after class 7, over the file set `tools/check-todo-references.sh`
already uses: in a git working tree the tracked files plus the untracked ones git would carry, so a marker in a new
file is refused before its first commit; outside a repository the plain tree, which is what the self-test's
fixtures are. `grep -nHI` holds the three shapes — a line beginning `<<<<<<< `, a line of exactly seven `=`, a line
beginning `>>>>>>> ` — and the refusal prints `::error::` plus each `path:line`, the file and line the item asks
for. The header's "seven" becomes "eight" and the green sentence names the class.

## Blast radius

- `tools/check-openspec-hygiene.sh`: +8 header lines, +15 class lines, one green clause.
- `tools/tests/check-openspec-hygiene-selftest.sh`: one case, +30 lines.
- Every pull request: the checker is already run by `.github/workflows/build.yml` ("Check OpenSpec artifact
  hygiene"), so the class is enforced where the defect shipped and not only in the loop's gate.
- No compiled file, no shipped spec edit, no layout bound (`check-openspec-hygiene.sh` has no `layout.tsv` row).

## Rollback

Delete class 8 and the case; the checker returns to seven classes and the tree is exactly as it stood before.

## Alternatives eliminated

- **Reading only `openspec/specs/`.** The item's second instance is a marker in `tools/loop/tests/loop-mutations.sh`,
  so a spec-only pass would still have let the shell file ship. The pass reads every tracked file instead.
- **Reading only the delta (`git diff --name-only <base>`).** The pipeline step has no base to diff against, and a
  whole-tree grep is the same read over the same corpus; the delta's files are a subset of the tracked set.
- **The loop's rebase resolution point (`worktree.sh` `resolve_declaration_conflicts`).** A real second surface:
  `agent-issue-loop`, its own case set and layout bound. The item files it as the depth question; this change names
  it rather than carries it, because one change holds one capability delta.

## Revert-check

The red half is falsified by removing class 8: with the refusal commented out,
`artifact-hygiene#aConflictMarkerIsRefused` fails with "a file carrying the three conflict-marker shapes passed
(exit 0)" (`evidence/revert-check-red.log`), and the restored pass is green (`evidence/revert-check-green.log`).
