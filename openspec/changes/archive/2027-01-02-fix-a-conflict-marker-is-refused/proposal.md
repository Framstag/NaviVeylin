# Proposal — a conflict marker is refused by the artifact hygiene pass

- LOOP-ROUTE: guidelines/BuildEvidence.md §4e

## Why

**Root cause.** A Git conflict marker is not an artifact's content and every check reads a *property*, so a tree
that still carries a marker passes all of them. `main` carried three of them (`<<<<<<< HEAD`, `=======` and
`>>>>>>> db69fdf8`) inside a shipped capability spec — `openspec/specs/agent-issue-loop/spec.md`, committed by the
`#1896` squash merge — and every gate stayed green: the hygiene pass read task markers, guidance quoting, the
`## Purpose` sentence, the `x-issue:` field, the context block and the shipped requirement bound; the case-name
check read `**Case**:` names; `openspec validate` read requirement blocks; the loop's gate read the delta's
compiled files and suites. None of them reads a marker line. Repaired by hand in `#1911`; nothing in the tree would
have refused it.

**Evidence, verified against the tree (issue #1912).** `git grep -nE '^(<<<<<<< |=======$|>>>>>>> )'` on this base
returns no hit — the tree is repaired — and the class that would have named the three spec lines does not exist.
The same shape recurred on the branch `fix/issue-1813-a-cancelled-base-run-stops-the-loop-as-i` (`d271431a6`, PR
`#1901`) in `tools/loop/tests/loop-mutations.sh`: there it is a shell syntax error that reds 30 of that file's 52
mutation cases. A marker in a *script* is a defect the shell sees; a marker in a *spec* is one nothing saw.

**The fix.** One class added to `tools/check-openspec-hygiene.sh` — the artifact hygiene pass the project already
runs on every pull request — that reads every tracked file (plus the untracked ones git would carry) for the three
marker shapes and refuses each with its `path:line`. The class list is the arrangement that makes a new class
falsifiable, so its self-test gains `artifact-hygiene#aConflictMarkerIsRefused`: a clean fixture plus one file
carrying all three shapes, refused with each line named.

**Owning capability and guideline.** `openspec/specs/documentation-ownership/spec.md` owns the artifact hygiene
pass and its classes; `guidelines/BuildEvidence.md` §4e owns the rule the guard obeys — a new guard must fail
against the unfixed revision first.

## What changes

- `tools/check-openspec-hygiene.sh` gains class 8 and its header line.
- `tools/tests/check-openspec-hygiene-selftest.sh` gains `artifact-hygiene#aConflictMarkerIsRefused`, the red half.
- `openspec/specs/documentation-ownership/spec.md` gains the requirement the change adds.

## What this change leaves open

The item's own depth question — refusing at the point a rebase resolution is written, in `worktree.sh`'s
`resolve_declaration_conflicts`, where a marker has a cause rather than a `path:line` — is a second surface
(`agent-issue-loop`) with its own case set and its own layout bound. One change holds one capability delta, so it
is named in the report and in `design.md` rather than carried here.
