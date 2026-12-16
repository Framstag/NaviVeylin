# Design

## Root cause

The open-change scan (`tools/check-openspec-hygiene.sh:127`) takes every directory under `openspec/changes/`
except `archive/` as a change, so a directory that holds no file at all reaches the `x-issue:` refusal at
`tools/check-openspec-hygiene.sh:145-155` — the one mechanism behind the exit 1 on a healthy tree.

## The single fix

Before the scan reads a directory, it asks whether the directory holds any file at all
(`find "$change_dir" -type f -print -quit`). One that holds none is not an open change: the scan prints one line
naming it and continues, which neither sets `fail` nor counts it in `changes`. Every directory that holds a file,
including one whose only file is `.openspec.yaml`, is read exactly as before.

## Blast radius

- The fifth class's refusal, the era report and the collision check are unchanged for every directory holding a
  file.
- The fourth class's relocation scan already finds nothing in a fileless directory, so it is left as it is.
- The `changes` counter is fed by `openspec/changes/*/tasks.md` (`tools/check-openspec-hygiene.sh:74`), so a
  fileless directory was never counted there and the green-run sentence is unchanged.
- The pass exits 0 on a tree whose only blemish is an empty change directory, so the loop's gate no longer
  inherits an unnamed base red from a husk.
- No other script reads the open-change set for this refusal; the loop's fixtures simulate a red step, not an
  empty change directory.

## Rollback

Revert the two hunks — the skip in `tools/check-openspec-hygiene.sh` and the case in
`tools/tests/check-openspec-hygiene-selftest.sh`. The archived delta then reports a scenario without a case,
which is the pre-change state.

## The guideline section, and the edit it owes

`guidelines/BuildGate.md §2a "Agent iteration protocol"` is the section that routes what a `tools/**` delta owes:
it names `Check OpenSpec artifact hygiene` as the structural check of a delta that compiles nothing. It carries
the edit this diff owes — the check's own selftest and the CLI's validation are run and recorded — and owes no
textual change, because §2a names which check a delta runs and not what the check's open-change scan treats as a
change. The scan's normative home is the requirement this change modifies,
`openspec/specs/documentation-ownership/spec.md`, "An open change names the issue it is for": AGENTS.md's map
(`AGENTS.md:63`) routes "how the guidelines themselves are organized" to that spec, and no guideline section
states the scan's semantics.

## Alternatives eliminated

- **Treat a fileless directory as `x-issue: none`.** It would stop the refusal but count a husk as an open change
  and hide the directory a reader should see; the issue asks for the skip and one line.
- **Delete the fileless directories from the check.** Destructive, and it removes the reader's attention the issue
  asks for; the checker reports, it does not repair.
- **Change `gate.sh`'s unnamed-red subtraction.** It would report the husk's red instead of removing it, and the
  red would still redden every item's base; the refusal has one cause and it is upstream in the scan.

## Open decisions

none
