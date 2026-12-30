# Proposal — A landing claim is read against the remote base branch

- LOOP-ROUTE: guidelines/Backlog.md §4

## Why

**Root cause.** A closure's landing claim is checked with `git merge-base --is-ancestor` against the **local**
base branch instead of its remote-tracking ref: `tools/issues/close.sh:168` resolved
`"${base_branch}^{commit}"` (local `main`) and `tools/loop/lib.sh:703` resolved `"${base_ref}^{commit}"`, so a
commit that exists only in this working copy was accepted as a landing. On 2026-12-29 `#1620` was closed this way
on `aad747128`, a commit `origin/main` never received; the run's own `tools/loop/run.sh:741` then refused to start
because the local base was ahead of its remote.

**Red test, verified on the base (timestamp 2026-12-30T22:10:12Z).** XML `tests="2" failures="2" errors="0"`
(`evidence/red-on-HEAD.xml`):

- `close#aLandingClaimTheRemoteDoesNotCarryIsRefused` fails — `a landing claim the remote does not carry is a
  policy refusal: ... closed #24 (completed): expected '3', got '0'`.
- `labels#closeRefusesACommitTheBaseDoesNotCarry` fails — `a closure whose commit is only on the local base is a
  policy refusal: ... close #21: expected '3', got '0'`.

Owning capabilities: `openspec/specs/issue-backlog/spec.md`, "A closure's evidence is a claim about the base
branch", and `openspec/specs/agent-issue-loop/spec.md`, "The loop's closure is refused when the base does not
carry the commit".

Owning guideline section: `LOOP-ROUTE: guidelines/Backlog.md §4` — invariant I19 states the rule and its two
falsifying mutation records.

Surface census (Phase A step 5):

```
tools/look.sh 'not-on-base|loop_landed_on_base' --path tools
LOOK: 15 matches in 7 files
```

surface: 1 case added, 1 case extended, 2 production scripts fixed, 1 guideline cell updated — those 15 matches
over 7 files.

## What Changes

- `tools/issues/close.sh`: resolve the base branch's remote-tracking ref (`refs/remotes/origin/<base>`) and
  refuse `not-on-base` when that ref does not resolve; the refusal names the ref the claim was read against.
- `tools/loop/lib.sh`: `loop_landed_on_base` reads the same remote-tracking ref; `tools/loop/labels.sh` names
  `origin/<base>` in its refusal.
- Cases: new `close#aLandingClaimTheRemoteDoesNotCarryIsRefused` in
  `tools/issues/tests/issue-tooling-cases.sh` (fixture points `refs/remotes/origin/main` at the base, refuses a
  commit only local `main` carries, then points the remote-tracking ref at that commit and closes);
  `labels#closeRefusesACommitTheBaseDoesNotCarry` extended in `tools/loop/tests/cases/labels.sh`.
- Mutation records A1.7 (`tools/issues/tests/close-mutations.json`) and 99.2
  (`tools/loop/tests/loop-mutations.sh`); stale record 892.1 realigned to `layout.tsv`'s current `run.sh` bound.
- `tools/loop/layout.tsv`: `lib.sh` bound raised 1 632 → 1 634 and `tests/cases/labels.sh` 323 → 337 by
  `tools/gen-layout-table.sh`.
- `tools/gate-coverage-allow.txt`: no row is owed — the 22 tracked paths the gate census reported unnamed on
  this base are already allowlisted here, so `check-gate-coverage.sh` passes without an edit.
- `guidelines/Backlog.md` §4 I19 states the remote-tracking ref, the new case and both new mutations.

Additive to behaviour for a commit on the remote base; no compiled file, no Android surface, no rollback beyond
reverting the hunk. A commit that exists only on the local branch now refuses closure.

## Impact

- `tools/issues/close.sh`, `tools/loop/lib.sh`, `tools/loop/labels.sh`
- `tools/issues/tests/issue-tooling-cases.sh`, `tools/issues/tests/close-mutations.json`
- `tools/loop/tests/cases/labels.sh`, `tools/loop/tests/loop-mutations.sh`, `tools/loop/layout.tsv`
- `guidelines/Backlog.md`
- Spec deltas: `issue-backlog`, `agent-issue-loop`
