# Design — a tier-B item's change documents are restored from its kept patch

## Open decisions

none

## Root cause

The pre-screen asks the readiness checker about the change directory in the **source** tree, before any worktree is
cut (`tools/loop/prescreen.sh:1001`). The documents a killed attempt wrote are kept in the item's own patch
(`tools/loop/lib.sh:1174`), and that patch is applied only at `start-item`
(`resume_from_leftover`, `tools/loop/worktree.sh`). The readiness read therefore never sees the kept documents: a
tier-B item whose documents live only in its patch is refused `change-unreadable` at every pass
(`tools/check-change-readiness.sh:105`).

## The single fix

Restore the change's documents out of the item's kept patch **before** the readiness check reads the directory, and
expose the same restore through one entry point for a person.

- `extract_patch_file <patch> <path-under-b/>` — the plus lines of the first hunk of the first `/dev/null` →
  `b/<path>` diff, which is what `keep_leftovers` writes for an ignored change document.
- `repair_change_docs <patch> <change>` — for every `b/<path>` the patch carries, `loop_change_path` maps it to the
  change's live name (stripping the archive's date prefix, `LOOP_CHANGE_ARCHIVE_PREFIX`), and each of
  `design.md`/`proposal.md`/`tasks.md`/`specs/**` the live directory does not already hold is written. With no
  change named, the change is derived from the patch's own paths. It prints the path of each document restored.
- `cmd_repair <issue> [change]` — the `worktree.sh repair` command; it names each restored path on stderr.
- `tools/loop/prescreen.sh` runs `worktree.sh repair` once per candidate, before the tier-B readiness read, only when
  the screen will write. `tools/loop/run.sh --repair <issue>` runs the same command for a person and stops.

## Blast radius

- The restore only **writes** a document the live change directory lacks; an existing file is never overwritten.
- It never recreates the archived twin: the target is always the live name `loop_change_path` derives.
- It touches no label, so it cannot write `agent/eligible`; the ordinary selection path owns the label.
- The pre-screen already read and wrote the source tree (refusal comments, the queue), so the repair adds no new
  class of write. Guarded by `write=1`, so a `--dry-run` screen mutates nothing.
- `run.sh --repair` returns before a run starts, so it commits nothing and cuts no worktree.

## Rollback

Remove the repair call from `prescreen.sh`, the `--repair` arm from `run.sh`, the three functions and the usage line
from `worktree.sh`; the bookkeeping rows follow. The two cases and the mutation record name the behaviour and go with
it.

## Alternatives the evidence eliminated

- **Apply the whole kept patch in the pre-screen.** `resume_from_leftover` exists for the worktree and refuses a
  patch that does not apply; the pre-screen would apply it to the source tree, where the patch may not apply and
  where parts of it are the worker's own work, not documents. The restore writes only the change's documents.
- **Teach the readiness checker to read the patch.** The checker's contract is three artifacts of a change
  directory and nothing else (`tools/check-change-readiness.sh` header); giving it a patch reader blurs that contract
  and puts loop knowledge in a project checker. The restore belongs one step earlier.
- **Port `repair_old_branches`/`set_aside_branch` from the #1162 draft.** A different mechanism (branch age), not the
  document restore this item names; it would widen the change past its root cause.
