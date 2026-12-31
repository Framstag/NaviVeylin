# design — fix-container-retirement-census

## The root cause

The opt-in gate and the container rule meet on an item neither of them describes. The gate asks whether *work* on
the item was authorised (`tools/issues/core/Policy.java:85`), and the container rule says there is no work on the
item at all (`tools/loop/prescreen.sh:781`). The tooling has no third answer, so a container whose every
sub-issue is closed — the one item whose work is finished by definition — is refused by both: it carries no opt-in
(never work) and cannot be given one (the reserved label exists so that no tooling, check or loop can authorise
its own work). The closure path has no case for "this item needs no work to be finished", so the item falls out of
the tracker entirely.

## The single fix

`tools/issues/close.sh` grows a closure path of its own for a container, and nothing else changes:

- `issues_tracker_set` (`tools/issues/close.sh:78`) reads the tracker whole, with the fields a census reads —
  a container's children are the items that name it as their parent, and their state says whether they are
  closed. Each single-item retirement reads it once; the maintenance pass reads it once to find candidates and
  routes each candidate through that same path, so the census a closure writes is current. The window is the
  counted set plus one and a read that comes back full is refused, so a census is never taken over a set the read
  could not cover.
- `container_children` (`tools/issues/close.sh:93`) and `container_type_of` (`tools/issues/close.sh:103`) read the
  relation and the type out of that document. No prose is parsed.
- The census is read **before** the gate (`tools/issues/close.sh:197`), so the gate knows what the item is: the
  exemption from `missing-eligibility-label` is the container's own and reaches nothing else. An item that is not a
  container is refused by the gate with the opt-in's own reason, exactly as before.
- The container's own refusals (`tools/issues/close.sh:293`) come before any write: not a container, no sub-issue,
  or one sub-issue still open — each refused with its own reason code, and the open one named.
- The closure's evidence is the census (`#999 (closed), #943 (closed)`), the reason is the sentence the census
  supports, and the reason code is the container's own: `container_closed`, carried in the comment and in the JSON
  output.
- The settled state a retirement records (`tools/issues/close.sh:361`) is `status/retired`, and the CLI's own
  spelling of a retirement (`tools/issues/close.sh:428`) is `not planned`. A container names no commit, so it
  records no landing.
- `--retire-containers` (`tools/issues/close.sh:210`) is the same path as a maintenance pass: it finds the open
  containers itself, retires the finished ones and reports the ones it left alone.
- The sweep's counter (`tools/issues/close.sh:212`) is the engine's own word, not the project's: the portability
  check forbids an engine that names a project value, so the counter is `finished` and the JSON output keeps the
  key it already had.

## The alternatives the evidence eliminated

- **Write the opt-in on the container.** The label means *the loop may work this item*, and a container is never
  work — the label would be a statement no reader acts on, and writing it to make a gate pass is the misuse the
  reserved label exists to prevent. Rejected by the invariant itself.
- **Loosen the gate for every item.** The refusal must stay for everything else: an ordinary item without the
  opt-in is still work, and the exemption reaches the container's own retirement and nothing else.
- **A separate script for the retirement.** The closure is one writer: the comment, the settled state and the
  close are a sequence, and a second writer beside `close.sh` would drift from it — the reason the settled-state
  write is shared through `update.sh` rather than re-implemented. The path lives in `close.sh`, and the pass calls
  it.
- **Retire a container that names no sub-issue.** "Every sub-issue is closed" is vacuously true of a container with
  no sub-issue, and retiring it would retire a tracker defect — the empty container the metadata pass exists to
  report — as if it were finished work. The path refuses it with `container-no-children`.
- **A new GitHub state reason.** The CLI's own vocabulary is `completed`, `not planned` and `duplicate`; a fourth
  value would be refused by the real tool. The tooling's own reason code travels in the comment and in the JSON
  output instead, and the tracker records the retirement it already knows how to record.

## Blast radius

`tools/issues/close.sh` (one file), `tools/issues/tests/issue-tooling-cases.sh` (one case) and the delta in
`specs/issue-backlog/spec.md`. The Java core is untouched: the gate's decision is read where the other two
exemptions are read — the not-planned closure's and the sensor path's — so a third exemption beside them is one
reader of one verdict. No profile key, no vocabulary value and no new label is introduced: `status/retired` and
`agent/eligible` are read from the profile as they are.

## Rollback

Revert the change in `tools/issues/close.sh` and the case in the suite: the containers stay open, the tracker is
as it was, and nothing is lost — a retirement is a comment, a settled status and a close, and every one of the
three is reversible by a person.

## The guideline section this change owes no edit to

The section named by the route holds the tracker's rules, and the rule this change touches — a container is never
work — stays true: the retirement does not make a container work, it retires it. The behaviour itself is the
contract of the spec, which is where the delta is written, so the guideline carries no edit from this change.
