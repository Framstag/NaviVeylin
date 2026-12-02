# Design — the agent-command chain is answered once, by the core

- LOOP-ROUTE: guidelines/BacklogTooling.md §11

## Root cause

`child_agent_cmd_key` (`tools/loop/child.sh:129`) built the whole role × class chain inline: `head` was the role up to
its first hyphen, the class spelling was derived with `tr` and `sed`, and a four-candidate `for` loop took the first
key the profile records, falling back to `LOOP_AGENT_CMD`. So the order that decides which command — and therefore
which model — a child of a role runs on was **one shell construction**, and the only thing that proved it was five
`state#` cases, each of which starts a whole run to see a child's command line.

The class arm of that chain had no recorded value anywhere: this project's profile records no class-refined command
(`tools/loop/loop.conf:809`), so `LOOP_AGENT_CMD_<ROLE>_<CLASS>` and `LOOP_AGENT_CMD_<HEAD>_<CLASS>` were candidates
nothing could assert without a project that invents one. A chain whose order is a construction and whose class arms are
unrecorded is a decision no case reads.

## The single fix

A second verb from the core, beside the role bound's (`tools/loop/core/Bounds.java`, issue #1132), answers the chain in
one call:

```
java -cp <classes> LoopCore agent-command --profile <file> --role <role> [--class <class>] --prefix LOOP_AGENT_CMD
    [--key | --candidates]
```

- **The candidates, in the order they are read**: the role refined by the item's class, the role, the role's head
  refined by the class, the head (`tools/loop/core/AgentCommand.java:166`).
- **The key that fired and `fired` itself**; a profile that records none of the chain answers the prefix, with
  `fired` false — the shell's own fallback, now a value.
- **An empty class adds no candidate**, so a role with no class reads two keys and not four with two of them repeated —
  the shell's `${cls:+_$cls}` as a rule and not as a spelling.
- **The hyphen cut is the head rule of the chain**, so it lives where the chain lives
  (`tools/loop/core/AgentCommand.java:185`) rather than in whichever reader built the key.
- **Three shapes**: the whole document, `--key` and `--candidates`, because the shell reader wants the key and a case
  wants the order; a call with no role is a usage refusal (exit 2).

The reader keeps the name and the call site it already had — `child_agent_cmd_key` at `tools/loop/child.sh:129`, its
two consumers `tools/loop/child.sh:291` and `tools/loop/run.sh:245` unchanged — and asks the verb for the key at
`tools/loop/child.sh:134`. `Bounds.readProfile` is opened to the package (`tools/loop/core/Bounds.java:160`) so the
second verb reads the profile the way the first one already did, rather than growing a reader of its own.

## Blast radius

- `tools/loop/core/AgentCommand.java` — new: the chain, the key, the three shapes.
- `tools/loop/core/LoopCore.java:66` — one dispatch arm, and its usage row at `:90`.
- `tools/loop/core/CaseList.java:42` — the case's one name in the core's own list.
- `tools/loop/core/Bounds.java:160` — `readProfile` private → package.
- `tools/loop/child.sh:129-135` — the reader's body becomes one call; the four-key `for` loop, the `head` cut and the
  class spelling are gone from the shell.
- `tools/loop/tests/loop-cases.sh:3405` and `tools/loop/tests/loop-case-index.sh:712` — the case and its dispatch row;
  its declared file set at `tools/loop/tests/loop-cases.sh:3406`.
- `tools/loop/tests/loop-mutations.sh:840` — record 77.2 re-pointed at the hyphen cut it now owns; record 1133.1 added
  at `tools/loop/tests/loop-mutations.sh:1691` for the role candidate.
- `tools/loop/tests/cases/mutation.sh:65` — the file-set leg asserts the count it is scoped by rather than the path, so
  a new file that ties the cheapest no longer reds the leg.
- `guidelines/BacklogTooling.md:197` — the section that states the keys now states the call that answers them.
- No consumer changes: the five `state#` cases, `run_child` (`tools/loop/child.sh:291`) and the run's header
  (`tools/loop/run.sh:245`) read the reader or its key, not the construction.

## Rollback

Restore `child_agent_cmd_key`'s four-candidate loop, delete the verb and its arm, the case list row, the case and its
dispatch row, and the two mutation records: the base commit's `tools/loop/child.sh` and `tools/loop/core/` are the
revert, and no other file reads the verb.

## Alternatives the evidence eliminated

- **One verb call per candidate**, the shell keeping the `for` loop: a phase pays one JVM start and not one per
  candidate (the core's own rule, `tools/loop/core/LoopCore.java:4`), and a chain of four would pay four starts to
  answer what one call answers.
- **A second profile reader inside the verb**: the format's rules (last record wins, quotes, `export`, comments) are
  `Bounds.readProfile`'s, and a second reader of them is the drift this change exists to retire — so the reader was
  opened to the package instead.
- **A case that asserts the shell loop's line**: that reads a construction and not an answer, and the class arm would
  still have no recorded value, so the case would be red for ever on a project that records none.

## The owning guideline section

The section **Where an agent runs** of `guidelines/BacklogTooling.md` (the document's own heading, `:140`) carries the
`LOOP_AGENT_CMD_*` table, so it is where the chain those keys are read from belongs: it now states the call, its three
shapes and the fallback the chain answers when nothing records a value (`guidelines/BacklogTooling.md:197`).

## What the recorded decision leaves open

The owner's decision of 2026-12-02 settles the fork — bring the tree up to date, re-point the broken guard, re-gate —
and leaves one thing unproven: the `--from-git` leg's timing on the rebased tree. Main's whole set measures 1 072 s at
six workers, which the cost table's change records (`fe84b0d1`) and which is not measured here; the gate's own step is
what would show it, and its line is the gate's claim and not this change's.
