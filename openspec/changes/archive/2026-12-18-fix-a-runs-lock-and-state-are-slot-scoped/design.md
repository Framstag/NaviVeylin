# Design — one slot, one lock, one state file, one tree

## Root cause

`tools/loop/state.sh:144` derives one `LOCK_FILE` per state directory (`$STATE_DIR/lock`) and
`tools/loop/lib.sh:215-216` derives one `run.json` and one `.pi/worktrees/loop` per repository. `state.sh` has no
slot option and `run.sh` passes none, so the slot plumbing in `worktree.sh:46-66` and `LOOP_SLOTS`
(`tools/loop/loop.conf:1346`) cannot be reached by a second run: `cmd_lock` refuses it at `state.sh:1700`/`:1704`
before anything is written.

## The single fix

One slot identity (`LOOP_SLOT`, default `1`) resolves every per-run path in `loop_resolve` and `state_resolve`:
slot 1 keeps today's names (`lock`, `run.json`, `runs/`, `.pi/worktrees/loop`); slot n>1 appends `-<n>` (`lock-<n>`,
`run-<n>.json`, `runs-<n>/`, `.pi/worktrees/item-<n>`). The suffix is applied once, so a child that inherits a
resolved path keeps it. `state.sh` accepts `--slot <n>` on every command, `run.sh` accepts `--slot <n>` and passes
`--slot "$LOOP_SLOT"` to every `worktree.sh` call, and `worktree.sh` exports the slot so the `state.sh` calls it
makes resolve the same slot. `lib.sh` owns the `loop_slot_set` helper and the one assignment of `LOOP_SLOT`, so the
shared-name table declares one owner and the other scripts call the helper.

## Blast radius

`tools/loop/lib.sh`, `state.sh`, `run.sh`, `worktree.sh`, their two tables (`layout.tsv`, `shared.tsv`), the state
cases file and the mutation records, plus the one guideline paragraph in `guidelines/Backlog.recipes.md` and the
delta to `agent-issue-loop`'s requirement. No other engine file reads `LOOP_SLOT`.

## Alternatives eliminated

- **A second lock file beside the existing one with the same state** was rejected: two runs writing one `run.json`
  and one kept-run archive are two writers on one queue, and the slot's tree would still be shared.
- **Passing `--slot` only to `worktree.sh`** was rejected: the second run would still be refused by `state.sh`'s
  repository-wide lock and would overwrite the first slot's state.
- **Changing every `worktree.sh` call to a wrapper without the slot** was rejected: `run.sh` calls `worktree.sh` for
  the tree, end-item and review records; a call that omitted the slot would commit or read the first slot's tree.

## Rollback

Revert the change's commit; `LOOP_SLOT` returns to the single default path and the repository-wide lock is restored.
The self-test is offline and has no external state.
