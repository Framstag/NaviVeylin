# Cut sections 5, 5a–5d and 6 out of `Backlog.md`

## Root cause

`guidelines/Backlog.md` is 60 952 bytes at HEAD, over the 32 000-byte bound the requirement
`documentation-ownership` "The routing cost is measured" sets for a document the routing table names. Every
one of its sections is under the 12 000-byte section bound (the largest, §5a, is 8 425 bytes), so the excess is
the document's own: it carries §5 "Who may write what", §5a "The decision queue's rules", §5b "The questions a
block and a skip ask", §5c "The queue's reader and the answer's shape", §5d "The shaping inbox" and §6 "How an
item becomes work" — 30 821 bytes of writer rules, decision-queue procedure and item-flow subject matter that
belongs in its own routed document.

(Measured byte count at the time of writing: `evidence/sensor-on-HEAD.log` prints `Backlog.md bytes=60952
lines=594`; the change's own probe reads 60 952 from the same file.)

## The ruler

Every number here and in `evidence/red-probe.sh` comes from one ruler: a document's or section's cost is the
byte count its lines carry (`documentation-ownership`, "The routing cost is measured"). The section table is
one command, `./tools/check-doc-routes.sh --sizes`; the document counts are the sensor row's:
`SENSORS_ROW='{"scope":"normative-document"}' SENSORS_THRESHOLD=32000 bash tools/sensors/metrics/doc-context.sh`.

| section | before | after |
|---|---|---|
| §5 Who may write what | 3 656 B | stub in `Backlog.md`; carried in `BacklogWorkflow.md` |
| §5a The decision queue's rules | 8 425 B | stub in `Backlog.md`; carried in `BacklogWorkflow.md` |
| §5b The questions a block and a skip ask | 2 881 B | stub in `Backlog.md`; carried in `BacklogWorkflow.md` |
| §5c The queue's reader and the answer's shape | 5 371 B | stub in `Backlog.md`; carried in `BacklogWorkflow.md` |
| §5d The shaping inbox | 2 645 B | stub in `Backlog.md`; carried in `BacklogWorkflow.md` |
| §6 How an item becomes work | 7 843 B | stub in `Backlog.md`; carried in `BacklogWorkflow.md` |
| documents | `Backlog.md` 60 952 B | `Backlog.md` 30 664 B, `BacklogWorkflow.md` 31 427 B |

## The single fix

Move the six contiguous sections from `guidelines/Backlog.md` into a new routed document,
`guidelines/BacklogWorkflow.md`, with their headings and bodies unchanged under a title and intro, and leave six
stubs in `guidelines/Backlog.md` (`Moved to \`BacklogWorkflow.md\` §N`). Retarget the pointers that name the
moved sections — the `AGENTS.md` backlog row, the intros of `Backlog.md` and `BacklogTooling.md`, and
`tools/doc-routes.json` — and add a `guidelines/Backlog[.W]*` route carrying `BacklogWorkflow.md` §5, §5a–§5d
and §6 and its eleven named rules. Keeping the section headings as stubs in `Backlog.md` keeps the companion
anchors `Backlog.why.md` §5 and §6 resolvable against their base document. No rule statement, rule name or
section number changes.

## Blast radius

Documentation and routing metadata only — `guidelines/Backlog.md`, `guidelines/BacklogWorkflow.md` (new),
`guidelines/BacklogTooling.md`, `AGENTS.md`, `tools/doc-routes.json`. No compiled file is touched, so no
Gradle task exists for the delta and the structural checks stand in (`tools/check-doc-routes.sh`,
`tools/check-rule-routes.sh`, `tools/check-doc-values.sh`, `tools/check-openspec-hygiene.sh`,
`tools/check-todo-references.sh`, `tools/check-case-names.sh`).

## Rollback

`git revert` of the one commit. The cut moves text and rewrites pointers; a revert restores both byte counts and
every reference.

## Alternatives eliminated

- **Cut the sections instead of moving them.** The six sections state rules and facts that existing routes,
  skills and specs cite; deleting them loses a routed subject rather than moving it. Rejected.
- **Raise the document bound.** The bound is the requirement's (`documentation-ownership` "The routing cost is
  measured"); editing it to fit one document is the reverse of the item. Rejected.
- **Move only enough sections to fit.** Sections 5–6 are one contiguous writer/flow family; cutting an arbitrary
  subset would split the family across two documents and leave a second arbitrary boundary. One new routed
  document carrying the contiguous block keeps the family together and leaves both documents under the bound.
  Rejected.
- **Move the sections into `BacklogTooling.md`.** That document is itself routed and 21 144 bytes; absorbing
  30 821 bytes would push it past the bound and mix the backlog's subject matter with its tooling. Rejected.

## Spec delta

None (`skip_specs: true`, see `.openspec.yaml`). The change edits no requirement text: it satisfies
`documentation-ownership` "The routing cost is measured" by bringing a routed document back under its bound and
keeping its cut sections in another routed document under the same bound.

## Open decisions

none
