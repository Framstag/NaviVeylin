# The reshaping reader enumerates, prices and de-duplicates its shapes

## Why

The inbox's reader is a skill, and its contract is prose (`openspec/specs/shaping-inbox/spec.md`, "The inbox is
read by a consumer that proposes and never decides"). The prose it carried at the base commit `6977e368` offered two
proposal forms and let every item take exactly one: `.pi/skills/reshape-issue/SKILL.md:50` — "Two proposal forms, and
every item takes exactly one". So the act was "read the item, read the tree, propose a shape, stop" (`:14`), and the
owner was handed a single recommendation with no alternative beside it.

What that cost is decided where the proposal is read. `guidelines/Backlog.md:328` at that commit said the reader
"proposes the one mechanism the item lacks or the children it splits into", and the owner's act was to accept or
reject it — the same shape as a decision sheet that lists one option. Nothing in the skill priced a shape, so two
shapes could not be compared; and nothing read the tracker before a child was proposed, so a child the tracker
already holds was proposed again, which `tools/issues/duplicates.sh` (fingerprint matches, `nvid` collisions) and
`create.sh`'s `exit 4` refusal exist to catch after the fact.

Root cause, owning requirement and route:

- **root cause** — the reader owes one shape rather than an enumerated set, so no shape is priced, no two are
  compared and no row of the proposal is the tracker's own answer to whether a child already exists.
- **red test** — three cases, red on the base commit `6977e368af899b9fc1a5e236e882cea437a0aaef` at 2026-12-05T23:34Z,
  each `exit 1`: `shaping#theConsumerEnumeratesItsShapes`, `shaping#everyShapeCarriesAScore`,
  `shaping#theDuplicateRowIsTheTrackersAnswer` (`evidence/red-on-base-commit.log`, `evidence/red-on-base-commit.xml`,
  `tests="3" failures="3"`). The first fails on the marked table the proposal owes
  (`'<!-- shape-options -->' not found in: …`), the second on the rubric's anchors, the third on the duplicate row.
- **requirement** — `shaping-inbox`: "The inbox is read by a consumer that proposes and never decides".
- **route** — `guidelines/Backlog.md` §5, whose shaping-inbox paragraph states what the reader proposes.

LOOP-ROUTE: guidelines/Backlog.md §5

## What changes

One skill, one guideline sentence and one requirement delta — no compiled file, no new verb, no new tool:

1. **The enumeration.** The reader SHALL propose at least two distinct mechanisms for every item, plus a row that
   leaves the item alone. The proposal carries a marked table (`<!-- shape-options -->` … `<!-- /shape-options -->`)
   whose columns are the rubric's own: `mechanism | proven cause removed | cost | residue | duplicate?`.
2. **The rubric and its score.** Each row is scored 0–10 against a rubric of this act's own — the proven cause
   removed, what taking it costs, what it leaves owed, and whether the tracker already holds it — in a marked block
   (`<!-- shape-scores -->`), one row per shape with the outcome it implies and the clause the number rests on. The
   do-nothing row is scored on the same scale, so the owner compares against a baseline rather than by eye.
3. **The duplicate row is mechanical.** Before proposing, the reader runs `tools/issues/duplicates.sh --dry-run
   --json` and reads `nvid` markers through `list.sh --id`; a row whose claim or number the tracker already holds
   says so, and `create.sh`'s `exit 4` refusal stays the backstop at filing time.
4. **Why this act may be looser than a decision sheet.** A wrong reshape leaves a duplicate or a bad mechanism in the
   tracker, which `duplicates.sh`, `cleanup-todo` and `close-issue` recover; a wrong answer authorises a night of
   work. So the reshape scores its shapes and still writes nothing before the owner chooses.

What does not change: the reader writes nothing before the owner chooses, files through `tools/issues/create.sh` and
records the shape through `tools/issues/update.sh` (`shaping#theConsumerWritesNothingBeforeTheOwnerChooses`,
`shaping#theApprovedReshapeLeavesThroughTheExistingWriters`), and it decides nothing.

## Surface

The rule this change edits is asserted in three places, counted over the live tree:

`./tools/look.sh 'theConsumerProposesFromTheItemsOwnStatement|theConsumerWritesNothingBeforeTheOwnerChooses|theApprovedReshapeLeavesThroughTheExistingWriters|consumer_skill' --files`

→ `.pi/skills/reshape-issue/SKILL.md` (read through `consumer_skill_body`),
`tools/issues/tests/issue-tooling-cases.sh` (15 matches: three case functions, the body helper, the `ISSUES_SHELL_CASES`
list and the dispatcher), `openspec/specs/shaping-inbox/spec.md` (3 scenario-case lines), `guidelines/Backlog.md` (1).
Archived changes name them too and are not edited.

surface: 3 cases added, 0 rewritten, 3 surfaces realigned (skill, guideline, spec) — the command above

## Impact

- `.pi/skills/reshape-issue/SKILL.md` — §2 becomes the enumeration, the rubric and the duplicate check.
- `guidelines/Backlog.md` §5 — the shaping-inbox paragraph states the set the reader owes.
- `openspec/specs/shaping-inbox/spec.md` — the consumer requirement and three scenarios.
- `tools/issues/tests/issue-tooling-cases.sh` — three cases, registered in `ISSUES_SHELL_CASES` and the dispatcher.

Rollback: revert the four files; nothing depends on the marked blocks except the three cases.
