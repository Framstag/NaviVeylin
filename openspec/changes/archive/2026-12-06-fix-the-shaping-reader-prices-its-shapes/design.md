# Design — why the set, why the rubric, and what is left out

## Root cause

At the base commit `6977e368`, `.pi/skills/reshape-issue/SKILL.md:50` fixed the proposal's cardinality: "Two
proposal forms, and every item takes exactly one." A proposal of one shape cannot be priced against anything, so no
rubric exists in the skill, nothing reads the tracker before a child is named, and `guidelines/Backlog.md:328` at
that commit stated the same reduction ("proposes the one mechanism the item lacks or the children it splits into").
The single mechanism that explains the
symptom: the reader's act is to *pick* a shape rather than to *enumerate and price* one, and everything the item
asks for — the option set, the rubric, the score, the duplicate row — is downstream of that cardinality.

## The single fix

The reader enumerates and prices; it still decides nothing. Three pieces, one mechanism:

1. a marked option table (`<!-- shape-options -->`), at least two mechanisms and a `leave it` row;
2. a rubric of this act's own — proven cause removed / cost / residue / duplicate — with a marked score block
   (`<!-- shape-scores -->`), one integer 0–10 per row, and the leave-it row scored too;
3. the duplicate column read mechanically from `tools/issues/duplicates.sh --dry-run --json` (fingerprint matches)
   and the `nvid` markers, with `create.sh`'s `exit 4` as the filing-time backstop.

The score block mirrors `answer-decision`'s (`<!-- decision-scores -->`) because the owner reads both sheets the same
way, and a second vocabulary for "how strong is this option" would be the defect. The rubric is *not* the decision
sheet's: a reshape's residue is a bad mechanism left in the tracker, which `duplicates.sh`, `cleanup-todo` and
`close-issue` recover, whereas a wrong decision authorises a night of work — so the reshape scores its set and still
writes nothing.

## Blast radius

Four files, no compiled code, no new verb, no new tool:

- `.pi/skills/reshape-issue/SKILL.md` — §2 rewritten; §3 (the filing shape per child) and §4/§5 unchanged.
- `guidelines/Backlog.md` §5 — one sentence of the shaping-inbox paragraph.
- `openspec/specs/shaping-inbox/spec.md` — the consumer requirement, with its three scenarios kept and three added.
- `tools/issues/tests/issue-tooling-cases.sh` — three cases, `ISSUES_SHELL_CASES`, the dispatcher.

Nothing else reads these strings: `openers` of the block are asserted only by the three new cases, and the two
existing consumer cases keep their assertions.

## Alternatives eliminated

- **A tool that scores shapes** (`tools/issues/shape.sh`). Eliminated: the judgement a reshape prices is "does this
  remove the cause", which is a reading of the tree, not a field the tooling wrote. The tracker's recoverable half is
  already mechanical (`duplicates.sh`) and is the one column that gets a tool.
- **Reusing `answer-decision`'s sheet.** Eliminated: the decision sheet answers *one question the tracker holds* and
  is gated on the owner's authority to authorise work; a reshape proposes *what the item's shape should be* and may
  leave the item where it is. Sharing the sheet would give a reshape the authority the item's own comment denies it.
- **Requiring exactly two mechanisms and no leave-it row.** Eliminated: a set with no do-nothing row has no baseline,
  and the row the owner most often needs is the one that says nothing here is worth taking yet.
- **Pinning the row count to a constant in the case.** Eliminated: the case asserts the minimum the requirement
  states (two mechanisms plus one leave-it) rather than the shape a particular proposal happened to take.

## Rollback

Revert the four files. The three cases go with the skill's prose; no fixture, no schema and no tool behaviour depends
on the marked blocks.
